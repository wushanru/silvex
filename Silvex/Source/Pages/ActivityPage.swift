// SPDX-License-Identifier: GPL-3.0-or-later
import SwiftUI

/// When you played, for how long and how it ran. Kept in the library on this Mac.
struct ActivityPage: View {
    @ObservedObject var store:Store
    private var logs:[PlayLog] { store.game.map { $0.history ?? [$0.lastPlay].compactMap { $0 } } ?? [] }
    private func chart(_ days:[(day:Date,seconds:Double)]) -> some View {
        let most = max(3600,days.map(\.seconds).max() ?? 0)
        return VStack(alignment:.leading,spacing:14) {
            HStack(alignment:.firstTextBaseline) {
                Text(tr:"Last 14 days").font(.system(size:15,weight:.semibold))
                Spacer()
                Text(tr:PlayLog.length(days.reduce(0) { $0+$1.seconds })).font(.system(size:13)).monospacedDigit().foregroundStyle(Color.soft)
            }
            HStack(alignment:.bottom,spacing:10) {
                ForEach(days,id:\.day) { item in
                    let today = Calendar.current.isDateInToday(item.day)
                    VStack(spacing:7) {
                        RoundedRectangle(cornerRadius:5,style:.continuous).fill(item.seconds > 0 ? Color.signal:Color.paper.opacity(0.10))
                            .frame(height:item.seconds > 0 ? max(8,112*item.seconds/most):4)
                        Text(verbatim:item.day.formatted(.dateTime.day().locale(store.language.dates))).font(.system(size:11,weight:today ? .bold:.regular)).monospacedDigit().foregroundStyle(today ? Color.paper:Color.soft)
                    }.frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.bottom).contentShape(Rectangle())
                        .help(item.day.formatted(.dateTime.weekday().day().month().locale(store.language.dates)) + ": " + tr(item.seconds > 0 ? PlayLog.length(item.seconds):"Not played"))
                        .accessibilityElement(children:.ignore).accessibilityLabel(item.day.formatted(.dateTime.day().month().locale(store.language.dates))).accessibilityValue(tr(item.seconds > 0 ? PlayLog.length(item.seconds):"Not played"))
                }
            }.frame(height:136)
        }.padding(20).card(18).padding(.top,16)
    }
    private func row(_ log:PlayLog) -> some View {
        HStack(spacing:14) {
            VStack(alignment:.leading,spacing:3) {
                Text(verbatim:log.date.formatted(.dateTime.weekday(.wide).day().month().hour().minute().locale(store.language.dates))).font(.system(size:14,weight:.medium))
                Text(tr:PlayLog.length(log.seconds) + (log.set.map { " · " + $0 } ?? "")).font(.system(size:12)).foregroundStyle(Color.soft)
            }
            Spacer(minLength:12)
            Text(tr:String(format:"%.0f rendered",log.rendered)).font(.system(size:12)).monospacedDigit().foregroundStyle(Color.soft)
            Text(tr:String(format:"%.0f FPS",log.shown)).font(.system(size:15,weight:.semibold)).monospacedDigit().frame(minWidth:74,alignment:.trailing)
        }.padding(.vertical,10).frame(minHeight:56).containerValue(\.isLine,true)
    }
    var body:some View {
        let logs = logs, played = max(store.game?.playTime ?? 0,logs.reduce(0) { $0+$1.seconds })
        let time = logs.reduce(0) { $0+$1.seconds }
        PageView(title:"Activity",detail:"When you played and how it ran. It stays on this Mac.",sticker:.frames) {
            if !logs.isEmpty { Button(tr("Clear…")) { store.clearHistory() }.glassButton().disabled(store.locked) }
        } content: {
            if logs.isEmpty {
                VStack(spacing:10) {
                    Image(systemName:"chart.bar.fill").font(.system(size:32,weight:.medium)).foregroundStyle(Color.accentBlue)
                    Text(tr:"Nothing here yet").font(.system(size:17,weight:.semibold))
                    Text(tr:"Play once, and your time and frame rate show up here.").font(.system(size:13)).foregroundStyle(Color.soft)
                }.frame(maxWidth:.infinity,minHeight:230).card(18).padding(.top,16)
            } else {
                HStack(alignment:.top) {
                    Figure(name:"played in all",value:PlayLog.length(played))
                    Figure(name:"sessions",value:"\(logs.count)")
                    Figure(name:"average FPS on screen",value:String(format:"%.0f",logs.reduce(0) { $0+$1.shown*$1.seconds }/max(1,time)))
                    Figure(name:"average rendered FPS",value:String(format:"%.0f",logs.reduce(0) { $0+$1.rendered*$1.seconds }/max(1,time)))
                }.padding(.top,18)
                chart(PlayLog.days(logs))
                Heading("Sessions","clock.fill")
                ForEach(Array(logs.prefix(30).enumerated()),id:\.offset) { row($0.element) }
                Note("The frame rates are the average of a whole session. For an exact number, use the benchmark in Graphics.")
            }
        }
    }
}
