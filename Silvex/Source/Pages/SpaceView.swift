// SPDX-License-Identifier: GPL-3.0-or-later
import SwiftUI

/// Setup → Free up space. Nothing is ticked until the player ticks it.
struct SpacePanel: View {
    @ObservedObject var store: Store
    private var chosen:[SpaceItem] { (store.space ?? []).filter { store.spaceChosen.contains($0.id) } }
    private func row(_ item:SpaceItem) -> some View {
        Toggle(isOn:Binding(get:{store.spaceChosen.contains(item.id)},set:{ if $0 { store.spaceChosen.insert(item.id) } else { store.spaceChosen.remove(item.id) } })) {
            HStack(spacing:11) {
                VStack(alignment:.leading,spacing:2) {
                    // A backup's own name is never translated.
                    (item.id.hasPrefix("backup/") ? Text(verbatim:item.title) : Text(tr:item.title)).font(.system(size:14,weight:.medium)).lineLimit(1).truncationMode(.middle)
                    Text(tr:item.detail).font(.system(size:11)).foregroundStyle(Color.soft)
                }
                Spacer(minLength:12)
                Text(tr:item.size).font(.system(size:13)).monospacedDigit().foregroundStyle(Color.soft)
            }.padding(.leading,6).contentShape(Rectangle())
        }.toggleStyle(.checkbox).frame(height:52)
    }
    var body: some View {
        let total = chosen.reduce(Int64(0)) { $0 + $1.bytes }
        VStack(alignment:.leading,spacing:0) {
            HStack(spacing:14) {
                Image(systemName:"internaldrive").font(.system(size:26,weight:.medium)).foregroundStyle(Color.accentBlue)
                Text(tr:"Free up space").font(.system(size:22,weight:.bold))
                Spacer()
                Text(tr:store.diskSpace).font(.system(size:12)).foregroundStyle(Color.soft)
            }
            Text(tr:"Only what you tick is cleared. Your saves, your game and the engine are never on this list.")
                .font(.system(size:13)).foregroundStyle(Color.soft).fixedSize(horizontal:false,vertical:true).padding(.top,10).padding(.bottom,12)
            Hairline()
            if let items = store.space {
                if items.isEmpty { Text(tr:"Nothing to clear").font(.system(size:13)).foregroundStyle(Color.soft).frame(maxWidth:.infinity,minHeight:90) }
                else {
                    ScrollView { VStack(spacing:0) { ForEach(items) { item in row(item); Hairline().opacity(0.7) } } }
                        .frame(height:min(318,CGFloat(items.count)*53)).disabled(store.clearing)
                }
            } else { ProgressView().controlSize(.small).frame(maxWidth:.infinity,minHeight:90) }
            Text(tr:store.spaceNote.isEmpty ? "Backups go to the Trash, and their space is free once you empty it. Shaders and logs are removed at once." : store.spaceNote)
                .font(.system(size:12)).foregroundStyle(store.spaceNote.isEmpty ? Color.soft : Color.paper).fixedSize(horizontal:false,vertical:true).padding(.top,12)
            HStack(spacing:10) {
                // At the other end: the button that clears grows with its size, and must never slide under the pointer.
                Button(tr("Done")) { store.spaceOpen = false }.glassButton().keyboardShortcut(.cancelAction)
                Spacer(minLength:0)
                Button(tr(store.clearing ? "Clearing…" : chosen.isEmpty ? "Clear" : "Clear \(ByteCountFormatter.string(fromByteCount:total,countStyle:.file))")) { store.clearSpace() }
                    .glassButton(blue:true).disabled(chosen.isEmpty || store.locked)
            }.disabled(store.clearing).padding(.top,20)
        }.padding(26).frame(width:520).background(Color.ground).foregroundStyle(Color.paper).environment(\.colorScheme,.dark).tint(Color.signal)
    }
}
