// SPDX-License-Identifier: GPL-3.0-or-later
import SwiftUI

struct PerformanceView: View {
    @ObservedObject var store:Store
    private var current:Graphics { store.library.graphics }
    private var latest:RunReport? { store.runs.first }
    private var live:Bool { store.tracking && (store.measuring || !store.benchmark.complete) }
    private var rendered:Double? {
        if store.measuring && store.benchmark.seconds > 0 { return store.benchmark.rendered }
        return live ? store.sample?.real : latest?.fps
    }
    private var shown:Double? {
        if store.measuring && store.benchmark.seconds > 0 { return store.benchmark.displayed }
        return live ? store.sample?.total : latest?.displayed
    }
    private var delay:Double? {
        if store.measuring && store.benchmark.seconds > 0 { return store.benchmark.delay }
        return live ? store.sample?.delay : latest?.delay
    }
    /// Heat and the graphics time of a frame, apart from the speeds they explain.
    private var thermal:String? {
        let ms = live ? store.sample?.gpuTime : latest?.perFrame
        let level = live ? Hardware.pressure() : latest?.pressure
        guard ms != nil || level != nil else { return nil }
        let heat = level.map { ["No thermal pressure","Some thermal pressure","High thermal pressure","macOS is slowing this Mac","macOS is slowing this Mac"][min(4,max(0,$0))] }
        return [ms.map { "\(number($0)) ms of graphics time for each frame" },heat].compactMap { $0 }.joined(separator:" · ")
    }
    private func number(_ value:Double?) -> String { value.map { String(format:"%.1f",$0) } ?? "–" }
    private var note:String {
        if store.measuring {
            if !store.benchmark.started { return "Waiting for the shaders to finish. Go back to the game." }
            return "Keep playing the same route. \(SetupProgress.clock(Int(store.benchmark.seconds))) of \(SetupProgress.clock(store.benchmark.length.rawValue))"
        }
        if store.missing { return "Shader data is unavailable. Check the engine in Setup." }
        if live { return store.sample == nil ? "Waiting for the first frames." : "Start the test, then go back to the game and play a route you can repeat." }
        if let last = latest {
            if last.engine != store.engineBuild { return "This run is from an older engine. Test again to compare." }
            return last.profile == current ? last.observation : "This run used other graphics. Test again to compare."
        }
        return "Play first, then start a test here and go back to the game."
    }
    private func outcome(_ run:RunReport) -> String {
        run.hot ? "Mac was hot" : run.memory ? "Low memory" : run.limit != nil ? (run.reached ? "Held its limit" : "Below its limit") : run.generated || run.profile.fg ? "Generated frames" : run.cleanTarget ? "Reached 35" : "Below 35"
    }
    var body:some View {
        PageView(title:"Benchmark",detail:"Counts the frames your Mac really renders. Results vary by scene and heat.") {
            Button(tr("Back to Graphics")) { store.performanceOpen = false }.glassButton()
            if store.tracking {
                Button(tr(store.measuring ? "Cancel Test" : "Start Test")) { if store.measuring { store.cancelMeasurement() } else { store.startMeasurement() } }
                    .glassButton().disabled(!store.measuring && (store.sample?.time == nil || store.missing))
            } else {
                Button(tr(store.timingRequired ? "Update and Play" : "Play")) { store.launch() }.glassButton(blue:true).disabled(store.game == nil || store.locked)
            }
        } content: {
            if rendered != nil || shown != nil { HStack {
                Figure(name:"rendered FPS",value:number(rendered))
                Figure(name:"FPS on screen",value:number(shown))
                Figure(name:"1% low",value:number(live ? nil:latest?.low))
                Figure(name:"ms to the screen",value:number(delay))
            }.padding(.top,18) }
            if let words = thermal { Text(tr:words).font(.system(size:12)).foregroundStyle(Color.soft).padding(.top,8) }
            if store.measuring { ProgressView(value:min(1,store.benchmark.seconds/Double(store.benchmark.length.rawValue))).padding(.top,16) }
            Note(note)
            Row(title:"Length") {
                GlassPicker($store.testLength,TestLength.allCases.map { ($0,$0.title) }).disabled(store.measuring)
            }.padding(.top,12)
            Heading("Suggestions","lightbulb.fill")
            Row(title:"Native 40",detail:"Frame generation off and lighter traffic, for the lowest input delay") {
                if store.game?.beforeOptimization != nil { Button(tr("Undo")) { store.undoPerformance() }.glassButton().disabled(store.locked) }
                Button(tr(current == store.speedProfile ? "In Use" : "Use")) { store.applyPerformance(store.speedProfile) }.glassButton()
                    .disabled(store.locked || !store.canTune || current == store.speedProfile)
            }
            if let next = store.suggestion {
                Row(title:"Try next: \(next.base.name)",detail:next.shortLabel) { Button(tr("Use")) { store.applyPerformance(next) }.glassButton().disabled(store.locked) }
            }
            Heading("Recent tests","chart.bar.fill")
            if store.runs.isEmpty { Note("Nothing yet. Compare three runs on the same route.") }
            ForEach(store.runs.prefix(6)) { run in
                Row(title:run.profile.shortLabel,detail:outcome(run) + (run.gpu.map { ", GPU \($0)%" } ?? "")) {
                    Text(tr:"\(number(run.fps)) FPS").font(.system(size:15,weight:.semibold)).monospacedDigit()
                    Text(tr:"1% low \(number(run.low))").font(.system(size:12)).monospacedDigit().foregroundStyle(Color.soft).frame(width:90,alignment:.trailing)
                }
            }
        }
    }
}
