// SPDX-License-Identifier: GPL-3.0-or-later
import AppKit
import SwiftUI
import Testing
@testable import HeyBuds
@testable import HeyBudsProtocol

@Test @MainActor func disabledStrengthMenuStaysInactiveWhenPanelMoves() async throws {
    _ = NSApplication.shared
    func controls(enabled: Bool) -> NoiseControls {
        NoiseControls(options:[NoiseMode.off,.smart,.deep].map { NoiseOption(mode:$0,writeBytes:[]) },
                      selection:.smart,pending:nil,enabled:enabled) { _ in
            Issue.record("Changing window position should never select a strength")
        }
    }
    let screen = NSScreen.main?.visibleFrame ?? .zero
    let panel = NSPanel(contentRect:.init(x:screen.minX+16,y:screen.minY+16,width:330,height:84),
                        styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
    panel.ignoresMouseEvents = true
    panel.alphaValue = 0.03
    let host = NSHostingView(rootView:controls(enabled:false))
    panel.contentView = host
    panel.order(.below,relativeTo:0)
    defer { panel.orderOut(nil); panel.contentView = nil }
    func strength(in view: NSView) -> NSButton? {
        if let button = view as? NSButton, button.target is NoiseStrengthMenu.Coordinator { return button }
        for child in view.subviews {
            if let found = strength(in:child) { return found }
        }
        return nil
    }
    host.layoutSubtreeIfNeeded()
    let button = try #require(strength(in:host))
    let target = try #require(button.target as? NoiseStrengthMenu.Coordinator)
    #expect(!button.isEnabled)
    panel.setFrameOrigin(.init(x:-10000,y:-10000))
    try await Task.sleep(for:.milliseconds(60))
    #expect(!button.isEnabled)
    #expect(target.onSelect == nil)
    host.rootView = controls(enabled:true)
    host.layoutSubtreeIfNeeded()
    #expect(button.isEnabled && target.onSelect != nil)
}

@Test @MainActor func nativePopupUsesConfirmedValuesAndRetiresStaleActions() throws {
    _ = NSApplication.shared
    let trigger = SettingsMenuTrigger()
    let choices = [SettingsChoice(0,"First"),SettingsChoice(1,"Second")]
    var requests: [Int] = []
    var confirmed = 0
    let session = UUID()
    func menu(_ session: UUID, enabled: Bool = true) -> SettingsMenu<Int> {
        SettingsMenu(title:"Level",choices:choices,
                     selection:Binding(get:{ confirmed },set:{ requests.append($0) }),
                     enabled:enabled,sessionID:session,trigger:trigger)
    }
    let window = NSPanel(contentRect:NSRect(x:-10000,y:-10000,width:150,height:30),
                         styleMask:.borderless,backing:.buffered,defer:false)
    let host = NSHostingView(rootView:menu(session))
    window.contentView = host
    window.orderBack(nil)
    defer { window.orderOut(nil); window.contentView = nil }
    host.layoutSubtreeIfNeeded()
    let button = try #require(trigger.button)
    let firstMenu = try #require(button.menu)
    #expect(button.isEnabled && button.title == "First" && button.accessibilityLabel() == "Level")
    let target = try #require(button.target as? SettingsMenu<Int>.Coordinator)
    // A rejected change or a pending hardware write keeps the last confirmed value.
    button.selectItem(at:1)
    target.choose(button)
    #expect(requests == [1] && button.title == "First")
    target.choose(button)
    #expect(requests == [1])
    confirmed = 1
    host.rootView = menu(session)
    host.layoutSubtreeIfNeeded()
    #expect(button.menu === firstMenu && button.title == "Second" && button.toolTip == "Second")
    let next = UUID()
    host.rootView = menu(next)
    host.layoutSubtreeIfNeeded()
    #expect(button.menu !== firstMenu && target.sessionID == next)
    host.rootView = menu(next,enabled:false)
    host.layoutSubtreeIfNeeded()
    #expect(!button.isEnabled)
    trigger.open()
    button.selectItem(at:0)
    target.choose(button)
    #expect(button.title == "Second" && requests == [1])
    SettingsMenu<Int>.dismantleNSView(button,coordinator:target)
    #expect(button.target == nil && button.action == nil && target.onSelect == nil)
    trigger.open()
    #expect(requests == [1])
}

@Test @MainActor func switchRowLabelAndGapActOnceAndRespectCancellation() async throws {
    _ = NSApplication.shared
    var changes = [Bool]()
    let value = Binding(get:{ changes.last ?? false },set:{ changes.append($0) })
    func row(enabled: Bool) -> some View {
        SettingsSwitchRow(title:"Test switch",enabled:enabled,isOn:value)
            .frame(width:280,height:30).padding(10)
    }
    let panel = NSPanel(contentRect:NSRect(x:-10000,y:-10000,width:300,height:50),
                        styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
    let host = NSHostingView(rootView:row(enabled:true))
    panel.contentView = host
    panel.orderBack(nil)
    defer { panel.orderOut(nil); panel.contentView = nil }
    host.layoutSubtreeIfNeeded()
    func send(_ type: NSEvent.EventType, _ x: CGFloat) throws {
        let event = try #require(NSEvent.mouseEvent(with:type,location:.init(x:x,y:25),modifierFlags:[],
            timestamp:ProcessInfo.processInfo.systemUptime,windowNumber:panel.windowNumber,context:nil,
            eventNumber:1,clickCount:1,pressure:type == .leftMouseUp ? 0 : 1))
        panel.sendEvent(event)
    }
    for x: CGFloat in [32,180] {
        try send(.leftMouseDown,x)
        try send(.leftMouseUp,x)
        try await Task.sleep(for:.milliseconds(20))
    }
    #expect(changes == [true,false])
    try send(.leftMouseDown,32)
    try send(.leftMouseDragged,340)
    try send(.leftMouseUp,340)
    host.rootView = row(enabled:false)
    host.layoutSubtreeIfNeeded()
    try send(.leftMouseDown,180)
    try send(.leftMouseUp,180)
    try await Task.sleep(for:.milliseconds(20))
    #expect(changes == [true,false])
}
