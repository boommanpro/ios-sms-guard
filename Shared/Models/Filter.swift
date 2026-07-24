import Foundation
import IdentityLookup

/// 过滤类型：匹配发件人 / 正文 / 任意字段
enum FilterType: String, Codable, Equatable, CaseIterable {
    case any
    case sender
    case message

    var displayName: String {
        switch self {
        case .any: return "发件人或正文"
        case .sender: return "发件人"
        case .message: return "短信正文"
        }
    }
}

/// 过滤去向：基础动作 + 子分类（iOS 16+ 信息 App 分类）
enum FilterDestination: String, Codable, Equatable, CaseIterable {
    // 基础动作
    case none
    case allow
    case junk
    case transaction
    case promotion

    // 交易子分类
    case transactionOrder
    case transactionFinance
    case transactionReminders
    case transactionOther

    // 促销子分类
    case promotionOffers
    case promotionCoupons
    case promotionOther

    var displayName: String {
        switch self {
        case .none: return "不处理"
        case .allow: return "允许(白名单)"
        case .junk: return "垃圾短信"
        case .transaction: return "交易"
        case .promotion: return "促销"
        case .transactionOrder: return "交易-订单"
        case .transactionFinance: return "交易-财务"
        case .transactionReminders: return "交易-提醒"
        case .transactionOther: return "交易-其他"
        case .promotionOffers: return "促销-优惠"
        case .promotionCoupons: return "促销-优惠券"
        case .promotionOther: return "促销-其他"
        }
    }
}

/// 单条过滤规则
struct Filter: Hashable, Identifiable, Equatable, Codable {
    var id: UUID
    var type: FilterType
    var phrase: String
    var action: FilterDestination
    var subAction: FilterDestination
    var caseSensitive: Bool
    var useRegex: Bool
    /// 是否为内置预设规则（预设规则可禁用但保留，便于恢复）
    var isPreset: Bool

    init(id: UUID = UUID(),
         phrase: String,
         type: FilterType = .any,
         action: FilterDestination = .junk,
         subAction: FilterDestination = .none,
         useRegex: Bool = false,
         caseSensitive: Bool = false,
         isPreset: Bool = false) {
        self.id = id
        self.type = type
        self.phrase = phrase
        self.action = action
        self.subAction = subAction
        self.useRegex = useRegex
        self.caseSensitive = caseSensitive
        self.isPreset = isPreset
    }
}

extension Array where Element == Filter {
    /// 白名单优先：先匹配允许列表，命中则放行
    func allowList() -> [Filter] { filter { $0.action == .allow } }
    /// 阻止列表：非 allow 的规则
    func blockList() -> [Filter] { filter { $0.action != .allow } }
}
