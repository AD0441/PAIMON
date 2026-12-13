import Foundation
import Darwin

/// A single local process using newline-delimited replies. No pipe operation blocks
/// the actor: requests yield while the child is loading or its input pipe is full.
public actor LocalWorker {
    private var process:Process?
    private var input:FileHandle?
    private var output:FileHandle?
    private var inFlight:UUID?
    private var shutdown:Task<Void,Never>?
    private var buffered=Data()
    private var scannedBytes=0
    private static let maximumReplyBytes=2_000_000
    private static let blockBytes=16_384

    public init() {}

    public func start(executable:String,arguments:[String]) throws {
        guard process==nil,shutdown==nil,FileManager.default.isExecutableFile(atPath:executable) else {
            throw LAIError.message("No se encuentra el ejecutable local o el motor sigue ocupado: \(executable)")
        }
        let child=Process()
        child.executableURL=URL(fileURLWithPath:executable)
        child.arguments=arguments
        var environment=ProcessInfo.processInfo.environment
        environment["HF_HUB_OFFLINE"]="1"
        environment["TRANSFORMERS_OFFLINE"]="1"
        environment["TOKENIZERS_PARALLELISM"]="false"
        child.environment=environment
        let stdin=Pipe(),stdout=Pipe()
        child.standardInput=stdin;child.standardOutput=stdout
        // stderr stays outside the JSON channel. Broken pipes become Swift errors.
        let writer=stdin.fileHandleForWriting,reader=stdout.fileHandleForReading
        guard fcntl(writer.fileDescriptor,F_SETNOSIGPIPE,1) != -1 else { throw POSIXError(.EIO) }
        for handle in [writer,reader] {
            let flags=fcntl(handle.fileDescriptor,F_GETFL)
            guard flags != -1,fcntl(handle.fileDescriptor,F_SETFL,flags|O_NONBLOCK) != -1 else { throw POSIXError(.EIO) }
        }
        try child.run()
        process=child;input=writer;output=reader
    }

    public func request(_ data:Data,timeout:TimeInterval=180) async throws -> Data {
        try Task.checkCancellation()
        guard timeout.isFinite,timeout>0,timeout<=86_400 else { throw LAIError.message("El plazo del motor local no es válido") }
        guard inFlight==nil,let child=process,child.isRunning,let input,let output else {
            throw LAIError.message("El motor local no está iniciado o tiene una solicitud en curso")
        }
        let token=UUID()
        inFlight=token
        defer { if inFlight==token { inFlight=nil } }
        let deadline=ContinuousClock.now.advanced(by:.seconds(timeout))
        do {
            try await write(data+Data([10]),to:input,child:child,token:token,deadline:deadline)
            var block=[UInt8](repeating:0,count:Self.blockBytes)
            var delay=Duration.milliseconds(2)
            while true {
                try checkRequest(child:child,token:token,deadline:deadline)
                if let reply=try nextReply() { return reply }
                let count=block.withUnsafeMutableBytes { Darwin.read(output.fileDescriptor,$0.baseAddress,Self.blockBytes) }
                if count>0 {
                    buffered.append(contentsOf:block.prefix(count))
                    delay = .milliseconds(2)
                } else if count==0 {
                    throw LAIError.message("El motor local terminó antes de responder")
                } else if errno==EINTR { continue }
                else if errno==EAGAIN || errno==EWOULDBLOCK { delay=try await waitForIO(delay:delay,deadline:deadline) }
                else { throw POSIXError(POSIXErrorCode(rawValue:errno) ?? .EIO) }
            }
        } catch {
            // A request from an earlier connection must never close a restarted one.
            if process === child { await stop() }
            throw error
        }
    }

    private func checkRequest(child:Process,token:UUID,deadline:ContinuousClock.Instant) throws {
        try Task.checkCancellation()
        guard process === child,inFlight==token else { throw LAIError.message("El motor local se detuvo") }
        guard ContinuousClock.now<deadline else { throw LAIError.message("El motor local agotó el tiempo de respuesta") }
    }

    private func write(_ data:Data,to handle:FileHandle,child:Process,token:UUID,deadline:ContinuousClock.Instant) async throws {
        var offset=0
        var delay=Duration.milliseconds(2)
        while offset<data.count {
            try checkRequest(child:child,token:token,deadline:deadline)
            let count=data.withUnsafeBytes { bytes in
                Darwin.write(handle.fileDescriptor,bytes.baseAddress!.advanced(by:offset),min(Self.blockBytes,data.count-offset))
            }
            if count>0 { offset+=count;delay = .milliseconds(2) }
            else if count<0,errno==EINTR { continue }
            else if count<0,errno==EAGAIN || errno==EWOULDBLOCK { delay=try await waitForIO(delay:delay,deadline:deadline) }
            else { throw POSIXError(POSIXErrorCode(rawValue:errno) ?? .EPIPE) }
        }
    }

    private func nextReply() throws -> Data? {
        let start=buffered.index(buffered.startIndex,offsetBy:scannedBytes)
        if let newline=buffered[start...].firstIndex(of:10) {
            guard buffered.distance(from:buffered.startIndex,to:newline)<=Self.maximumReplyBytes else {
                throw LAIError.message("Respuesta del motor demasiado grande")
            }
            let reply=Data(buffered[..<newline])
            buffered.removeSubrange(...newline)
            scannedBytes=0
            return reply
        }
        scannedBytes=buffered.count
        guard buffered.count<=Self.maximumReplyBytes else { throw LAIError.message("Respuesta del motor demasiado grande") }
        return nil
    }

    private func waitForIO(delay:Duration,deadline:ContinuousClock.Instant) async throws -> Duration {
        let remaining=ContinuousClock.now.duration(to:deadline)
        guard remaining > .zero else { throw LAIError.message("El motor local agotó el tiempo de respuesta") }
        try await Task.sleep(for:min(delay,remaining))
        return min(delay*2,.milliseconds(40))
    }

    public func stop() async {
        if let shutdown { await shutdown.value;return }
        guard let child=process else { return }
        process=nil;inFlight=nil
        try? input?.close();try? output?.close()
        input=nil;output=nil;buffered=Data();scannedBytes=0
        // Unstructured cleanup is not cancelled with the caller. Other stop calls
        // join it, and start cannot reuse the connection until cleanup completes.
        let cleanup=Task {
            if child.isRunning { child.terminate() }
            let grace=ContinuousClock.now.advanced(by:.milliseconds(250))
            while child.isRunning,ContinuousClock.now<grace { try? await Task.sleep(for:.milliseconds(10)) }
            if child.isRunning { kill(child.processIdentifier,SIGKILL) }
            let deadline=ContinuousClock.now.advanced(by:.seconds(1))
            while child.isRunning,ContinuousClock.now<deadline { try? await Task.sleep(for:.milliseconds(10)) }
            self.shutdown=nil
        }
        shutdown=cleanup
        await cleanup.value
    }
}
