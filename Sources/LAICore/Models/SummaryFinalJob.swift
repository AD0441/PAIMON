import Foundation

/// Stable queue coordinates survive deletion of earlier completed jobs.
public struct SummaryJobCursor:Sendable,Equatable {
    let created:Double
    let session:UUID
}

public struct SummaryFinalJob:Sendable {
    public let session:Session
    public let cursor:SummaryJobCursor
}
