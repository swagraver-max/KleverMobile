import SwiftUI

struct FindBarView: View {
    @EnvironmentObject var engine: BrowserEngine
    let theme: KleverTheme
    @State private var query: String = ""
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(theme.accent)
            TextField("Найти на странице", text: $query)
                .focused($focused)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .submitLabel(.search)
                .onSubmit {
                    engine.findOnPage(query, backwards: false)
                }
                .onChange(of: query) { value in
                    engine.findOnPage(value, backwards: false)
                }
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundColor(theme.text)
                .tint(theme.accent)
            if !engine.findStatus.isEmpty {
                Text(engine.findStatus)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundColor(theme.dim)
                    .lineLimit(1)
                    .fixedSize()
            }
            Button {
                engine.findOnPage(query, backwards: true)
            } label: {
                Image(systemName: "chevron.up")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(theme.text)
                    .frame(width: 30, height: 34)
            }
            .buttonStyle(.plain)
            Button {
                engine.findOnPage(query, backwards: false)
            } label: {
                Image(systemName: "chevron.down")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(theme.text)
                    .frame(width: 30, height: 34)
            }
            .buttonStyle(.plain)
            Button("Готово") {
                engine.hideFindBar()
            }
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .foregroundColor(theme.accent)
        }
        .padding(.horizontal, 12)
        .frame(height: 48)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(theme.card.opacity(0.96))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(theme.accent.opacity(0.35), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.3), radius: 14, x: 0, y: 6)
        )
        .onAppear {
            focused = true
        }
    }
}
