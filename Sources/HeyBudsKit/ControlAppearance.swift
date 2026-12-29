import SwiftUI
import AppKit

private enum ListeningFeedback: EnvironmentKey {
    static let defaultValue = 0.0
}

private extension EnvironmentValues {
    var listeningFeedback: Double {
        get { self[ListeningFeedback.self] }
        set { self[ListeningFeedback.self] = newValue }
    }
}

package struct ListeningSurface<S:Shape>:ViewModifier {
    package let selected:Bool
    package let shape:S
    @Environment(\.listeningFeedback) private var feedback
    private let transparencyOverride:Bool?
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    package init(selected:Bool,shape:S,reduceTransparency:Bool?=nil) {
        self.selected=selected; self.shape=shape; self.transparencyOverride=reduceTransparency
    }

    @ViewBuilder package func body(content:Content) -> some View {
        // Glass composites over sibling overlays. Keep the feedback on
        // the symbol itself so it stays visible at increased contrast.
        let face = content.overlay {
            shape.fill(Color.primary.opacity(feedback)).allowsHitTesting(false)
        }
        if transparencyOverride ?? reduceTransparency {
            face.background(selected ? Color.accentColor : Color(nsColor:.controlBackgroundColor),in:shape)
        } else {
            face.glassEffect(selected ? .regular.tint(.accentColor).interactive() : .regular.interactive(), in: shape)
        }
    }
}

package struct BluetoothStatusButton: View {
    package init(connected: Bool, actionLabel: String, state: String, action: @escaping () -> Void) {
        self.connected=connected; self.actionLabel=actionLabel; self.state=state; self.action=action
    }
    package let connected: Bool
    package let actionLabel: String
    package let state: String
    package let action: () -> Void

    package var body: some View {
        Button(action: action) {
            BluetoothGlyph(connected: connected).frame(width: 28, height: 28)
        }
        .buttonStyle(.glass).buttonBorderShape(.circle)
        .accessibilityLabel(actionLabel).accessibilityValue(state)
        .help(state + " · " + actionLabel)
    }
}

/// Every custom row uses the same transient feedback. Only values confirmed
/// by the model may draw a persistent selection.
package struct PanelRowStyle: ButtonStyle {
    package enum Kind: Equatable { case row, compact, listening, control(hovered: Bool) }
    private let radius: CGFloat
    private let selected: Bool
    private let kind: Kind
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast

    package init(cornerRadius: CGFloat = 16, selected: Bool = false, kind: Kind = .row) {
        self.radius = cornerRadius
        self.selected = selected
        self.kind = kind
    }

    package func makeBody(configuration: Configuration) -> some View {
        Surface(label: configuration.label, radius: radius, selected: selected, kind: kind,
                enabled: enabled, pressed: configuration.isPressed, reduceMotion: reduceMotion,
                increasedContrast: contrast == .increased)
    }

    // Keep hover state per label even when the style is installed on a stack.
    private struct Surface<Label: View>: View {
        let label: Label
        let radius: CGFloat
        let selected: Bool
        let kind: Kind
        let enabled, pressed, reduceMotion, increasedContrast: Bool
        private typealias HoverState = SwiftUI.State<Bool>
        @HoverState private var hovering = false

        var body: some View {
            let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
            let down = enabled && pressed
            let isControl = if case .control = kind { true } else { false }
            let over = enabled && (hovering || kind == .control(hovered: true))
            let feedback = down ? (increasedContrast ? 0.20 : 0.13) : over ? (increasedContrast ? 0.10 : 0.06) : 0
            let scale: CGFloat = isControl ? 1 : kind == .row ? 0.99 : 0.96
            Group {
                if kind == .listening {
                    label.environment(\.listeningFeedback, feedback)
                } else {
                    label
                        .background(Color.accentColor.opacity(selected ? (increasedContrast ? 0.19 : 0.105) : 0), in: shape)
                        .overlay {
                            shape.fill(Color.primary.opacity(feedback)).allowsHitTesting(false)
                            if selected && increasedContrast {
                                shape.strokeBorder(Color.accentColor, lineWidth: 1).allowsHitTesting(false)
                            }
                        }
                }
            }
            .opacity(enabled ? (down && !isControl ? 0.84 : 1) : selected ? 0.92 : 0.58)
            .scaleEffect(down && !reduceMotion ? scale : 1)
            .contentShape(Rectangle())
            .onHover { hovering = $0 }
            .animation(reduceMotion ? nil : .easeOut(duration: 0.1), value: over)
            .animation(reduceMotion || down ? nil : .easeOut(duration: 0.12), value: down)
        }
    }
}
