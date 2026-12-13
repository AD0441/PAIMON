import Foundation
import AVFoundation

public actor AudioArchive {
    private var files:[AudioSource:AVAudioFile]=[:]
    private var timing:FileHandle?
    private let encoder=JSONEncoder()
    private let directory:URL

    private struct TimingRecord:Encodable {
        let source:AudioSource
        let start:Double
        let frame:Int64
        let frames:AVAudioFrameCount
        let sampleRate:Double
    }

    public init(directory:URL) { self.directory=directory }

    public func append(_ chunk:AudioChunk) throws {
        let file=try audioFile(for:chunk)
        let buffer=try PCMConverter.buffer(chunk,format:file.processingFormat)
        let record=TimingRecord(source:chunk.source,start:chunk.start,frame:file.framePosition,
                                frames:buffer.frameLength,sampleRate:buffer.format.sampleRate)
        let row=try encoder.encode(record)+Data([10])
        let handle=try timingFile()
        try file.write(from:buffer)
        try handle.write(contentsOf:row)
    }

    private func audioFile(for chunk:AudioChunk) throws -> AVAudioFile {
        if let file=files[chunk.source] { return file }
        try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true,attributes:[.posixPermissions:0o700])
        // Each source keeps the format chosen for its first buffer.
        guard let format=AVAudioFormat(commonFormat:.pcmFormatFloat32,sampleRate:chunk.sampleRate,channels:1,interleaved:false) else {
            throw LAIError.message("El formato de audio no es compatible")
        }
        let file=try AVAudioFile(forWriting:directory.appendingPathComponent(chunk.source.rawValue+".caf"),settings:format.settings)
        files[chunk.source]=file
        return file
    }

    private func timingFile() throws -> FileHandle {
        if let timing { return timing }
        let url=directory.appendingPathComponent("timing.jsonl")
        if !FileManager.default.fileExists(atPath:url.path) {
            guard FileManager.default.createFile(atPath:url.path,contents:nil,attributes:[.posixPermissions:0o600]) else {
                throw LAIError.message("No se pudo crear el registro de tiempos del audio")
            }
        }
        let handle=try FileHandle(forWritingTo:url)
        do { try handle.seekToEnd() }
        catch { try? handle.close();throw error }
        timing=handle
        return handle
    }

    public func close() {
        files.removeAll()
        try? timing?.close()
        timing=nil
    }
}
