// SPDX-License-Identifier: GPL-3.0-or-later
import SwiftUI

/// ⌘K: every page, setting and action by name.
struct SearchPanel: View {
    @ObservedObject var store:Store
    @LocalState private var query = ""
    @LocalState private var chosen = 0
    @FocusState private var typing:Bool
    init(store:Store) {
        self.store = store
        if store.isPreview { _query = LocalState(initialValue:ProcessInfo.processInfo.environment["SILVEX_SEARCH"] ?? "") }
    }
    private func use(_ item:Findable) {
        guard item.enabled else { return }
        // A switch stays here, so that its new state can be seen.
        if let on = item.on { on.wrappedValue.toggle(); return }
        store.searching = false
        // After the panel is gone, so that a dialog has the window to itself.
        DispatchQueue.main.async { item.run() }
    }
    private func row(_ item:Findable,_ on:Bool) -> some View {
        HStack(spacing:13) {
            Image(systemName:item.symbol).font(.system(size:14,weight:.semibold)).foregroundStyle(on ? Color.paper:Color.soft).frame(width:24)
            Text(tr:item.title).font(.system(size:14,weight:.medium)).lineLimit(1)
            Text(tr:item.place).font(.system(size:12)).foregroundStyle(Color.soft).lineLimit(1)
            Spacer(minLength:10)
            if let state = item.on { Toggle(tr(item.title),isOn:state).toggleStyle(.switch).labelsHidden().controlSize(.small) }
            else if !item.keys.isEmpty { Text(verbatim:item.keys).font(.system(size:12,weight:.medium)).foregroundStyle(Color.soft) }
        }.padding(.horizontal,12).frame(height:42).background(on ? Color.paper.opacity(0.12):.clear,in:RoundedRectangle(cornerRadius:10,style:.continuous))
            .contentShape(Rectangle()).opacity(item.enabled ? 1:0.42).accessibilityElement(children:.combine).accessibilityAddTraits(on ? [.isButton,.isSelected]:.isButton)
    }
    var body:some View {
        let found = store.find(query), shape = RoundedRectangle(cornerRadius:20,style:.continuous)
        ZStack(alignment:.top) {
            Color.black.opacity(0.62).contentShape(Rectangle()).onTapGesture { store.searching = false }.accessibilityHidden(true)
            VStack(spacing:0) {
                HStack(spacing:12) {
                    Image(systemName:"magnifyingglass").font(.system(size:18,weight:.semibold)).foregroundStyle(Color.soft)
                    TextField(tr("Search settings and actions"),text:$query).textFieldStyle(.plain).font(.system(size:20)).focused($typing)
                        .onSubmit { if found.indices.contains(chosen) { use(found[chosen]) } }
                        .onKeyPress(.downArrow) { chosen = min(max(0,found.count-1),chosen+1); return .handled }
                        .onKeyPress(.upArrow) { chosen = max(0,chosen-1); return .handled }
                        .onKeyPress(.escape) { store.searching = false; return .handled }
                }.padding(.horizontal,20).frame(height:62)
                Hairline()
                VStack(spacing:2) {
                    ForEach(Array(found.enumerated()),id:\.element.id) { i,item in
                        row(item,i == chosen).onTapGesture { use(item) }.onHover { if $0 { chosen = i } }
                    }
                    if found.isEmpty { Text(tr:"Nothing found. Try another word.").font(.system(size:13)).foregroundStyle(Color.soft).frame(maxWidth:.infinity,minHeight:90) }
                }.padding(8)
                Hairline()
                HStack(spacing:18) {
                    ForEach([("↑↓","Choose"),("↩","Open"),("esc","Close")],id:\.0) { key,name in
                        HStack(spacing:6) { Text(verbatim:key).fontWeight(.semibold); Text(tr:name).foregroundStyle(Color.soft) }
                    }
                    Spacer()
                }.font(.system(size:12)).padding(.horizontal,20).frame(height:38)
            }.frame(width:620).background(Color(rgb:0x1A1A1D),in:shape).overlay(shape.strokeBorder(.white.opacity(0.16))).shadow(color:.black.opacity(0.6),radius:40,y:18)
                .padding(.top,104)
        }.onAppear { typing = true }.onChange(of:query) { chosen = 0 }
    }
}
