// SPDX-License-Identifier: GPL-3.0-or-later
import SwiftUI
import HeyBudsKit

/// Keep the switch, popup and help button as independent native targets.
/// The backing button fills the label and gaps without adding a second
/// keyboard stop or accessibility action.
private struct ControlRow<Control: View>: View {
    let title: String
    let helpText: String?
    var symbol: String?
    let enabled: Bool
    let height: CGFloat
    let activate: () -> Void
    @ViewBuilder let control: () -> Control
    @ViewState private var overControl = false
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        HStack(spacing: 10) {
            if let symbol {
                Image(systemName: symbol).frame(width: 18).foregroundStyle(.secondary)
                    .allowsHitTesting(false).accessibilityHidden(true)
            }
            SettingsLabel(title: title, helpText: helpText, controlHasLabel: true)
                .foregroundStyle(enabled && isEnabled ? Color.primary : Color.secondary)
            Spacer(minLength: 0)
            // AppKit takes over pointer tracking above the switch or popup.
            // Share that hover with the label while leaving Help independent.
            control().disabled(!enabled).onHover { overControl = $0 }
        }
        .frame(maxWidth: .infinity, minHeight: height, alignment: .leading)
        .background {
            Button(action: activate) { Color.clear }
                .buttonStyle(PanelRowStyle(cornerRadius: 8, kind: .control(hovered: overControl)))
                .focusable(false).accessibilityHidden(true)
                .disabled(!enabled)
                .padding(.horizontal, -6)
        }
    }
}

struct SettingsSwitchRow: View {
    let title: String
    var helpText: String?
    var symbol: String?
    var enabled = true
    var height: CGFloat = 30
    @Binding var isOn: Bool

    var body: some View {
        ControlRow(title: title, helpText: helpText, symbol: symbol, enabled: enabled,
                   height: height, activate: { isOn.toggle() }) {
            Toggle(title, isOn: $isOn).labelsHidden().toggleStyle(.switch).controlSize(.small).fixedSize()
        }
    }
}

struct SettingsPickerRow<Value: Hashable>: View {
    let title: String
    var helpText: String?
    var symbol: String?
    var enabled = true
    var height: CGFloat = 30
    var width: CGFloat = 132
    var sessionID: UUID?
    @Binding var selection: Value
    let choices: [SettingsChoice<Value>]
    @ViewState private var trigger = SettingsMenuTrigger()

    var body: some View {
        ControlRow(title: title, helpText: helpText, symbol: symbol, enabled: enabled && !choices.isEmpty,
                   height: height, activate: trigger.open) {
            SettingsMenu(title: title, choices: choices, selection: $selection, sessionID: sessionID,
                         trigger: trigger).frame(width: width)
        }
    }
}
