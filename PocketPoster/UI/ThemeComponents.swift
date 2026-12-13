import SwiftUI
import UIKit

/// Палитра под тёмный экран из скриншотов.
enum UITheme {
    static let bg = Color(hex: 0x0A0A0C)
    static let card = Color(hex: 0x1B1B1E)
    static let field = Color(hex: 0x2C2C2E)
    static let stroke = Color(hex: 0x3A3A3D)
    static let accent = Color(hex: 0x0A84FF)
    static let secondary = Color(hex: 0x9A9AA0)
    static let danger = Color(hex: 0xFF453A)
}

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

/// Степпер «− значение +» под подписью: Высота / Ширина / Оба.
struct StepperBox: View {
    let title: String
    @Binding var value: Int
    var range: ClosedRange<Int> = -99...99
    var enabled: Bool = true

    var body: some View {
        VStack(spacing: 6) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(UITheme.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 0) {
                stepButton("minus") { bump(-1) }
                Spacer(minLength: 0)
                Text("\(value)")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
                    .frame(minWidth: 30)
                Spacer(minLength: 0)
                stepButton("plus") { bump(1) }
            }
            .frame(height: 36)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(UITheme.field))
            .opacity(enabled ? 1 : 0.4)
        }
    }

    private func stepButton(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 32, height: 36)
                .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(!enabled)
    }

    private func bump(_ delta: Int) {
        value = min(range.upperBound, max(range.lowerBound, value + delta))
    }
}

/// Строка-кнопка с иконкой слева и шевроном справа (Слои / Редактировать).
struct NavRow<Trailing: View>: View {
    let title: String
    let systemImage: String
    var iconColor: Color = UITheme.accent
    let action: () -> Void
    let trailing: () -> Trailing

    init(title: String,
         systemImage: String,
         iconColor: Color = UITheme.accent,
         action: @escaping () -> Void,
         @ViewBuilder trailing: @escaping () -> Trailing) {
        self.title = title
        self.systemImage = systemImage
        self.iconColor = iconColor
        self.action = action
        self.trailing = trailing
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(iconColor)
                        .frame(width: 28, height: 28)
                    Image(systemName: systemImage)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                }
                Text(title)
                    .font(.system(size: 17, weight: .regular))
                    .foregroundColor(.white)
                Spacer(minLength: 6)
                trailing()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Color(hex: 0x5A5A5E))
            }
            .padding(.horizontal, 14)
            .frame(height: 52)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(UITheme.card))
            .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
    }
}

/// Круглая «пилюля» с числом справа — счётчик слоёв.
struct CountPill: View {
    let count: Int

    var body: some View {
        Text("\(count)")
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .foregroundColor(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 3)
            .background(Capsule().fill(Color(hex: 0x3A3A3D)))
    }
}

/// Большая синяя кнопка действия в карточке.
struct WideBlueButton: View {
    let title: String
    let systemImage: String
    var enabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: systemImage)
                    .font(.system(size: 14, weight: .bold))
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(UITheme.accent)
            )
            .opacity(enabled ? 1 : 0.45)
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(!enabled)
    }
}

/// Кнопка нижней панели «ДЕЙСТВИЯ».
struct BarButton: View {
    let title: String
    let systemImage: String
    var primary: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.system(size: 12, weight: .semibold))
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 42)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(primary ? UITheme.accent : UITheme.field)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

/// Заголовок секции мелким капсом.
struct SectionCaption: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 11, weight: .semibold))
            .kerning(0.6)
            .foregroundColor(UITheme.secondary)
    }
}
