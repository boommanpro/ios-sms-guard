import Foundation

/// 短信消息的纯数据结构（与 ILMessageFilterQueryRequest 解耦，便于测试）
struct SMSMessage: Equatable {
    var sender: String
    var text: String
}
