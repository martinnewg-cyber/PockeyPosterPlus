import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Список слоёв: выбор активного, добавление, удаление, переход в редактор.
struct LayersSheet: View {
    @ObservedObject var store: PasscodeThemeStore
    @Environment(\.presentationMode) private var presentationMode

    var body: some View {
        NavigationView {
            List {
                Section {
                    ForEach(Array(0..<store.theme.layers.count), id: \.self) { idx in
                        NavigationLink(destination: LayerEditorView(store: store, index: idx)) {
                            row(idx)
                        }
                    }
                    .onDelete { offsets in
                        store.theme.layers.remove(atOffsets: offsets)
                        if store.theme.layers.isEmpty {
                            store.theme.layers = [ThemeLayer(name: "Слой 1")]
                        }
                        store.theme.activeLayer = min(store.theme.activeLayer,
                                                      max(0, store.theme.layers.count - 1))
                        store.save()
                    }
                } header: {
                    SectionCaption(text: "Слои композиции")
                }

                Section {
                    Button {
                        let layer = ThemeLayer(name: "Слой \(store.theme.layers.count + 1)")
                        store.theme.layers.append(layer)
                        store.theme.activeLayer = store.theme.layers.count - 1
                        store.save()
                    } label: {
                        Label("Добавить слой", systemImage: "plus.circle.fill")
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Слои")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Готово") { presentationMode.wrappedValue.dismiss() }
                }
            }
        }
        .navigationViewStyle(.stack)
        .preferredColorScheme(.dark)
    }

    private func row(_ idx: Int) -> some View {
        let layer = store.theme.layers[idx]
        let isActive = store.theme.activeLayer == idx
        return HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(UITheme.field)
                    .frame(width: 42, height: 56)
                if let img = store.image(named: layer.image) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 42, height: 56)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                } else {
                    Image(systemName: "photo")
                        .foregroundColor(UITheme.secondary)
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(layer.name)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.white)
                Text(layer.image == nil ? "нет картинки" : "картинка есть")
                    .font(.system(size: 11))
                    .foregroundColor(UITheme.secondary)
            }

            Spacer()

            if isActive {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(UITheme.accent)
            }
        }
        .contentShape(Rectangle())
    }
}

/// Редактор одного слоя: картинка, масштаб, сдвиг, прозрачность.
struct LayerEditorView: View {
    @ObservedObject var store: PasscodeThemeStore
    let index: Int
    @Environment(\.presentationMode) private var presentationMode

    @State private var showPhotos = false
    @State private var showFiles = false
    @State private var errorText = ""

    private var layer: ThemeLayer {
        store.theme.layers.indices.contains(index) ? store.theme.layers[index] : ThemeLayer()
    }

    private var binding: Binding<ThemeLayer> {
        Binding(
            get: { store.theme.layers.indices.contains(index) ? store.theme.layers[index] : ThemeLayer() },
            set: { newValue in
                guard store.theme.layers.indices.contains(index) else { return }
                store.theme.layers[index] = newValue
                store.save()
            }
        )
    }

    var body: some View {
        Form {
            Section {
                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(UITheme.field)
                            .frame(width: 74, height: 120)
                        if let img = store.image(named: layer.image) {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 74, height: 120)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        } else {
                            Image(systemName: "photo.on.rectangle")
                                .font(.system(size: 22))
                                .foregroundColor(UITheme.secondary)
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        TextField("Название слоя", text: binding.name)
                            .textFieldStyle(.roundedBorder)
                        Button {
                            showPhotos = true
                        } label: {
                            Label("Из Фото", systemImage: "photo")
                        }
                        Button {
                            showFiles = true
                        } label: {
                            Label("Из Файлов", systemImage: "folder")
                        }
                    }
                }
                .padding(.vertical, 4)
            }

            Section {
                Toggle("Сделать активным", isOn: Binding(
                    get: { store.theme.activeLayer == index },
                    set: { on in if on { store.theme.activeLayer = index; store.save() } }
                ))

                Toggle("Виден", isOn: binding.visible)
            }

            Section {
                slider("Масштаб", value: binding.scale, range: 0.5...3.0)
                slider("Сдвиг по X", value: binding.offsetX, range: -0.5...0.5)
                slider("Сдвиг по Y", value: binding.offsetY, range: -0.5...0.5)
                slider("Прозрачность", value: binding.opacity, range: 0...1)
            } header: {
                SectionCaption(text: "Геометрия слоя")
            }

            if !errorText.isEmpty {
                Section {
                    Text(errorText).font(.footnote).foregroundColor(UITheme.danger)
                }
            }

            Section {
                Button(role: .destructive) {
                    guard store.theme.layers.count > 1 else {
                        errorText = "последний слой удалить нельзя"
                        return
                    }
                    store.theme.layers.remove(at: index)
                    store.theme.activeLayer = min(store.theme.activeLayer,
                                                  max(0, store.theme.layers.count - 1))
                    store.save()
                    presentationMode.wrappedValue.dismiss()
                } label: {
                    Label("Удалить слой", systemImage: "trash")
                }
            }
        }
        .navigationTitle(layer.name)
        .navigationBarTitleDisplayMode(.inline)
        .preferredColorScheme(.dark)
        .onAppear {
            if store.theme.layers.indices.contains(index) {
                store.theme.activeLayer = index
                store.save()
            }
        }
        .sheet(isPresented: $showPhotos) {
            PhotoPicker { image in
                do {
                    try store.setImage(image, layerIndex: index)
                    errorText = ""
                } catch {
                    errorText = error.localizedDescription
                }
            }
        }
        .fileImporter(isPresented: $showFiles,
                      allowedContentTypes: [.image],
                      allowsMultipleSelection: false) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                do {
                    try store.importFile(url, layerIndex: index)
                    errorText = ""
                } catch {
                    errorText = error.localizedDescription
                }
            case .failure(let error):
                errorText = error.localizedDescription
            }
        }
    }

    private func slider(_ title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(title)
                Spacer()
                Text(String(format: "%.2f", value.wrappedValue))
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundColor(UITheme.secondary)
            }
            Slider(value: value, in: range)
        }
    }
}
