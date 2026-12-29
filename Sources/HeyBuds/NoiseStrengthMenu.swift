import HeyBudsKit
import AppKit
import SwiftUI
import HeyBudsProtocol

/// Keep the compact trigger while sizing the expanded menu independently.
/// NSMenu supplies its standard material, highlighting and keyboard navigation.
struct NoiseStrengthMenu:NSViewRepresentable {
    let options:[NoiseOption]
    let selection:NoiseMode?
    let enabled:Bool
    var sessionID:UUID? = nil
    let onSelect:(NoiseMode) -> Void

    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeNSView(context:Context) -> NSButton {
        let button=NSButton(title:"",target:context.coordinator,action:#selector(Coordinator.openMenu(_:)))
        button.setButtonType(.momentaryPushIn)
        button.isBordered=false
        button.controlSize = .mini
        button.font = .systemFont(ofSize:11)
        button.contentTintColor = .secondaryLabelColor
        button.alignment = .center
        button.imagePosition = .imageLeft
        button.imageHugsTitle=true
        button.image=NSImage(systemSymbolName:"chevron.up.chevron.down",accessibilityDescription:nil)?
            .withSymbolConfiguration(.init(pointSize:9,weight:.semibold))
        button.imageScaling = .scaleProportionallyDown
        button.focusRingType = .default
        button.setContentHuggingPriority(.defaultLow,for:.horizontal)
        return button
    }
    func updateNSView(_ button:NSButton,context:Context) {
        let coordinator=context.coordinator
        let active=enabled && context.environment.isEnabled && !options.isEmpty
        if !active || coordinator.sessionID != sessionID || coordinator.options != options || coordinator.selection != selection {
            coordinator.invalidateMenu()
        }
        coordinator.options=options
        coordinator.selection=selection
        coordinator.sessionID=sessionID
        coordinator.onSelect=active ? onSelect : nil
        let title=noiseLabel(selection ?? .smart)
        if button.title != title {
            button.title=title
            button.setAccessibilityValue(title)
        }
        if button.isEnabled != active { button.isEnabled=active }
        let help=L("选择降噪强度","Choose ANC strength")
        if button.toolTip != help {
            button.toolTip=help
            button.setAccessibilityLabel(L("降噪强度","ANC strength"))
        }
    }
    func sizeThatFits(_ proposal:ProposedViewSize,nsView:NSButton,context:Context) -> CGSize? {
        CGSize(width:proposal.width ?? nsView.intrinsicContentSize.width,height:16)
    }
    static func dismantleNSView(_ button:NSButton,coordinator:Coordinator) {
        coordinator.invalidateMenu()
        coordinator.onSelect=nil
        button.target=nil
        button.action=nil
    }
    @MainActor final class Coordinator:NSObject {
        weak var trigger:NSButton?
        weak var activeMenu:NSMenu?
        var sessionID:UUID?
        func invalidateMenu() {
            let previous=activeMenu
            activeMenu=nil
            trigger=nil
            previous?.cancelTracking()
        }
        var options:[NoiseOption]=[]
        var selection:NoiseMode?
        var onSelect:((NoiseMode) -> Void)?
        @objc func openMenu(_ button:NSButton) {
            guard button.isEnabled, onSelect != nil else { return }
            invalidateMenu()
            let menu=NSMenu(title:L("降噪强度","ANC strength"))
            activeMenu=menu
            trigger=button
            menu.autoenablesItems=false
            menu.font = .systemFont(ofSize:14)
            menu.minimumWidth=112
            for option in options {
                let item=NSMenuItem(title:noiseLabel(option.mode),action:#selector(choose(_:)),keyEquivalent:"")
                item.target=self
                item.representedObject=option
                item.state=option.mode == selection ? .on : .off
                menu.addItem(item)
            }
            let below=button.isFlipped ? button.bounds.maxY+4 : button.bounds.minY-4
            menu.popUp(positioning:nil,at:NSPoint(x:(button.bounds.width-menu.minimumWidth)/2,y:below),in:button)
        }
        @objc private func choose(_ item:NSMenuItem) {
            // An old menu may finish tracking after a reconnect or a capability change.
            guard let menu=activeMenu, item.menu === menu, trigger?.isEnabled == true, item.isEnabled,
                  let option=item.representedObject as? NoiseOption,
                  options.contains(option), option.mode != selection else { return }
            activeMenu=nil
            onSelect?(option.mode)
        }
    }
}
