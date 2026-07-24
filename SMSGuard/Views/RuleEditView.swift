import SwiftUI

/// 新增/编辑规则
struct RuleEditView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var phrase = ""
    @State private var type: FilterType = .message
    @State private var action: FilterDestination = .junk
    @State private var subAction: FilterDestination = .none
    @State private var useRegex = false
    @State private var caseSensitive = false

    /// 编辑模式：保留原 id 与 isPreset，确保 update 能定位、预设标记不丢失
    private let editingId: UUID?
    private let editingIsPreset: Bool

    private let onSave: (Filter) -> Void
    private let onDelete: ((UUID) -> Void)?

    init(existing: Filter? = nil,
         onSave: @escaping (Filter) -> Void,
         onDelete: ((UUID) -> Void)? = nil) {
        self.onSave = onSave
        self.onDelete = onDelete
        if let f = existing {
            self.editingId = f.id
            self.editingIsPreset = f.isPreset
            _phrase = State(initialValue: f.phrase)
            _type = State(initialValue: f.type)
            _action = State(initialValue: f.action)
            _subAction = State(initialValue: f.subAction)
            _useRegex = State(initialValue: f.useRegex)
            _caseSensitive = State(initialValue: f.caseSensitive)
        } else {
            self.editingId = nil
            self.editingIsPreset = false
        }
    }

    private var isEditing: Bool { editingId != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section("关键词 / 正则") {
                    TextField("输入关键词或正则表达式", text: $phrase, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section("匹配位置") {
                    Picker("位置", selection: $type) {
                        ForEach(FilterType.allCases, id: \.self) { Text($0.displayName).tag($0) }
                    }
                }

                Section("归类动作") {
                    Picker("动作", selection: $action) {
                        ForEach(mainActions, id: \.self) { Text($0.displayName).tag($0) }
                    }
                    if action == .transaction || action == .promotion {
                        Picker("子分类", selection: $subAction) {
                            ForEach(subActions(for: action), id: \.self) { Text($0.displayName).tag($0) }
                        }
                    }
                }

                Section("选项") {
                    Toggle("使用正则表达式", isOn: $useRegex)
                    Toggle("区分大小写", isOn: $caseSensitive)
                }

                if useRegex {
                    Section {
                        Label("正则将自动做安全检查与超时保护", systemImage: "shield.lefthalf.filled")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                if isEditing {
                    Section {
                        Button("删除此规则", role: .destructive) {
                            if let id = editingId { onDelete?(id) }
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle(isEditing ? "编辑规则" : "新建规则")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let f = Filter(id: editingId ?? UUID(),
                                      phrase: phrase,
                                      type: type,
                                      action: action,
                                      subAction: subAction,
                                      useRegex: useRegex,
                                      caseSensitive: caseSensitive,
                                      isPreset: editingIsPreset)
                        onSave(f)
                        dismiss()
                    }
                    .disabled(phrase.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private var mainActions: [FilterDestination] {
        [.allow, .junk, .transaction, .promotion]
    }

    private func subActions(for action: FilterDestination) -> [FilterDestination] {
        switch action {
        case .transaction:
            return [.none, .transactionOrder, .transactionFinance, .transactionReminders, .transactionOther]
        case .promotion:
            return [.none, .promotionOffers, .promotionCoupons, .promotionOther]
        default:
            return [.none]
        }
    }
}
