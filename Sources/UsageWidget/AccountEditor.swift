import AppKit
import SwiftUI
import UsageCore

struct AccountEditor: View {
    @Bindable var store: UsageStore

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if store.accounts.isEmpty {
                Text("Adicione sua primeira conta: dê um nome e aponte para a pasta de config do Claude Code (ex.: ~/.claude ou ~/.claude-trabalho).")
                    .font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(Array(store.accounts.enumerated()), id: \.element.id) { index, account in
                HStack(spacing: 6) {
                    VStack(alignment: .leading, spacing: 2) {
                        TextField("Nome", text: Binding(
                            get: { account.name },
                            set: { store.rename(account.id, to: $0) }))
                            .textFieldStyle(.roundedBorder)
                        Text(account.configDir).font(.caption2).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
                    }
                    Button { store.move(account.id, by: -1) } label: { Image(systemName: "chevron.up") }
                        .disabled(index == 0)
                    Button { store.move(account.id, by: 1) } label: { Image(systemName: "chevron.down") }
                        .disabled(index == store.accounts.count - 1)
                    Button(role: .destructive) { store.remove(account.id) } label: { Image(systemName: "trash") }
                }
                .buttonStyle(.borderless)
            }
            Divider()
            Text("Nova conta").font(.caption.weight(.semibold))
            TextField("Nome (ex.: Trabalho)", text: $store.draftName)
                .textFieldStyle(.roundedBorder)
            HStack {
                TextField("Pasta (ex.: ~/.claude-trabalho)", text: $store.draftDir)
                    .textFieldStyle(.roundedBorder)
                Button("Escolher…") { chooseFolder() }
            }
            HStack {
                Spacer()
                Button("Adicionar") { store.addDraftAccount() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(!store.canAddDraft)
            }
        }
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.showsHiddenFiles = true
        panel.directoryURL = URL(fileURLWithPath: NSHomeDirectory())
        panel.prompt = "Usar esta pasta"
        NSApp.activate(ignoringOtherApps: true)
        if panel.runModal() == .OK, let url = panel.url {
            store.draftDir = url.path
        }
    }
}
