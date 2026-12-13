import SwiftUI
import UIKit

/// Экран «Кастомизация пароля» — по мотивам Swiss Knife:
/// слои, интерактивное превью, кастомное разрешение (высота / ширина / оба),
/// «растянуть», нарезка на кружочки, нижняя панель действий.
struct PasscodeStudioView: View {
    @ObservedObject private var store = PasscodeThemeStore.shared

    @State private var showLayers = false
    @State private var alertTitle = ""
    @State private var alertText = ""
    @State private var showAlert = false

    private var theme: PasscodeTheme { store.theme }

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    layersRow
                    previewHeader
                    card
                    editRow
                    footnote
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 16)
            }
            .background(UITheme.bg.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Кастомизация пароля")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.white)
                }
            }
            .safeAreaInset(edge: .bottom) { actionBar }
            .onChange(of: store.theme) { _ in store.save() }
            .sheet(isPresented: $showLayers) {
                LayersSheet(store: store)
            }
            .alert(isPresented: $showAlert) {
                Alert(title: Text(alertTitle),
                      message: Text(alertText),
                      dismissButton: .default(Text("Ок")))
            }
        }
        .navigationViewStyle(.stack)
    }

    // MARK: - строки

    private var layersRow: some View {
        NavRow(title: "Слои",
               systemImage: "square.grid.2x2.fill",
               action: { showLayers = true }) {
            CountPill(count: theme.layers.count)
        }
    }

    private var editRow: some View {
        NavRow(title: "Редактировать",
               systemImage: "slider.horizontal.3",
               iconColor: Color(hex: 0x3A3A3D),
               action: { showLayers = true }) {
            EmptyView()
        }
    }

    private var previewHeader: some View {
        HStack(spacing: 10) {
            SectionCaption(text: "Интерактивное превью")
            Spacer()
            Menu {
                ForEach(DevicePresets.all) { preset in
                    Button {
                        store.theme.device = preset.id
                        store.save()
                    } label: {
                        if preset.id == theme.device {
                            Label(preset.id, systemImage: "checkmark")
                        } else {
                            Text(preset.id)
                        }
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Text(theme.device)
                        .font(.system(size: 12, weight: .semibold))
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 9, weight: .bold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 11)
                .padding(.vertical, 7)
                .background(Capsule().fill(UITheme.field))
            }
        }
        .padding(.top, 4)
    }

    // MARK: - карточка с настройками

    private var card: some View {
        VStack(spacing: 14) {
            HStack(spacing: 8) {
                Text("Кастомизированное разрешение (res)")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 6)
                Toggle("", isOn: $store.theme.customResolution)
                    .labelsHidden()
                    .toggleStyle(SwitchToggleStyle(tint: UITheme.accent))
            }

            HStack(spacing: 10) {
                StepperBox(title: "Высота",
                           value: $store.theme.res.height,
                           enabled: theme.customResolution)
                StepperBox(title: "Ширина",
                           value: $store.theme.res.width,
                           enabled: theme.customResolution)
                StepperBox(title: "Оба",
                           value: $store.theme.res.both,
                           enabled: theme.customResolution)
            }

            HStack(spacing: 6) {
                Text("База: \(theme.baseText)")
                    .foregroundColor(UITheme.secondary)
                Spacer(minLength: 4)
                Text("Итого: \(theme.totalText)")
                    .foregroundColor(UITheme.accent)
            }
            .font(.system(size: 12, weight: .medium, design: .rounded))
            .padding(.horizontal, 11)
            .frame(maxWidth: .infinity)
            .frame(height: 34)
            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(UITheme.field))

            HStack {
                Text("Растянуть")
                    .font(.system(size: 15, weight: .regular))
                    .foregroundColor(.white)
                Spacer()
                Toggle("", isOn: $store.theme.stretch)
                    .labelsHidden()
                    .toggleStyle(SwitchToggleStyle(tint: UITheme.accent))
            }

            WideBlueButton(title: "Нарезать на кружочки",
                           systemImage: "square.grid.2x2.fill") {
                sliceTiles()
            }

            preview
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(UITheme.card))
    }

    private var preview: some View {
        ZStack {
            LockPreviewView(theme: theme,
                            image: store.activeImage(),
                            tiles: store.previewTiles())
                .id("preview-\(store.revision)-\(theme.tiles.count)")
        }
        .frame(height: 430)
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(UITheme.stroke, lineWidth: 1)
        )
    }

    private var footnote: some View {
        Text("Кружки нарезаются из активного слоя и ложатся в превью. Сам код-пароль этим эксплойтом не ставится: он и его хэш лежат в /private/var/Keychains/keychain-2.db под securityd, а hotd0g Keychain не отдаёт.")
            .font(.system(size: 11))
            .foregroundColor(UITheme.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 4)
    }

    // MARK: - нижняя панель

    private var actionBar: some View {
        VStack(spacing: 8) {
            HStack {
                SectionCaption(text: "Действия")
                Spacer()
                if !store.status.isEmpty {
                    Text(store.status)
                        .font(.system(size: 11))
                        .foregroundColor(UITheme.secondary)
                        .lineLimit(1)
                }
            }
            HStack(spacing: 10) {
                BarButton(title: "Применить", systemImage: "checkmark.circle", primary: true) {
                    applyTheme()
                }
                BarButton(title: "Экспорт", systemImage: "square.and.arrow.up") {
                    exportTheme()
                }
                BarButton(title: "Сброс", systemImage: "arrow.counterclockwise") {
                    store.reset()
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 6)
        .background(
            UITheme.bg
                .overlay(Rectangle().fill(UITheme.stroke).frame(height: 0.5), alignment: .top)
                .ignoresSafeArea(edges: .bottom)
        )
    }

    // MARK: - действия

    private func sliceTiles() {
        do {
            let n = try store.makeTiles()
            alertTitle = "Готово"
            alertText = "Нарезал \(n) кружков и положил их в превью."
            showAlert = true
        } catch {
            alertTitle = "Не вышло"
            alertText = error.localizedDescription
            showAlert = true
        }
    }

    private func applyTheme() {
        switch store.apply() {
        case .applied(let message):
            alertTitle = "Применено"
            alertText = message
        case .unsupported(let reason):
            alertTitle = "Не применяется"
            alertText = reason
        }
        showAlert = true
    }

    private func exportTheme() {
        do {
            let url = try store.export()
            alertTitle = "Экспорт готов"
            alertText = "\(url.lastPathComponent)\nFiles → Pocket Poster+ → PasscodeTheme → exports"
            showAlert = true
        } catch {
            alertTitle = "Не вышло"
            alertText = error.localizedDescription
            showAlert = true
        }
    }
}
