import SwiftUI
import UIKit

struct ProbeView: View {
    @ObservedObject private var log = LogStore.shared

    @State private var report: String = ""
    @State private var busy = false

    var body: some View {
        NavigationView {
            Form {
                Section("Устройство") {
                    Text("iOS \(UIDevice.current.systemVersion) · \(UIDevice.current.model)")
                        .font(.footnote)
                    Button("Подключиться к VoiceShortcuts.xpc") { run { self.testConnect() } }
                }

                Section("Корни, которые отдаёт hotd0g") {
                    Button("Проверить все три") { run { self.testRoots() } }
                }

                Section("Обои") {
                    Button("Список SpringBoard") { run { self.listSpringBoard() } }
                    Button("PosterBoard") { run { self.posterBoard() } }
                    Button("Что реально доступно для записи") { run { self.testCaps() } }
                }

                Section("Код-пароль") {
                    Button("Проверить Keychain") { run { self.testKeychain() } }
                }

                if !report.isEmpty {
                    Section("Результат") {
                        Text(report)
                            .font(.system(.caption2, design: .monospaced))
                            .textSelection(.enabled)
                    }
                }
            }
            .navigationTitle("Проверка")
            .disabled(busy)
            .overlay(alignment: .center) { if busy { ProgressView() } }
        }
        .navigationViewStyle(.stack)
    }

    // MARK: - прогоны

    private func run(_ work: @escaping () -> Void) {
        busy = true
        DispatchQueue.global(qos: .userInitiated).async {
            work()
            DispatchQueue.main.async { busy = false }
        }
    }

    private func emit(_ lines: [String]) {
        let text = lines.joined(separator: "\n")
        for l in lines { log.append(l) }
        DispatchQueue.main.async { report = text }
    }

    private func testConnect() -> Bool {
        let ok = SandboxEscape.shared.connect()
        emit(["connect: \(ok ? "ok" : "нет")"])
        return ok
    }

    private func testRoots() {
        var lines: [String] = []
        if !SandboxEscape.shared.connect() {
            emit(["connect не прошёл — дальше смотреть нечего"])
            return
        }
        for root in ["/private/var/mobile/Media",
                     "/private/var/mobile/Containers/Data/Application",
                     "/private/var/mobile/Library"] {
            let g = SandboxEscape.shared.grantDirectory(root)
            lines.append("\(root)")
            lines.append("  ok=\(g.ok) route=\(g.route.rawValue) token=\(g.tokenClass) writable=\(g.writable)")
            if !g.detail.isEmpty { lines.append("  detail=\(g.detail)") }
            lines.append("  тест записи: \(writeProbe(root))")
        }
        emit(lines)
    }

    /// Реальная проверка записи: создаём и сразу удаляем свой файл.
    private func writeProbe(_ dir: String) -> String {
        let path = dir + "/.ppp-probe-\(Int(Date().timeIntervalSince1970))"
        do {
            try FileBridge.write(Data([0x50, 0x50, 0x50]), to: path)
            let ok = FileBridge.exists(path)
            FileBridge.remove(path)
            return ok ? "пишет" : "файл не появился"
        } catch {
            return "нет: \(error.localizedDescription)"
        }
    }

    private func listSpringBoard() {
        let dir = WallpaperStore.shared.springBoardDir
        let items = FileBridge.list(dir)
        var lines = ["\(dir): \(items.count) записей"]
        for name in items.prefix(40) {
            let size = FileBridge.size(dir + "/" + name)
            lines.append("  \(name)  \(size) Б")
        }
        if items.count > 40 { lines.append("  … ещё \(items.count - 40)") }
        emit(lines)
    }

    private func posterBoard() {
        let store = WallpaperStore.shared
        guard FileBridge.exists(store.posterBoardDir) else {
            emit(["\(store.posterBoardDir): нет — значит обои тут живут по старой схеме SpringBoard"])
            return
        }
        let items = store.posterBoardListing()
        var lines = ["\(store.posterBoardDir): \(items.count) записей (только чтение/бэкап)"]
        for name in items.prefix(40) { lines.append("  \(name)") }
        lines.append("активация постера идёт через XPC PosterBoard с приватным энтайтлментом — эксплойт туда не достаёт")
        emit(lines)
    }

    private func testCaps() {
        var lines: [String] = []
        for cap in WallpaperStore.shared.capabilities() {
            lines.append("[\(cap.available ? "да" : "нет")] \(cap.title) — \(cap.note)")
        }
        emit(lines)
    }

    private func testKeychain() {
        let r = PasscodeStore.shared.report()
        emit(r.lines)
    }
}
