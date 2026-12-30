// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation

/// What happened in the last game or setup, short enough to send to someone who can help. The engine writes about a megabyte every two
/// minutes, nearly all of it the same few messages. This keeps the start, the end, each warning once with its count and one
/// line for every minute played. Names of people, folders and games are taken out as a line comes in, so nothing on disk
/// or in the clipboard has them.
final class SessionLog: @unchecked Sendable {
    static let folder = Library.directory.appendingPathComponent("Logs",isDirectory:true)
    static let limit = 60_000
    static let message = 3_900 // Telegram takes 4,096 characters in one message.
    private struct Minute { var seconds = 0.0, real = 0.0, shown = 0.0, gap = 0.0, delay = 0.0, delayed = 0.0; var note = "" }
    private let lock = NSLock()
    private let writing = DispatchQueue(label:"Silvex log",qos:.utility)
    private var facts = [String]()
    private var start = [String](), end = [String]()
    private var warnings = [String](), counts = [String:Int](), texts = [String:String]()
    private var shapes = [String:Int]()
    private var minutes = [Minute]()
    private var began = Date(), result = "", file: URL?
    private var words = [(NSRegularExpression,String)]()
    private var saved: String?
    private var changes = [String]()
    private let place: URL
    private let zone: TimeZone

    init(folder: URL = SessionLog.folder, zone: TimeZone = .autoupdatingCurrent) {
        place = folder
        self.zone = zone
        if let last = Self.files(in:folder).last { saved = try? String(contentsOf:last,encoding:.utf8) }
    }
    private static func files(in folder: URL) -> [URL] {
        ((try? FileManager.default.contentsOfDirectory(at:folder,includingPropertiesForKeys:nil,options:.skipsHiddenFiles)) ?? [])
            .filter { $0.pathExtension == "txt" }.sorted { $0.lastPathComponent < $1.lastPathComponent }
    }
    static let names: [(NSRegularExpression,String)] = [
        (#"[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}"#,"<email>"),
        // Written in pieces, so that no product or company name is in this file either.
        ("\\bg"+#"ta[ ._-]*(vi|6)?(?![a-z0-9])|gra"#+#"nd[ ._-]*the"#+#"ft[ ._-]*auto([ ._-]*(vi|6))?|rock"#+#"star([ ._-]*games)?|ta"#+#"ke[ ._-]?tw"#+#"o([ ._-]*interactive)?"#,"game"),
        ("win"+"mac","silvex")
    ].map { (try! NSRegularExpression(pattern:$0.0,options:.caseInsensitive),$0.1) }

    // MARK: Writing

    func begin(_ title: String, facts lines: [String], game: String? = nil, home: String = NSHomeDirectory(), user: String = NSUserName(), person: String = NSFullUserName()) {
        lock.withLock {
            var hidden = [(String,String,Bool)]() // text, what stands there now, only as a whole word
            if let game {
                let url = URL(fileURLWithPath:game)
                hidden.append((url.deletingLastPathComponent().path,"<game folder>",false))
                hidden.append((url.lastPathComponent,"game.exe",false))
                hidden.append((url.deletingPathExtension().lastPathComponent,"game",true))
            }
            hidden.append((home,"~",false))
            hidden.append((person,"<user>",true))
            hidden.append((user,"<user>",true))
            words = hidden.filter { $0.0.count > 2 }.compactMap { text,new,word in
                // Wine writes the same path as Z:\Users\…, sometimes with each \ twice.
                let parts = text.components(separatedBy:"/").map(NSRegularExpression.escapedPattern(for:)).joined(separator:#"(?:/|\\{1,2})"#)
                let pattern = word ? #"(?<![\p{L}\p{N}])"# + parts + #"(?![\p{L}\p{N}])"# : (text.hasPrefix("/") ? "(?:Z:)?" : "") + parts
                return (try? NSRegularExpression(pattern:pattern,options:.caseInsensitive)).map { ($0,NSRegularExpression.escapedTemplate(for:new)) }
            } + Self.names
            start = []; end = []; warnings = []; counts = [:]; texts = [:]; shapes = [:]; minutes = []; changes = []; result = ""; saved = nil
            began = Date()
            facts = [title + ", " + Self.stamp(began,zone)] + lines.map(clean)
            let name = DateFormatter()
            name.locale = Locale(identifier:"en_US_POSIX")
            name.timeZone = zone
            name.dateFormat = "yyyy-MM-dd HH.mm.ss"
            file = place.appendingPathComponent(name.string(from:began) + ".txt")
        }
        save()
    }
    /// After its files were cleared in Setup.
    func forget() {
        lock.withLock { facts = []; start = []; end = []; warnings = []; counts = [:]; texts = [:]; shapes = [:]; minutes = []; changes = []; result = ""; saved = nil; file = nil }
    }
    /// One line of the engine. Most are dropped before anything is copied or searched.
    func add(_ raw: String) {
        for dull in Self.dull where raw.contains(dull) { return }
        var text = Self.bare(raw,zone:zone)
        guard !text.isEmpty else { return }
        let warning = text.contains(" WARN ") || text.contains("ERROR") || text.contains("panic") || text.contains("unhandled exception")
        let shape = Self.shape(text)
        if text.count > 400 { text = text.prefix(400) + "…" }
        lock.withLock {
            guard !facts.isEmpty, result.isEmpty else { return }
            let seen = (shapes[shape] ?? 0) + 1
            if shapes.count < 5000 || seen > 1 { shapes[shape] = seen }
            if warning {
                counts[shape] = seen
                if seen == 1, warnings.count < 60 { warnings.append(shape); texts[shape] = clean(text) }
            }
            // What switched made frames or the upscaler, with its time: in a long session it would drop out of the middle.
            if Self.kept.contains(where:text.contains), changes.count < 60 { changes.append(Self.length(Date().timeIntervalSince(began)) + "  " + clean(text)); return }
            // The start says how the engine was set up, the end what it did last.
            if start.count < 110 { if seen <= 2 { start.append(clean(text)) }; return }
            end.append(clean(text))
            if end.count > 260 { end.removeFirst(end.count - 130) }
        }
    }
    /// Silvex's own remarks, such as an error it shows.
    func note(_ text: String) { add("Silvex: " + text) }
    func add(_ sample: Sample, note: String) {
        guard sample.duration > 0 else { return }
        lock.withLock {
            guard !facts.isEmpty, result.isEmpty else { return }
            if minutes.isEmpty || minutes[minutes.count-1].seconds >= 60 { minutes.append(Minute()) }
            let i = minutes.count - 1
            minutes[i].seconds += sample.duration
            minutes[i].real += sample.real * sample.duration
            minutes[i].shown += sample.total * sample.duration
            minutes[i].gap = max(minutes[i].gap,sample.gap)
            if let delay = sample.delay { minutes[i].delay += delay * sample.duration; minutes[i].delayed += sample.duration }
            minutes[i].note = note
            if minutes.count > 400 { minutes.remove(at:20) }
        }
    }
    func finish(_ text: String) {
        lock.withLock { if !facts.isEmpty, result.isEmpty { result = clean(text) + " after " + Self.length(Date().timeIntervalSince(began)) } }
        save()
    }
    /// Kept while it runs too, so that a Mac that restarts still leaves a log. Ten files stay.
    func save() {
        writing.async { [self] in
            guard let file = lock.withLock({ file }) else { return }
            let fm = FileManager.default
            try? fm.createDirectory(at:place,withIntermediateDirectories:true,attributes:[.posixPermissions:0o700])
            try? Data(report().utf8).write(to:file,options:.atomic)
            for old in Self.files(in:place).dropLast(10) { try? fm.removeItem(at:old) }
        }
    }
    func flush() { writing.sync {} }

    // MARK: Reading

    var isEmpty: Bool { lock.withLock { facts.isEmpty && saved == nil } }
    /// The last lines, for the panel.
    func recent(_ count: Int = 80) -> [String] {
        lock.withLock {
            if let saved { return Array(saved.split(separator:"\n").map(String.init).suffix(count)) }
            guard !facts.isEmpty else { return [] }
            var lines = Array((facts + start + end).suffix(count))
            if !result.isEmpty { lines.append(result) }
            return lines
        }
    }
    func report() -> String {
        lock.withLock {
            if let saved { return saved }
            guard !facts.isEmpty else { return "" }
            func text(_ start: [String],_ end: [String]) -> String {
                var parts = [facts.joined(separator:"\n"), "Result: " + (result.isEmpty ? "still running after " + Self.length(Date().timeIntervalSince(began)) : result)]
                if !minutes.isEmpty {
                    let shown = minutes.count > 90 ? Array(minutes.prefix(10)) + Array(minutes.suffix(80)) : minutes
                    let left = minutes.count - shown.count
                    parts.append("FPS, one line a minute" + (left > 0 ? " (\(left) after the tenth left out)" : "") + "\n" + shown.map {
                        String(format:"%5.1f rendered  %5.1f shown  longest gap %4.0f ms  ",$0.real/$0.seconds,$0.shown/$0.seconds,$0.gap) + ($0.delayed > 0 ? String(format:"to the screen in %3.0f ms  ",$0.delay/$0.delayed) : "") + $0.note
                    }.joined(separator:"\n"))
                }
                if !warnings.isEmpty { parts.append("Warnings and errors\n" + warnings.map { "\(counts[$0] ?? 1)x \(texts[$0] ?? "")" }.joined(separator:"\n")) }
                if !changes.isEmpty { parts.append("Changes\n" + changes.joined(separator:"\n")) }
                if !start.isEmpty { parts.append("Start\n" + start.joined(separator:"\n")) }
                if !end.isEmpty { parts.append("Last lines\n" + end.joined(separator:"\n")) }
                return parts.joined(separator:"\n\n")
            }
            var first = start, last = Array(end.suffix(130))
            var all = text(first,last)
            while all.utf8.count > Self.limit, !(first.isEmpty && last.isEmpty) {
                if first.count >= last.count { first.removeLast(min(10,first.count)) } else { last.removeFirst(min(10,last.count)) }
                all = text(first,last)
            }
            return all
        }
    }
    /// For one message: the start says what ran and how fast, the end what happened last. The whole log stays in its file.
    func short() -> String {
        let text = report()
        guard text.utf16.count > Self.message else { return text }
        func fit(_ lines: [Substring],_ size: Int) -> [Substring] {
            var left = size
            return Array(lines.prefix { left -= $0.utf16.count + 1; return left >= 0 })
        }
        let lines = text.split(separator:"\n",omittingEmptySubsequences:false)
        let first = fit(lines,Self.message/2), last = fit(lines.dropFirst(first.count).reversed(),Self.message/2 - 10)
        return (first + ["…"] + last.reversed()).joined(separator:"\n")
    }

    // MARK: Text

    private static let kept = ["frame generation makes no frame","MetalFX frame interpolation o","_metal: upscaler: ","Silvex: Steady play","Silvex: Upscaler: ","Silvex: Memory is low"]
    private static let dull = ["FPS_SAMPLE ","SHADER_SAMPLE ","SILVEX_PREPARING ","pace32 ","shader translated","mesh and pixel linked","created writable dep","mac_switches","Portions copyright"]
    private func clean(_ text: String) -> String {
        var result = text
        for (regex,new) in words { result = regex.stringByReplacingMatches(in:result,range:NSRange(result.startIndex...,in:result),withTemplate:new) }
        return result
    }
    /// Without colour codes, and with the time of day only, in the zone of the header. The engine writes UTC.
    static func bare(_ raw: String, zone: TimeZone = .autoupdatingCurrent) -> String {
        var out = String.UnicodeScalarView(), escape = false
        for scalar in raw.unicodeScalars {
            if escape { if (0x40...0x7E).contains(scalar.value), scalar != "[" { escape = false }; continue }
            if scalar.value == 27 { escape = true; continue }
            if scalar.value >= 32 && scalar.value != 127 { out.append(scalar) } else if scalar == "\t" { out.append(" ") }
        }
        let text = String(out).trimmingCharacters(in:.whitespaces)
        // 2026-12-23T22:15:18.948397Z
        let head = Array(text.utf8.prefix(27))
        guard head.count == 27, head[4] == 45, head[10] == 84, head[26] == 90, let time = time(head,zone) else { return text }
        return time + text.dropFirst(27)
    }
    /// HH:mm:ss in `zone` for a UTC stamp. By hand, not with a date formatter: this runs for every line that is looked at.
    private static func time(_ stamp: [UInt8], _ zone: TimeZone) -> String? {
        func number(_ from: Int,_ count: Int = 2) -> Int32? {
            stamp[from..<from+count].reduce(Int32(0)) { sum,byte in sum.flatMap { (48...57).contains(byte) ? $0*10 + Int32(byte-48) : nil } }
        }
        guard let year = number(0,4), let month = number(5), let day = number(8), let hour = number(11), let minute = number(14), let second = number(17) else { return nil }
        var parts = tm()
        parts.tm_year = year - 1900; parts.tm_mon = month - 1; parts.tm_mday = day
        parts.tm_hour = hour; parts.tm_min = minute; parts.tm_sec = second
        // The whole date, not only the hour: summer time can begin or end during a session.
        let utc = timegm(&parts), offset = zone.secondsFromGMT(for:Date(timeIntervalSince1970:TimeInterval(utc)))
        let local = ((utc + offset) % 86_400 + 86_400) % 86_400
        func two(_ n: Int) -> String { n < 10 ? "0\(n)" : "\(n)" }
        return two(local/3600) + ":" + two(local/60%60) + ":" + two(local%60)
    }
    /// The same message with other numbers is the same message.
    static func shape(_ text: String) -> String {
        String(text.unicodeScalars.lazy.filter { $0.properties.isAlphabetic }.prefix(70).map(Character.init))
    }
    private static func stamp(_ date: Date,_ zone: TimeZone) -> String {
        let format = DateFormatter()
        format.locale = Locale(identifier:"en_US_POSIX")
        format.timeZone = zone
        format.dateFormat = "yyyy-MM-dd HH:mm"
        return format.string(from:date)
    }
    private static func length(_ seconds: Double) -> String {
        let n = max(0,Int(seconds))
        return n < 60 ? "\(n) s" : "\(n/60) min \(n%60) s"
    }
}

extension Graphics {
    /// Every setting that changes the picture or the speed, in one line.
    var summary: String {
        "\(base.name), \(render) to \(output.name), \(fg ? "\(frames)x frames, \(making.name)" : "no made frames"), limit \(pacing == 0 ? "auto" + (resolvedRate().map { " (\($0))" } ?? "") : String(pacing))"
            + ", view \(viewPercent) %, traffic \(trafficPercent) %, crowds \(crowdPercent) %, water \(waterLevel), sharpness \(sharpen)"
            + [(edges,"steady edges"),(light,"smooth light"),(glass,"smooth glass"),(richPlants == true,"rich plants"),(richLight == true,"rich light"),(sharpScreen == false,"no screen scaling"),(longSession,"long session"),(traces,"ray tracing"),(fsr4 == true,"FSR 4"),(scaling != nil,"\(enlarged.rawValue) scaling"),(motionBlur == true,"motion blur"),(fg && frames == 4 && !fills,"no screen filling"),(holdsForty,"steady 40"),(isQuick,"quick response"),(fills && !isQuick,"quick response off"),(upscaler != nil,upscales.name),(extraSharp == true,"extra sharpening"),(details,"fine detail"),(hdr == true,"HDR")].filter(\.0).map { ", " + $0.1 }.joined()
    }
}

extension ProcessInfo.ThermalState {
    var word: String {
        switch self {
        case .nominal: return "cool"
        case .fair: return "warm"
        case .serious: return "hot"
        case .critical: return "very hot"
        @unknown default: return "heat unknown"
        }
    }
}

extension Store {
    private var facts: [String] {
        let info = Bundle.main.infoDictionary ?? [:], process = ProcessInfo.processInfo, os = process.operatingSystemVersion
        return ["Silvex \(info["CFBundleShortVersionString"] ?? "?") (\(info["CFBundleVersion"] ?? "?")), engine \(engineBuild ?? "not installed")",
                "\(Hardware.model), \(Hardware.chip), \(Hardware.memory) GB, macOS \(os.majorVersion).\(os.minorVersion).\(os.patchVersion), \(diskSpace)",
                "Now \(process.thermalState.word)" + (process.isLowPowerModeEnabled ? ", Low Power Mode is on" : "") + (ram.map { String(format:", %.1f GB memory in use",$0) } ?? "")]
    }
    func logPlay() {
        guard !isPreview else { return }
        log.begin("Game",facts:facts + [(library.automatic ? "Automatic: " : "Graphics: ") + library.graphics.summary,
                                        "Full screen \(library.options.fullscreen == true ? "on" : "off"), \(cache?.files ?? 0) shaders saved" + (library.oldEngine == nil ? "" : ", saves of an earlier engine folder")] + (activeMods == nil ? [] : ["Mods: " + mods.mods.filter(\.enabled).map { $0.name + ($0.version.map { " " + $0 } ?? "") }.joined(separator:", ")]),game:game?.path)
    }
    func logSetup() {
        guard !isPreview else { return }
        log.begin("Setup",facts:facts,game:game?.path)
    }
    /// What a minute of play felt like for the Mac.
    var logNote: String { heat.word + (Hardware.pressure() > 0 ? ", pressure \(Hardware.pressure())" : "") + ((gpuMean.map { Int($0.rounded()) } ?? gpu).map { ", GPU \($0) %" } ?? "") + (ram.map { String(format:", %.1f GB in use",$0) } ?? "")
        + (steady.map { ($0.memoryLow ? ", memory low" : "") + ($0.level > 0 ? ", saver \($0.level)" : "") } ?? "") }
    func showLog() {
        let next = isPreview ? Self.exampleLog : log.recent()
        if next != logLines { logLines = next }
        if tracking || installing, Date().timeIntervalSince(logSaved) > 20 { logSaved = Date(); log.save() }
    }
    private static let exampleLog = ["Game, 2026-01-01 12:00","Silvex 3.0.0, engine 1.3-33","MacBook Air, Apple M5, 16 GB, macOS 27.2.0","Smooth 1080, 864 × 480 to 1080p, 4x frames, limit auto (15)",
                                     "12:00:04  INFO engine::audio: sound ready, 48000 Hz","12:00:05  INFO engine::metal: frame summary gpu_errors=0","Session ended after 42 min 10 s"]
}
