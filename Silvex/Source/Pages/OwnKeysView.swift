// SPDX-License-Identifier: GPL-3.0-or-later
import SwiftUI

struct OwnKeysPanel: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var own:[String:String]
    let letters:String
    @LocalState private var waiting:String?
    @LocalState private var refused = false
    @LocalState private var monitor:Any?
    private func press(_ event:NSEvent) -> NSEvent? {
        guard let id = waiting else { return event }
        if event.type == .keyDown && event.keyCode == 53 { waiting = nil; return nil }
        if event.type == .keyDown && event.modifierFlags.contains(.command) { return event }
        let key:String?
        switch event.type {
        case .otherMouseDown: key = event.buttonNumber < 5 ? "MOUSE\(event.buttonNumber+1)" : nil
        case .flagsChanged:
            // Only when it goes down. Command and Fn stay with the Mac.
            guard !event.modifierFlags.intersection([.shift,.control,.option]).isEmpty else { return event }
            key = OwnKeys.key(code:event.keyCode,characters:nil)
            if key == nil { return event }
        default: key = OwnKeys.key(code:event.keyCode,characters:event.characters(byApplyingModifiers:[]))
        }
        if let key { own = OwnKeys.set(id,to:key,in:own,on:letters); waiting = nil; refused = false } else { refused = true }
        return nil
    }
    private func row(_ action:OwnKeys.Action) -> some View {
        let on = waiting == action.id
        let keys = OwnKeys.keys(action.id,own,on:letters)
        return Button { waiting = on ? nil : action.id; refused = false } label: {
            HStack {
                Text(tr:action.title).font(.system(size:13)).foregroundStyle(own[action.id] == nil ? Color.soft : Color.paper).lineLimit(1)
                Spacer(minLength:8)
                if on { Text(tr:"Press a key").font(.system(size:12,weight:.semibold)).foregroundStyle(Color.accentBlue) }
                else { Keycaps(tr(OwnKeys.main(keys).map(OwnKeys.name) ?? "None")) }
            }.padding(.horizontal,10).frame(height:32).background(on ? Color.accentBlue.opacity(0.16) : .clear,in:RoundedRectangle(cornerRadius:8,style:.continuous)).contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
    private func part(_ group:OwnKeys.Group) -> some View {
        VStack(alignment:.leading,spacing:2) {
            Text(tr:group.rawValue).font(.system(size:14,weight:.semibold)).padding(.horizontal,10).padding(.bottom,4)
            ForEach(OwnKeys.actions.filter { $0.group == group }) { row($0) }
        }
    }
    var body: some View {
        VStack(alignment:.leading,spacing:16) {
            Text(tr:"Your own keys").font(.title2.bold())
            Text(tr:refused ? "The game cannot use this key. Try another one." : "Click an action, then press the key you want. If another action has that key, the two swap.")
                .font(.system(size:13)).foregroundStyle(refused ? Color.orange : Color.soft)
            HStack(alignment:.top,spacing:26) {
                VStack(alignment:.leading,spacing:18) { part(.always); part(.menus) }.frame(maxWidth:.infinity)
                VStack(alignment:.leading,spacing:18) { part(.foot); part(.driving) }.frame(maxWidth:.infinity)
            }
            HStack {
                Button(tr("Reset All Keys")) { own = [:]; waiting = nil }.glassButton().disabled(own.isEmpty)
                Spacer()
                Button(tr("Done")) { dismiss() }.glassButton(blue:true).keyboardShortcut(waiting == nil ? .defaultAction : nil)
            }
        }.padding(24).frame(width:660).preferredColorScheme(.dark)
            .onAppear { monitor = NSEvent.addLocalMonitorForEvents(matching:[.keyDown,.flagsChanged,.otherMouseDown]) { press($0) } }
            .onDisappear { if let monitor { NSEvent.removeMonitor(monitor) }; monitor = nil }
    }
}
