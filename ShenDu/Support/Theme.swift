import SwiftUI
import UIKit

enum Theme {
    /// Warm paper in light mode, soft ink in dark mode.
    static let background = Color(light: 0xF6F2EA, dark: 0x131614)
    static let card = Color(light: 0xFFFFFF, dark: 0x1E2320)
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
        self
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

/// A scrolling page with a title. Content width is capped so it reads well on iPad.
struct Screen<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    content
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .frame(maxWidth: sizeClass == .regular ? 1000 : 640)
                .frame(maxWidth: .infinity)
            }
            .background(Theme.background)
            .navigationTitle(title)
        }
    }
}

/// Two side-by-side columns when there is room (iPad), one stacked column otherwise
/// (iPhone, or iPad in a narrow split view).
struct Columns<Left: View, Right: View>: View {
    @ViewBuilder var left: Left
    @ViewBuilder var right: Right
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        if sizeClass == .regular {
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 16) { left }
                    .frame(maxWidth: .infinity)
                VStack(alignment: .leading, spacing: 16) { right }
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
