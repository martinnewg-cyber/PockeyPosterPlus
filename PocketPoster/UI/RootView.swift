import SwiftUI

struct RootView: View {
    @State private var tab = 1

    var body: some View {
        TabView(selection: $tab) {
            ApplyView()
                .tabItem { Label("Обои", systemImage: "photo.on.rectangle") }
                .tag(0)

            PasscodeStudioView()
                .tabItem { Label("Пароль", systemImage: "circle.grid.3x3") }
                .tag(1)

            ProbeView()
                .tabItem { Label("Проверка", systemImage: "stethoscope") }
                .tag(2)

            LogView()
                .tabItem { Label("Лог", systemImage: "text.alignleft") }
                .tag(3)
        }
        .preferredColorScheme(.dark)
    }
}

struct LogView: View {
    @ObservedObject private var log = LogStore.shared

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                ScrollViewReader { proxy in
                    ScrollView {
                        Text(log.lines.isEmpty ? "пусто" : log.text)
                            .font(.system(.caption, design: .monospaced))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .id("end")
                    }
                    .onChange(of: log.lines.count) { _ in
                        withAnimation { proxy.scrollTo("end", anchor: .bottom) }
                    }
                }
            }
            .navigationTitle("Лог")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Очистить") { log.clear() }
                }
            }
        }
        .navigationViewStyle(.stack)
    }
}
