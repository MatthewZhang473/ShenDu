import SwiftUI
import UIKit

enum Theme {
    /// Warm paper in light mode, soft ink in dark mode.
    static let background = Color(light: 0xF6F2EA, dark: 0x131614)
    static let card = Color(light: 0xFFFFFF, dark: 0x1E2320)
    /// Slightly deeper paper, for the iPad sidebar.
    static let sidebar = Color(light: 0xEDE7DA, dark: 0x191D1A)
    /// Jade green.
    static let accent = Color(light: 0x3E7C66, dark: 0x7FC4A8)
    /// Warm clay, used for the Rescue entry points.
    static let warm = Color(light: 0xC0683F, dark: 0xE39A72)

    static let rescueGradient = LinearGradient(
        colors: [Color(hex: 0x1F4D43), Color(hex: 0x12262B)],
        startPoint: .top, endPoint: .bottom)
}

extension Color {
    init(hex: UInt32) {
        self.init(uiColor: UIColor(hex: hex))
    }

    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1)
    }
}

extension View {
    /// The standard rounded card used across the app.
    func card() -> some View {
        modifier(CardStyle())
    }
}

private struct CardStyle: ViewModifier {
    @Environment(\.horizontalSizeClass) private var sizeClass

    func body(content: Content) -> some View {
        content
            .padding(sizeClass == .regular ? 22 : 16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: sizeClass == .regular ? 24 : 20, style: .continuous))
    }
}

/// On iPad the screen is larger and held further away, so step all text up one size.
/// It still follows the user's own text-size setting, just one notch larger.
struct LargerTextOnWideScreens: ViewModifier {
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dynamicTypeSize) private var size

    func body(content: Content) -> some View {
        content.dynamicTypeSize(sizeClass == .regular ? size.stepped(by: 1) : size)
    }
}

extension DynamicTypeSize {
    func stepped(by steps: Int) -> DynamicTypeSize {
        let all = DynamicTypeSize.allCases
        guard let index = all.firstIndex(of: self) else { return self }
        return all[min(index + steps, all.count - 1)]
    }
}

/// A scrolling page with a title. Content width is capped so it reads well on iPad.
struct Screen<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.isWideLayout) private var isWide

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: sizeClass == .regular ? 20 : 16) {
                    content
                }
                .padding(.horizontal, sizeClass == .regular ? 32 : 20)
                .padding(.vertical, 12)
                .frame(maxWidth: isWide ? 1000 : 640)
                .frame(maxWidth: .infinity)
            }
            .background(Theme.background)
            .navigationTitle(title)
        }
    }
}

/// Whether the content area is wide enough for two columns (in practice: iPad in landscape).
/// Set by RootView from the measured width.
private struct WideLayoutKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var isWideLayout: Bool {
        get { self[WideLayoutKey.self] }
        set { self[WideLayoutKey.self] = newValue }
    }
}

/// Two side-by-side columns when the content area is wide, one stacked column otherwise.
struct Columns<Left: View, Right: View>: View {
    @ViewBuilder var left: Left
    @ViewBuilder var right: Right
    @Environment(\.isWideLayout) private var isWide

    var body: some View {
        if isWide {
            HStack(alignment: .top, spacing: 20) {
                VStack(alignment: .leading, spacing: 20) { left }
                    .frame(maxWidth: .infinity)
                VStack(alignment: .leading, spacing: 20) { right }
                    .frame(maxWidth: .infinity)
            }
        } else {
            left
            right
        }
    }
}

/// Large filled button.
struct PrimaryButtonStyle: ButtonStyle {
    var color: Color = Theme.accent

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .padding(.vertical, 15)
            .frame(maxWidth: .infinity)
            .background(color.opacity(configuration.isPressed ? 0.75 : 1),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

enum Mood {
    static let symbols = ["cloud.rain", "cloud", "cloud.sun", "sun.max", "sparkles"]
    static let labels = ["Rough", "Low", "Okay", "Good", "Great"]

    static func symbol(_ mood: Int) -> String { symbols[min(max(mood, 1), 5) - 1] }
    static func label(_ mood: Int) -> String { labels[min(max(mood, 1), 5) - 1] }
}

extension Date {
    var startOfDay: Date { Calendar.current.startOfDay(for: self) }

    func adding(days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: days, to: self) ?? self
    }
}
