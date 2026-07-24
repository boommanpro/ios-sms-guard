import IdentityLookup
import os.log

/// SMS 过滤扩展入口。系统收到短信时回调。
/// 纯本地处理，无网络（沙箱限制，风险点 #4）。
final class MessageFilterExtension: ILMessageFilterExtension {

    private static let log = OSLog(subsystem: AppGroupConfig.logSubsystem, category: "Extension")

    override init() {
        os_log("扩展已加载", log: Self.log, type: .info)
        super.init()
    }
}

extension MessageFilterExtension: ILMessageFilterQueryHandling {

    func handle(_ queryRequest: ILMessageFilterQueryRequest,
                context: ILMessageFilterExtensionContext,
                completion: @escaping (ILMessageFilterQueryResponse) -> Void) {

        let store = FilterStoreFile()
        let filters = store.load()

        let response = ILMessageFilterQueryResponse()
        guard let sender = queryRequest.sender, let body = queryRequest.messageBody else {
            os_log("缺少 sender 或 body，放行", log: Self.log, type: .info)
            completion(response)
            return
        }

        let engine = MatchEngine(filterList: filters)
        let result = engine.match(message: SMSMessage(sender: sender, text: body))
        response.action = result.action
        response.subAction = result.subAction

        os_log("过滤结果 action=%d sub=%d 规则数=%d", log: Self.log, type: .info,
               result.action.rawValue, result.subAction.rawValue, filters.count)
        completion(response)
    }
}

extension MessageFilterExtension: ILMessageFilterCapabilitiesQueryHandling {

    /// 声明本扩展支持的子分类能力（iOS 16+ 信息 App 据此分类展示）
    func handle(_ capabilitiesQueryRequest: ILMessageFilterCapabilitiesQueryRequest,
                context: ILMessageFilterExtensionContext,
                completion: @escaping (ILMessageFilterCapabilitiesQueryResponse) -> Void) {
        let response = ILMessageFilterCapabilitiesQueryResponse()
        response.transactionalSubActions = [.transactionalOrders,
                                            .transactionalOthers,
                                            .transactionalFinance,
                                            .transactionalReminders]
        response.promotionalSubActions = [.promotionalOffers,
                                          .promotionalCoupons,
                                          .promotionalOthers]
        completion(response)
    }
}
