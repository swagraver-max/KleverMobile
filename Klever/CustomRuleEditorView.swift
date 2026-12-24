import SwiftUI

struct CustomRuleEditorView: View {
    @Environment(\.dismiss) private var dismiss
    let theme: KleverTheme
    let onSave: (CustomCodeRule) -> Void
    let onDelete: (UUID) -> Void

    @State private var draft: CustomCodeRule
    private let isNew: Bool

    init(theme: KleverTheme, rule: CustomCodeRule, onSave: @escaping (CustomCodeRule) -> Void, onDelete: @escaping (UUID) -> Void) {
        self.theme = theme
        self.onSave = onSave
        self.onDelete = onDelete
        _draft = State(initialValue: rule)
        self.isNew = rule.site.isEmpty && rule.css.isEmpty && rule.js.isEmpty
    }

    private var canSave: Bool {
        draft.hasCode && !draft.site.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        ZStack {
            theme.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(isNew ? "Новое правило" : "Правило для сайта")
                            .font(.system(size: 21, weight: .bold, design: .rounded))
                            .foregroundColor(theme.text)
                        Spacer()
                        Button("Отмена") {
                            dismiss()
                        }
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundColor(theme.dim)
                    }

                    TextField("Сайт: например, youtube.com (или * для всех сайтов)", text: $draft.site)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .keyboardType(.URL)
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundColor(theme.text)
                        .tint(theme.accent)
                        .padding(.horizontal, 14)
                        .frame(height: 46)
                        .background(fieldBackground)

                    Toggle(isOn: $draft.enabled) {
                        Text("Включено")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundColor(theme.text)
                    }
                    .tint(theme.accent)

                    Text("CSS (применяется к выбранному сайту)")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(theme.dim)
                    TextEditor(text: $draft.css)
                        .font(.system(size: 13, design: .monospaced))
                        .foregroundColor(theme.text)
                        .scrollContentBackground(.hidden)
                        .padding(8)
                        .frame(height: 130)
                        .background(fieldBackground)
                        .autocorrectionDisabled(true)
                        .textInputAutocapitalization(.never)

                    Text("JavaScript (необязательно)")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(theme.dim)
                    TextEditor(text: $draft.js)
                        .font(.system(size: 13, design: .monospaced))
                        .foregroundColor(theme.text)
                        .scrollContentBackground(.hidden)
                        .padding(8)
                        .frame(height: 100)
                        .background(fieldBackground)
                        .autocorrectionDisabled(true)
                        .textInputAutocapitalization(.never)

                    Button {
                        onSave(draft)
                        dismiss()
                    } label: {
                        Text("Сохранить")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(theme.ink)
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(RoundedRectangle(cornerRadius: 15, style: .continuous).fill(theme.accent))
                    }
                    .buttonStyle(.plain)
                    .disabled(!canSave)
                    .opacity(canSave ? 1.0 : 0.5)

                    if !isNew {
                        Button(role: .destructive) {
                            onDelete(draft.id)
                            dismiss()
                        } label: {
                            Text("Удалить правило")
                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                                .foregroundColor(Color(hex: 0xFF6B6B))
                                .frame(maxWidth: .infinity)
                                .frame(height: 40)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(18)
            }
        }
        .preferredColorScheme(.dark)
    }

    private var fieldBackground: some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(theme.card)
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(theme.accent.opacity(0.25), lineWidth: 1)
            )
    }
}
