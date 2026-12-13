import SwiftUI
import UniformTypeIdentifiers

struct ApplyView: View {
    @ObservedObject private var log = LogStore.shared

    @State private var showPicker = false
    @State private var busy = false
    @State private var banner: String = ""
    @State private var tendies: TendiesPackage?
    @State private var passthm: PassthmPackage?
    @State private var appliedPaths: [String] = []
    @State private var caps: [WallpaperCapability] = []

    var body: some View {
        NavigationView {
            Form {
                Section("Пак") {
                    Button {
                        showPicker = true
                    } label: {
                        Label("Выбрать .tendies / .passthm", systemImage: "folder")
                    }

                    if let t = tendies {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(t.title).font(.headline)
                            Text("\(t.manifest.items.count) шт · \(t.totalBytes / 1024) КБ")
                                .font(.caption).foregroundColor(.secondary)
                            ForEach(t.manifest.items, id: \.id) { item in
                                Text("• \(item.label ?? item.id) — \(item.slot.title)")
                                    .font(.caption)
                            }
                        }
                    }

                    if let p = passthm {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(p.title).font(.headline)
                            ForEach(p.summary, id: \.self) { line in
                                Text("• \(line)").font(.caption)
                            }
                        }
                    }
                }

                Section("Куда писать") {
                    if caps.isEmpty {
                        Text("проверяю доступ…").font(.caption).foregroundColor(.secondary)
                    }
                    ForEach(caps, id: \.id) { cap in
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Image(systemName: cap.available ? "checkmark.circle.fill" : "xmark.circle")
                                    .foregroundColor(cap.available ? .green : .secondary)
                                Text(cap.title).font(.subheadline)
                            }
                            Text(cap.note).font(.caption2).foregroundColor(.secondary)
                        }
                    }
                }

                Section("Действия") {
                    Button("Применить обои (SpringBoard)") { applySpringBoard() }
                        .disabled(busy || tendies == nil)
                    Button("Скопировать в Фото (DCIM)") { exportPhotos() }
                        .disabled(busy || tendies == nil)
                    Button("Применить .passthm") { applyPassthm() }
                        .disabled(busy || passthm == nil)
                    Button("Перечитать доступ") { refreshCaps() }
                        .disabled(busy)
                }

                if !appliedPaths.isEmpty {
                    Section("Записано") {
                        ForEach(appliedPaths, id: \.self) { p in
                            Text(p).font(.system(.caption2, design: .monospaced))
                        }
                    }
                }

                if !banner.isEmpty {
                    Section("Итог") {
                        Text(banner).font(.footnote)
                    }
                }
            }
            .navigationTitle("Pocket Poster+")
            .disabled(busy)
            .overlay(alignment: .center) { if busy { ProgressView("работаю…") } }
            .onAppear { refreshCaps() }
            .fileImporter(isPresented: $showPicker, allowedContentTypes: [.data], allowsMultipleSelection: false) { result in
                switch result {
                case .success(let urls):
                    guard let url = urls.first else { return }
                    load(url)
                case .failure(let e):
                    banner = "не выбрал файл: \(e.localizedDescription)"
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    // MARK: - загрузка

    private func load(_ url: URL) {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }

        let name = url.lastPathComponent.lowercased()
        do {
            if name.hasSuffix(".passthm") {
                passthm = try PassthmPackage.load(from: url)
                tendies = nil
                banner = "пакет \(url.lastPathComponent) прочитан"
                log.append("passthm: \(url.lastPathComponent)")
            } else {
                tendies = try TendiesPackage.load(from: url)
                passthm = nil
                banner = "пакет \(url.lastPathComponent) прочитан"
                log.append("tendies: \(url.lastPathComponent), items=\(tendies?.manifest.items.count ?? 0)")
            }
        } catch {
            banner = "не разобрал: \(error.localizedDescription)"
            log.append("ошибка пакета: \(error.localizedDescription)")
        }
    }

    // MARK: - действия

    private func refreshCaps() {
        busy = true
        DispatchQueue.global(qos: .userInitiated).async {
            _ = SandboxEscape.shared.connect()
            let result = WallpaperStore.shared.capabilities()
            DispatchQueue.main.async {
                caps = result
                busy = false
            }
        }
    }

    private func applySpringBoard() {
        guard let pack = tendies else { return }
        busy = true
        banner = ""
        let logger = log
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                let paths = try WallpaperStore.shared.applyLegacy(pack) { line in
                    logger.append(line)
                }
                let notified = Respring.bestEffort()
                logger.append("notify: \(notified.isEmpty ? "никто не ответил" : notified.joined(separator: ", "))")
                DispatchQueue.main.async {
                    appliedPaths = paths
                    banner = paths.isEmpty
                        ? "ничего не записалось — смотри лог"
                        : "записал \(paths.count) файл(ов). Если обои не сменились — ребут: процессом SpringBoard мы управлять не можем."
                    busy = false
                }
            } catch {
                DispatchQueue.main.async {
                    banner = "не вышло: \(error.localizedDescription)"
                    busy = false
                }
            }
        }
    }

    private func exportPhotos() {
        guard let pack = tendies else { return }
        busy = true
        banner = ""
        let logger = log
        DispatchQueue.global(qos: .userInitiated).async {
            var done: [String] = []
            var lastError: String?
            for item in pack.manifest.items {
                guard let data = pack.data(for: item) else { continue }
                do {
                    let p = try WallpaperStore.shared.exportToPhotos(data, label: item.label ?? item.id) { line in
                        logger.append(line)
                    }
                    done.append(p)
                } catch {
                    lastError = error.localizedDescription
                }
            }
            DispatchQueue.main.async {
                appliedPaths = done
                if let e = lastError, done.isEmpty {
                    banner = "не вышло: \(e)"
                } else {
                    banner = "скопировал в Фото: \(done.count) шт. Дальше Настройки → Обои."
                }
                busy = false
            }
        }
    }

    private func applyPassthm() {
        guard let pack = passthm else { return }
        switch PasscodeStore.shared.apply(pack) {
        case .applied(let m):
            banner = m
        case .unsupported(let reason):
            banner = reason
            log.append("passthm: \(reason)")
        }
    }
}
