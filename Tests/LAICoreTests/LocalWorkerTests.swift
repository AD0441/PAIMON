import Foundation
import Testing
@testable import LAICore

// Production admits one heavy local worker at a time. Avoid launching every
// subprocess fixture concurrently on an 8 GB test host; deadline tests keep
// their explicit short request limits.
@Suite(.serialized)
struct LocalWorkerTests {
    @Test(.timeLimit(.minutes(1)))
    func localWorkerPreservesBufferedLinesAndSplitUTF8() async throws {
        let worker=LocalWorker()
        try await worker.start(executable:"/bin/sh",arguments:["-c", """
        IFS= read -r first
        printf 'primera\\nsegunda\\n'
        IFS= read -r second
        IFS= read -r third
        printf '\\303'
        sleep 0.02
        printf '\\241udio\\n'
        IFS= read -r last
        """])
        do {
            #expect(try await worker.request(Data("1".utf8),timeout:10)==Data("primera".utf8))
            #expect(try await worker.request(Data("2".utf8),timeout:10)==Data("segunda".utf8))
            #expect(try await worker.request(Data("3".utf8),timeout:10)==Data("áudio".utf8))
            await worker.stop()
        } catch { await worker.stop();throw error }
    }

    @Test(.timeLimit(.minutes(1)),arguments:[false,true])
    func localWorkerCancellationInterruptsReadingAndBackpressuredWriting(_ blockedWriter:Bool) async throws {
        let worker=LocalWorker()
        let command=blockedWriter ? "exec /bin/sleep 30":"IFS= read -r request; exec /bin/sleep 30"
        try await worker.start(executable:"/bin/sh",arguments:["-c",command])
        let payload=Data(repeating:0x20,count:blockedWriter ? 1_300_000:1)
        let pending=Task { try await worker.request(payload,timeout:0.4) }
        try await Task.sleep(for:.milliseconds(35))
        pending.cancel()
        await #expect(throws:CancellationError.self) { try await pending.value }
        await worker.stop()
    }

    @Test(.timeLimit(.minutes(1)))
    func localWorkerReadsLargeResponsesAndRejectsOversizedLines() async throws {
        let worker=LocalWorker()
        try await worker.start(executable:"/bin/sh",arguments:["-c","IFS= read -r request; dd if=/dev/zero bs=262144 count=1 2>/dev/null; printf '\\n'; IFS= read -r last"])
        do {
            #expect(try await worker.request(Data(),timeout:10)==Data(repeating:0,count:262_144))
            await worker.stop()
            try await worker.start(executable:"/bin/sh",arguments:["-c","IFS= read -r request; dd if=/dev/zero bs=2000001 count=1 2>/dev/null; printf '\\n'; IFS= read -r last"])
            await #expect(throws:LAIError.self) { try await worker.request(Data(),timeout:10) }
            await worker.stop()
        } catch { await worker.stop();throw error }
    }

    @Test(.timeLimit(.minutes(1)))
    func localWorkerTimeoutAllowsRestartAndStopBoundsAnUncooperativeChild() async throws {
        let worker=LocalWorker()
        try await worker.start(executable:"/bin/sleep",arguments:["30"])
        await #expect(throws:LAIError.self) { try await worker.request(Data(),timeout:0.05) }
        await worker.stop()
        try await worker.start(executable:"/bin/sh",arguments:["-c","trap '' TERM; exec /bin/sleep 30"])
        try await Task.sleep(for:.milliseconds(100))
        let started=ContinuousClock.now
        await worker.stop()
        #expect(started.duration(to:ContinuousClock.now) < .seconds(5))
        try await worker.start(executable:"/bin/cat",arguments:[])
        do {
            #expect(try await worker.request(Data("reinicio".utf8),timeout:10)==Data("reinicio".utf8))
            await worker.stop()
        } catch { await worker.stop();throw error }
    }

    @Test(arguments:[0.0,-1.0,Double.nan,Double.infinity,Double.greatestFiniteMagnitude])
    func localWorkerRejectsInvalidTimeoutsWithoutBreakingTheConnection(_ timeout:Double) async throws {
        let worker=LocalWorker()
        try await worker.start(executable:"/bin/cat",arguments:[])
        await #expect(throws:LAIError.self) { try await worker.request(Data(),timeout:timeout) }
        do {
            #expect(try await worker.request(Data("vigente".utf8),timeout:10)==Data("vigente".utf8))
            await worker.stop()
        } catch { await worker.stop();throw error }
    }

    @Test(.timeLimit(.minutes(1)))
    func localWorkerRejectsConcurrentRequestsAndJoinsStopBeforeRestart() async throws {
        let worker=LocalWorker()
        try await worker.start(executable:"/bin/sleep",arguments:["30"])
        let pending=Task { try await worker.request(Data("primera".utf8),timeout:10) }
        try await Task.sleep(for:.milliseconds(35))
        await #expect(throws:LAIError.self) { try await worker.request(Data("segunda".utf8),timeout:10) }
        async let first:Void=worker.stop()
        async let second:Void=worker.stop()
        _=await(first,second)
        await #expect(throws:LAIError.self) { try await pending.value }
        try await worker.start(executable:"/bin/cat",arguments:[])
        do {
            #expect(try await worker.request(Data("nuevo proceso".utf8),timeout:10)==Data("nuevo proceso".utf8))
            await worker.stop()
        } catch { await worker.stop();throw error }
    }
}
