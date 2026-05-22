import SwiftUI

struct ExportSheetView: View {

    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var customFolder: URL? = nil
    @State private var isRunning = false
    @State private var completed = 0
    @State private var total = 0
    @State private var failedCount = 0

    var body: some View {
        @Bindable var bindableStore = store

        VStack(spacing: 0) {
            // Title bar
            HStack {
                Text("Export \(store.selectedImages.count) Image\(store.selectedImages.count == 1 ? "" : "s")")
                    .font(.headline)
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                        .imageScale(.large)
                }
                .buttonStyle(.plain)
            }
            .padding()

            Divider()

            // Settings
            Form {
                Section("Output") {
                    Picker("Destination", selection: $bindableStore.exportSettings.destination) {
                        ForEach(ExportSettings.Destination.allCases) { d in
                            Text(d.displayName).tag(d)
                        }
                    }

                    if store.exportSettings.destination == .subfolder {
                        TextField("Subfolder name", text: $bindableStore.exportSettings.subfolderName)
                    }

                    if store.exportSettings.destination == .custom {
                        HStack {
                            Text(customFolder?.lastPathComponent ?? "Not selected")
                                .foregroundStyle(customFolder == nil ? .secondary : .primary)
                            Spacer()
                            Button("Choose…") { pickFolder() }
                        }
                    }
                }

                Section("Quality") {
                    LabeledContent("JPEG Quality") {
                        HStack {
                            Slider(value: $bindableStore.exportSettings.jpegQuality, in: 0.6...1.0)
                                .frame(width: 140)
                            Text("\(Int(store.exportSettings.jpegQuality * 100))%")
                                .monospacedDigit()
                                .frame(width: 36)
                        }
                    }
                    Picker("Color Space", selection: $bindableStore.exportSettings.colorSpace) {
                        ForEach(ExportSettings.ColorSpaceOption.allCases) { cs in
                            Text(cs.rawValue).tag(cs)
                        }
                    }
                }

                Section("Naming") {
                    TextField("Prefix", text: $bindableStore.exportSettings.namingPrefix)
                    TextField("Suffix", text: $bindableStore.exportSettings.namingSuffix)
                    Toggle("Preserve Metadata (EXIF)", isOn: $bindableStore.exportSettings.preserveMetadata)
                }
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)

            Divider()

            // Progress or action buttons
            if isRunning {
                VStack(spacing: 8) {
                    ProgressView(value: Double(completed), total: Double(max(total, 1)))
                        .tint(.fujiAccent)
                    Text("\(completed) / \(total) exported")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding()
            } else {
                HStack {
                    if failedCount > 0 {
                        Label("\(failedCount) failed", systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.orange)
                            .font(.caption)
                    }
                    Spacer()
                    Button("Cancel") { dismiss() }
                        .keyboardShortcut(.cancelAction)
                    Button("Export") { runExport() }
                        .keyboardShortcut(.defaultAction)
                        .buttonStyle(.borderedProminent)
                        .tint(.fujiAccent)
                        .disabled(store.selectedImages.isEmpty)
                }
                .padding()
            }
        }
        .frame(width: 440)
        .background(Color.fujiBackground)
    }

    private func pickFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles      = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK {
            customFolder = panel.url
        }
    }

    private func runExport() {
        let jobs = store.makeExportJobs(customFolder: customFolder)
        total = jobs.count
        completed = 0
        failedCount = 0
        isRunning = true

        Task {
            let results = await ExportPipeline.shared.export(jobs: jobs) { done, t in
                Task { @MainActor in
                    self.completed = done
                    self.total = t
                }
            }
            let failures = results.filter {
                if case .failure = $0 { return true }
                return false
            }
            await MainActor.run {
                self.failedCount = failures.count
                self.isRunning = false
                if failures.isEmpty { dismiss() }
            }
        }
    }
}
