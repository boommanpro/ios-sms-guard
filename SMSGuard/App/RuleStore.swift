import Foundation
import SwiftUI

/// 规则状态管理：加载/增删改，统一通过 FilterStoreFile 持久化到 App Group
@MainActor
final class RuleStore: ObservableObject {

    @Published var filters: [Filter] = []
    @Published var loadError: String?

    private let store = FilterStoreFile()

    init() {
        reload()
    }

    func reload() {
        filters = store.load()
        loadError = filters.isEmpty ? nil : nil
    }

    func add(_ filter: Filter) {
        if store.add(filter) { reload() }
    }

    func update(_ filter: Filter) {
        if store.update(filter) { reload() }
    }

    func remove(at offsets: IndexSet) {
        for idx in offsets {
            if store.remove(id: filters[idx].id) { }
        }
        reload()
    }

    func remove(id: UUID) {
        if store.remove(id: id) { reload() }
    }

    func importPresets(_ presets: [Filter]) {
        var current = store.load()
        let existingPhrases = Set(current.map { "\($0.type)|\($0.phrase)|\($0.action)" })
        for p in presets {
            let key = "\(p.type)|\(p.phrase)|\(p.action)"
            if !existingPhrases.contains(key) {
                current.append(p)
            }
        }
        _ = store.save(current)
        reload()
    }

    func reset() {
        if store.reset() { reload() }
    }
}
