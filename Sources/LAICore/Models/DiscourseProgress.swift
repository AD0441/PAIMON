import Foundation

public struct DiscourseProgress:Sendable {
    public let state:DiscourseState?
    public let processed:Int
    public let total:Int
    public let needsRefresh:Bool
    public var fraction:Double { total>0 ? min(1,max(0,Double(processed)/Double(total))):0 }
    public var pending:Int { max(0,total-processed) }
    public var isFinal:Bool { !needsRefresh && state?.final==true && pending==0 }
    public var canResume:Bool { state != nil && !needsRefresh && !isFinal && total>0 }
}
