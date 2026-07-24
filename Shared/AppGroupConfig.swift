import Foundation

/// 全局常量：App Group 与共享文件名。主 App 与扩展共用，避免不一致（风险点 #1）。
enum AppGroupConfig {
    static let groupIdentifier = "group.com.boommanpro.smsfilter"
    static let filtersFileName = "filters.json"
    static let logSubsystem = "com.boommanpro.smsfilter"
}
