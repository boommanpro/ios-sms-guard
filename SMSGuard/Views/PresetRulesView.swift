import SwiftUI

/// 预设规则：按分组一键导入中文垃圾短信规则
struct PresetRulesView: View {
    @StateObject private var store = RuleStore()

    var body: some View {
        NavigationStack {
            List {
                ForEach(PresetRules.groups) { group in
                    Section {
                        HStack {
                            Image(systemName: group.icon)
                                .font(.title3)
                                .foregroundStyle(.tint)
                                .frame(width: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(group.title).font(.headline)
                                Text(group.desc).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("导入") { importGroup(group) }
                                .buttonStyle(.borderedProminent)
                                .controlSize(.small)
                        }
                    }
                }

                Section {
                    Button("一键导入全部预设") {
                        store.importPresets(PresetRules.allFilters)
                    }
                    Button("清空所有规则", role: .destructive) {
                        store.reset()
                    }
                }
            }
            .navigationTitle("预设规则")
            .onAppear { store.reload() }
        }
    }

    private func importGroup(_ group: PresetRules.Group) {
        store.importPresets(group.filters)
    }
}
