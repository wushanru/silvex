// SPDX-License-Identifier: GPL-3.0-or-later
import SwiftUI

struct SavesPage: View {
    @ObservedObject var store:Store
    @LocalState private var over = false
    private func ago(_ date:Date) -> String { date.formatted(.relative(presentation:.named).locale(store.language.dates)) }
    private func size(_ bytes:Int) -> String { ByteCountFormatter.string(fromByteCount:Int64(bytes),countStyle:.file) }
    private func origin(_ info:SaveInfo) -> String {
        switch info.origin {
        case .copy: "Your copy"
        case .automatic: "Made by itself after a game"
        case .replaced: "Your saves before you switched"
        case .added: "Added"
        }
    }
    @ViewBuilder private var now:some View {
        Heading("In the game now","gamecontroller.fill")
        if let current = store.currentSave {
            Row(title:"Your progress",detail:"Last saved by the game \(ago(current.saved)). \(current.saves) saves, \(size(current.bytes))") {
                Button(tr("Show in Finder")) { store.showSaves() }.glassButton()
                Button(tr("Keep a Copy…")) { store.keepSave() }.glassButton().disabled(store.locked)
                Button(tr("Send to a Friend…")) { store.exportSave() }.glassButton(blue:true).disabled(store.locked)
            }
        } else {
            Row(title:"Your progress",detail:store.savesRead ? "None yet. The game makes its first save as you play." : "Looking…") { EmptyView() }
        }
    }
    private func row(_ copy:SaveCopyFile) -> some View {
        VStack(spacing:0) {
            HStack(spacing:14) {
                Image(systemName:copy.info.origin == .added ? "person.crop.circle.fill" : copy.info.origin == .automatic ? "clock.arrow.circlepath" : "doc.fill")
                    .font(.system(size:16,weight:.semibold)).foregroundStyle(Color.accentBlue).frame(width:22)
                VStack(alignment:.leading,spacing:3) {
                    // The name the player or a friend gave it is never translated.
                    (copy.info.origin == .automatic || copy.info.origin == .replaced ? Text(tr:origin(copy.info)) : Text(verbatim:copy.info.name)).font(.system(size:14,weight:.medium)).lineLimit(1).truncationMode(.middle)
                    Text(tr:(copy.info.origin == .automatic || copy.info.origin == .replaced ? "" : origin(copy.info) + " · ") + "Last played \(ago(copy.info.saved))" + " · " + "\(copy.info.saves) saves").font(.system(size:12)).foregroundStyle(Color.soft).lineLimit(1)
                }
                Spacer(minLength:12)
                HStack(spacing:8) {
                    Button(tr("Play with This")) { store.useSave(copy) }.disabled(store.locked)
                    Button(tr("Send…")) { store.exportSave(copy) }
                    Button(tr("Remove")) { store.removeSave(copy) }.disabled(store.locked)
                }.glassButton().fixedSize()
            }.padding(.vertical,10).frame(minHeight:58)
        }.containerValue(\.isLine,true)
    }
    var body:some View {
        PageView(title:"Saves",detail:"Keep your progress, send it to a friend, or play on from theirs.",sticker:.save) {
            Button(tr("Add a Save…")) { store.pickSave() }.glassButton(blue:true).disabled(store.locked || !store.modernEngine)
        } content: {
            if !store.modernEngine { Note("Save files need the engine that comes with Silvex. Install it in Setup.") } else {
                now
                Heading("Your save files","tray.full.fill")
                if store.saveCopies.isEmpty {
                    let shape = RoundedRectangle(cornerRadius:20,style:.continuous)
                    VStack(spacing:8) {
                        Image(systemName:"tray.and.arrow.down").font(.system(size:30,weight:.medium)).foregroundStyle(Color.accentBlue)
                        Text(tr:"Drop a .svx file here").font(.system(size:16,weight:.semibold))
                        Text(tr:"Silvex also keeps a copy by itself after each game, the newest \(SaveFiles.automaticCopies).").font(.system(size:13)).foregroundStyle(Color.soft).multilineTextAlignment(.center)
                    }.frame(maxWidth:.infinity,minHeight:150).padding(16).background(Color.paper.opacity(over ? 0.10:0.04),in:shape)
                        .overlay { shape.strokeBorder(over ? Color.accentBlue:Color.paper.opacity(0.18),style:StrokeStyle(lineWidth:1.5,dash:[7,6])) }.padding(.top,8)
                } else { ForEach(store.saveCopies) { row($0) } }
                if !store.saveNote.isEmpty { Text(tr:store.saveNote).font(.system(size:13,weight:.medium)).padding(.top,14) }
                Heading("Good to know","info.circle.fill")
                Note("A .svx file opens in Silvex only. It holds the saves of the game, and nothing about you, your Mac or the game's own files.")
                Note("Before you play with another save, Silvex keeps a copy of yours. Both of you need the same version of the game.")
            }
        }
        .dropDestination(for:URL.self) { urls,_ in store.addSaves(urls); return !urls.isEmpty } isTargeted: { over = $0 }
        .onAppear { store.readSaves() }
    }
}
