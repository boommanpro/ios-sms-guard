import SwiftUI

/// 规则列表：查看/编辑/删除/新增
struct RuleListView: View {
    @StateObject private var store = RuleStore()
    @State private var showingAdd = false
    @State private var editingFilter: Filter?

    var body: some View {
        NavigationStack {
            Group {
                if store.filters.isEmpty {
                    emptyState
                } else {
                    List {
                        ForEach(store.filters) { filter in
                            Button {
                                editingFilter = filter
                            } label: {
                                RuleRowView(filter: filter)
                            }
                            .buttonStyle(.plain)
                        }
                        .onDelete(perform: store.remove(at:))
                    }
                }
            }
            .navigationTitle("过滤规则")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingAdd = true } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAdd) {
                RuleEditView { newFilter in
                    store.add(newFilter)
                }
            }
            .sheet(item: $editingFilter) { filter in
                RuleEditView(existing: filter,
                             onSave: { store.update($0) },
                             onDelete: { store.remove(id: $0) })
            }
            .onAppear { store.reload() }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "tray")
                .font(.system(size: 56))
                .foregroundStyle(.secondary)
            Text("暂无规则")
                .font(.headline)
            Text("点击右上角 + 添加，或到「预设」页一键导入中文垃圾短信规则")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
    }
}

struct RuleRowView: View {
    let filter: Filter

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(filter.phrase)
                    .font(.body)
                    .lineLimit(1)
                Spacer()
                actionBadge
            }
            HStack(spacing: 8) {
                Label(filter.type.displayName, systemImage: iconForType)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if filter.useRegex {
                    Label("正则", systemImage: "number")
                        .font(.caption2)
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(Color.orange.opacity(0.2), in: Capsule())
                }
                if filter.isPreset {
                    Label("预设", systemImage: "star.fill")
                        .font(.caption2)
                        .foregroundStyle(.purple)
                }
            }
        }
        .padding(.vertical, 2)
    }

    private var actionBadge: some View {
        Text(filter.action.displayName)
            .font(.caption)
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(colorForAction.opacity(0.2), in: Capsule())
            .foregroundStyle(colorForAction)
    }

    private var iconForType: String {
        switch filter.type {
        case .sender: return "person"
        case .message: return "text.bubble"
        case .any: return "rectangle.split.2x1"
        }
    }

    private var colorForAction: Color {
        switch filter.action {
        case .junk: return .red
        case .allow: return .green
        case .transaction: return .blue
        case .promotion: return .orange
        default: return .gray
        }
    }
}
