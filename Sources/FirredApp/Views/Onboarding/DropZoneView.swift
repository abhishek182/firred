import SwiftUI
import FirredCore

/// Drop zone for dragging or picking statement files (PDF, CSV, XLSX, TXT).
public struct DropZoneView: View {
    @Bindable public var store: OnboardingStore
    @State private var isTargeted = false
    @Environment(\.colorScheme) var colorScheme

    public init(store: OnboardingStore) {
        self.store = store
    }

    public var body: some View {
        let theme = TactileTheme(colorScheme: colorScheme)

        VStack(spacing: 16) {
            if store.stagedFiles.isEmpty {
                // Empty drop zone
                VStack(spacing: 12) {
                    Image(systemName: "doc.badge.plus")
                        .font(.system(size: 36))
                        .foregroundStyle(isTargeted ? Color.amber : theme.textSecondary)

                    Text("Drop statement files here")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(theme.textPrimary)

                    Text("PDF · CSV · XLSX · TXT")
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundStyle(theme.textSecondary)

                    Text("Supports CAMS CAS, Zerodha, Charles Schwab, Merrill Lynch, INDmoney, and generic broker exports")
                        .font(.system(size: 10))
                        .foregroundStyle(theme.textSecondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 400)

                    Button(action: pickFiles) {
                        HStack(spacing: 6) {
                            Image(systemName: "folder.badge.plus")
                            Text("Browse Files")
                        }
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(theme.textPrimary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .insetPanel()
                    }
                    .buttonStyle(.plain)
                }
                .frame(maxWidth: .infinity)
                .padding(32)
            } else {
                // File chips list
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(store.stagedFiles) { file in
                        HStack(spacing: 10) {
                            // Format badge
                            Text(file.detectedFormatBadge)
                                .font(.system(size: 9, weight: .black, design: .monospaced))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(badgeColor(for: file.fileExtension))
                                .cornerRadius(4)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(file.fileName)
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(theme.textPrimary)
                                    .lineLimit(1)

                                Text(formatFileSize(file.fileSize))
                                    .font(.system(size: 10))
                                    .foregroundStyle(theme.textSecondary)
                            }

                            if file.isPDF {
                                // Password field for locked PDFs
                                HStack(spacing: 4) {
                                    Image(systemName: "lock.fill")
                                        .font(.system(size: 9))
                                        .foregroundStyle(Color.amber)
                                    SecureField("Password", text: Binding(
                                        get: { file.password },
                                        set: { store.setPassword(for: file.id, password: $0) }
                                    ))
                                    .textFieldStyle(.plain)
                                    .font(.system(size: 11))
                                    .frame(width: 120)
                                    .padding(4)
                                    .insetPanel()
                                }
                            }

                            Spacer()

                            Button(action: { store.removeFile(id: file.id) }) {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 14))
                                    .foregroundStyle(theme.textSecondary)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(10)
                        .insetPanel()
                    }

                    // Add more files button
                    Button(action: pickFiles) {
                        HStack(spacing: 6) {
                            Image(systemName: "plus.circle.fill")
                            Text("Add More Files")
                        }
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Color.amber)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 4)
                }
            }
        }
        .padding(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(
                    isTargeted ? Color.amber : theme.cardBorder,
                    style: StrokeStyle(lineWidth: isTargeted ? 2 : 1, dash: store.stagedFiles.isEmpty ? [8, 4] : [])
                )
        )
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(isTargeted ? Color.amber.opacity(0.05) : Color.clear)
        )
        .onDrop(of: [.fileURL], isTargeted: $isTargeted) { providers in
            handleDrop(providers)
        }
    }

    // MARK: - File Picker

    private func pickFiles() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.pdf, .commaSeparatedText, .plainText, .data]
        panel.title = "Select Statement Files"

        if panel.runModal() == .OK {
            store.addFiles(panel.urls)
        }
    }

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        var handled = false
        for provider in providers {
            provider.loadItem(forTypeIdentifier: "public.file-url", options: nil) { data, _ in
                guard let data = data as? Data,
                      let urlString = String(data: data, encoding: .utf8),
                      let url = URL(string: urlString) else { return }

                DispatchQueue.main.async {
                    store.addFiles([url])
                }
            }
            handled = true
        }
        return handled
    }

    // MARK: - Helpers

    private func badgeColor(for ext: String) -> Color {
        switch ext.lowercased() {
        case "pdf": return Color(hex: "ef4444")
        case "csv": return Color(hex: "10b981")
        case "xlsx": return Color(hex: "3b82f6")
        case "txt": return Color(hex: "94a3b8")
        default: return Color(hex: "6366f1")
        }
    }

    private func formatFileSize(_ bytes: Int64) -> String {
        if bytes < 1024 { return "\(bytes) B" }
        if bytes < 1_048_576 { return String(format: "%.1f KB", Double(bytes) / 1024) }
        return String(format: "%.1f MB", Double(bytes) / 1_048_576)
    }
}
