import SwiftUI
import UIKit

/// Превью экрана блокировки: обои по слою, сетка кружков код-пароля, статус-бар,
/// подсказка Face ID, точки код-пароля, SOS / Отменить.
/// Всё в относительных координатах — одинаково выглядит и в карточке, и в полный размер.
struct LockPreviewView: View {
    let theme: PasscodeTheme
    var image: UIImage? = nil
    var tiles: [UIImage] = []
    var showsChrome: Bool = true

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let k = max(0.28, size.width / 390.0)

            ZStack {
                Color.black
                background(size: size)
                circles(size: size)
                if showsChrome {
                    chrome(size: size, k: k)
                }
            }
            .frame(width: size.width, height: size.height)
            .clipped()
        }
    }

    // MARK: - обои

    @ViewBuilder
    private func background(size: CGSize) -> some View {
        if let img = image {
            if theme.stretch {
                Image(uiImage: img)
                    .resizable()
                    .frame(width: size.width, height: size.height)
                    .scaleEffect(CGFloat(theme.active.scale))
                    .offset(x: CGFloat(theme.active.offsetX) * size.width,
                            y: CGFloat(theme.active.offsetY) * size.height)
                    .opacity(theme.active.visible ? CGFloat(theme.active.opacity) : 0)
                    .clipped()
            } else {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(width: size.width, height: size.height)
                    .scaleEffect(CGFloat(theme.active.scale))
                    .offset(x: CGFloat(theme.active.offsetX) * size.width,
                            y: CGFloat(theme.active.offsetY) * size.height)
                    .opacity(theme.active.visible ? CGFloat(theme.active.opacity) : 0)
                    .clipped()
            }
        } else {
            LinearGradient(colors: [Color(hex: 0x12261F), Color(hex: 0x0B1A18), Color.black],
                           startPoint: .top, endPoint: .bottom)
        }
    }

    // MARK: - кружки клавиатуры

    private func circles(size: CGSize) -> some View {
        let positions = KeypadLayout.positions
        let d = KeypadLayout.diameter * size.width

        return ZStack {
            ForEach(0..<positions.count, id: \.self) { i in
                let c = positions[i]
                Group {
                    if i < tiles.count {
                        Image(uiImage: tiles[i]).resizable()
                    } else {
                        Circle().fill(Color.white.opacity(0.07))
                    }
                }
                .frame(width: d, height: d)
                .clipShape(Circle())
                .overlay(Circle().stroke(Color.white.opacity(0.12), lineWidth: 0.8))
                .position(x: c.cx * size.width, y: c.cy * size.height)
            }
        }
    }

    // MARK: - хром экрана блокировки

    private func chrome(size: CGSize, k: CGFloat) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text("9:41")
                    .font(.system(size: 13 * k, weight: .semibold))
                Spacer()
                HStack(spacing: 4 * k) {
                    Image(systemName: "antenna.radiowaves.left.and.right")
                    Image(systemName: "wifi")
                    Image(systemName: "battery.100")
                }
                .font(.system(size: 11 * k, weight: .semibold))
            }
            .foregroundColor(.white)
            .padding(.horizontal, 22 * k)
            .padding(.top, 10 * k)

            Spacer().frame(height: size.height * 0.055)

            Image(systemName: "lock.fill")
                .font(.system(size: 22 * k, weight: .semibold))
                .foregroundColor(.white)

            Spacer().frame(height: size.height * 0.032)

            Text("Смахните вверх для Face ID\nили введите код-пароль")
                .font(.system(size: 15 * k, weight: .regular))
                .multilineTextAlignment(.center)
                .lineSpacing(2 * k)
                .foregroundColor(.white)
                .padding(.horizontal, 30 * k)

            Spacer().frame(height: size.height * 0.020)

            HStack(spacing: 9 * k) {
                ForEach(0..<dotCount, id: \.self) { _ in
                    Circle()
                        .stroke(Color.white.opacity(0.85), lineWidth: 1.1 * k)
                        .frame(width: 9 * k, height: 9 * k)
                }
            }

            Spacer(minLength: 0)

            HStack {
                Text("SOS")
                Spacer()
                Text("Отменить")
            }
            .font(.system(size: 13 * k, weight: .semibold))
            .foregroundColor(.white)
            .padding(.horizontal, 42 * k)
            .padding(.bottom, 24 * k)
        }
    }

    private var dotCount: Int {
        min(10, max(4, theme.passLength))
    }
}
