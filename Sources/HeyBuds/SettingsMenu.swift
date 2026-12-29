import HeyBudsKit
import AppKit
import SwiftUI

struct SettingsChoice<Value:Hashable>:Equatable {
    let value:Value
    let title:String
    init(_ value:Value,_ title:String) { self.value=value; self.title=title }
}

/// The label and the native popup open the very same menu. The reference
/// belongs to this row and must not retain a removed view or its selection.
@MainActor final class SettingsMenuTrigger {
    weak var button: NSPopUpButton?

    func open() {
        guard let button, button.isEnabled, button.window != nil else { return }
        button.performClick(nil)
    }
}

/// A native popup whose menu contains only choices, without a section title.
struct SettingsMenu<Value:Hashable>:NSViewRepresentable {
    let title:String
    let choices:[SettingsChoice<Value>]
    @Binding var selection:Value
    var enabled=true
    var sessionID:UUID? = nil
    var trigger:SettingsMenuTrigger? = nil

    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeNSView(context:Context) -> NSPopUpButton {
        let button=NSPopUpButton(frame:.zero,pullsDown:false)
        button.target=context.coordinator; button.action=#selector(Coordinator.choose(_:))
        button.controlSize = .small
        button.font = .systemFont(ofSize:13,weight:.regular)
        button.alignment = .center
        button.altersStateOfSelectedItem=true
        button.setContentHuggingPriority(.defaultLow,for:.horizontal)
        return button
    }
    func updateNSView(_ button:NSPopUpButton,context:Context) {
        let coordinator=context.coordinator
        trigger?.button=button
        let active=enabled && context.environment.isEnabled && !choices.isEmpty
        if coordinator.choices != choices || coordinator.sessionID != sessionID || coordinator.active != active {
            coordinator.onSelect=nil
            button.menu?.cancelTracking()
            coordinator.choices=choices
            coordinator.sessionID=sessionID
            coordinator.active=active
            let menu=NSMenu()
            menu.autoenablesItems=false
            menu.font = .systemFont(ofSize:13,weight:.regular)
            for (index,choice) in choices.enumerated() {
                let item=NSMenuItem(title:choice.title,action:nil,keyEquivalent:"")
                item.tag=index
                menu.addItem(item)
            }
            button.menu=menu
        }
        coordinator.onSelect={ selection=$0 }
        let current=selection
        let selected=choices.firstIndex(where:{$0.value == current})
        coordinator.confirmedIndex=selected ?? -1
        if button.indexOfSelectedItem != coordinator.confirmedIndex { button.selectItem(at:coordinator.confirmedIndex) }
        if button.isEnabled != active { button.isEnabled=active }
        let appearance:NSAppearance.Name=context.environment.colorScheme == .dark ? .darkAqua : .aqua
        if button.appearance?.name != appearance { button.appearance=NSAppearance(named:appearance) }
        let value=selected.map { choices[$0].title }
        if coordinator.label != title {
            coordinator.label=title
            button.setAccessibilityLabel(title)
        }
        if coordinator.value != (value ?? "") {
            coordinator.value=value ?? ""
            button.setAccessibilityValue(coordinator.value)
            button.toolTip=value
        }
    }
    func sizeThatFits(_ proposal:ProposedViewSize,nsView:NSPopUpButton,context:Context) -> CGSize? {
        CGSize(width:proposal.width ?? 132,height:nsView.intrinsicContentSize.height)
    }
    static func dismantleNSView(_ button:NSPopUpButton,coordinator:Coordinator) {
        coordinator.onSelect=nil
        button.isEnabled=false
        button.menu?.cancelTracking()
        button.action=nil
        button.target=nil
    }
    @MainActor final class Coordinator:NSObject {
        var sessionID:UUID?
        var label:String?
        var value:String?
        var active=false
        var confirmedIndex = -1
        var choices:[SettingsChoice<Value>]=[]
        var onSelect:((Value) -> Void)?
        @objc func choose(_ button:NSPopUpButton) {
            let choice=button.selectedItem
            // Keep showing the last confirmed value until the binding changes, even
            // if the setter rejects the request without scheduling a redraw.
            button.selectItem(at:confirmedIndex)
            guard active, button.isEnabled, let choice, choice.isEnabled, choice.menu === button.menu,
                  choices.indices.contains(choice.tag), choice.tag != confirmedIndex else { return }
            onSelect?(choices[choice.tag].value)
        }
    }
}

extension AppModel {
    var modelChoices: [SettingsChoice<String>] {
        let models = overrideModels
        // The catalog sorts each family by name once. Equal names are adjacent.
        return models.indices.map { index in
            let model = models[index]
            let duplicate = (index > 0 && models[index-1].name == model.name)
                || (index+1 < models.count && models[index+1].name == model.name)
            return SettingsChoice(model.id,duplicate ? "\(model.name) · \(model.id)" : model.name)
        }
    }
}
