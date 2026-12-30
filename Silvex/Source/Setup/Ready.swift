// SPDX-License-Identifier: GPL-3.0-or-later
import SwiftUI

/// Everything the game needs, before it starts.
struct ReadyList: View {
    @ObservedObject var store:Store
    @LocalState private var checks = [Check]()
    private let clock = Timer.publish(every:10,on:.main,in:.common).autoconnect()
    private func read() { if store.seen { checks = store.readiness() } }
    private func line(_ check:Check) -> some View {
        HStack(spacing:11) {
            Image(systemName:check.level == .good ? "checkmark.circle.fill" : check.level == .note ? "info.circle.fill" : "exclamationmark.circle.fill")
                .font(.system(size:17)).symbolRenderingMode(.palette)
                .foregroundStyle(check.level == .note ? Color.black:.white,check.level == .good ? Color(rgb:0x30B158) : check.level == .note ? Color(rgb:0xFFC043) : Color(rgb:0xFF453A))
            VStack(alignment:.leading,spacing:1) {
                Text(tr:check.id).font(.system(size:13,weight:.semibold))
                Text(tr:check.detail).font(.system(size:12)).foregroundStyle(Color.soft).lineLimit(1).help(tr(check.detail))
            }
            Spacer(minLength:6)
            if let fix = check.fix { Button(tr(fix)) { store.fix(check) }.glassButton().fixedSize().disabled(store.locked) }
        }.frame(maxWidth:.infinity,minHeight:38,alignment:.leading).accessibilityElement(children:.contain)
    }
    var body:some View {
        LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:26),count:3),alignment:.leading,spacing:2) { ForEach(checks) { line($0) } }
            .frame(height:78,alignment:.top)
            .onAppear(perform:read).onReceive(clock) { _ in read() }
            .onChange(of:store.game?.path) { read() }.onChange(of:store.library.engine) { read() }.onChange(of:store.cache?.files) { read() }.onChange(of:store.locked) { read() }
    }
}
