// SPDX-License-Identifier: GPL-3.0-or-later
import CryptoKit
import Foundation

/// Graphics and Steady play as a short code to send to a friend: SILVEX1-P7-O1080-S50-3FA2.
/// A letter and a number for each setting the player changed, and a check against typing mistakes at the end.
/// What is not in it follows the Mac it is used on. Nothing about the player, the game or the Mac is in it.
struct SharedSetup: Equatable {
    var graphics: Graphics
    var steadiness: Steadiness?

    private static let numbers: [(Character,WritableKeyPath<Graphics,Int?>,ClosedRange<Int>)] = [
        ("S",\.scale,33...100),("H",\.sharpness,0...100),("X",\.multiplier,2...4),("W",\.water,0...2),
        ("V",\.viewDistance,20...150),("T",\.traffic,0...150),("C",\.crowds,0...150)
    ]
    private static let switches: [(Character,WritableKeyPath<Graphics,Bool?>)] = [
        ("G",\.generation),("E",\.extraDetail),("L",\.lightWorld),("F",\.sharpScreen),("A",\.steadyEdges),("I",\.smoothLight),
        ("J",\.smoothGlass),("B",\.screenBlur),("K",\.darkCorners),("Z",\.heatHaze),("Q",\.richPlants),("U",\.richLight),("Y",\.fillScreen)
    ]
    private static let later: [WritableKeyPath<Graphics,Bool?>] = [\.rayTracing,\.motionBlur,\.aimShade,\.fsr4]
    private static func check(_ text: String) -> String {
        SHA256.hash(data:Data(text.utf8)).prefix(2).map { String(format:"%02X",$0) }.joined()
    }

    var code: String {
        var parts = ["SILVEX1","P\(graphics.preset)","O\(graphics.output.rawValue)"]
        for (letter,path,_) in Self.numbers { if let value = graphics[keyPath:path] { parts.append("\(letter)\(value)") } }
        for (letter,path) in Self.switches { if let value = graphics[keyPath:path] { parts.append("\(letter)\(value ? 1 : 0)") } }
        if let rate = graphics.presentHz, Graphics.rates.contains(rate) { parts.append("R\(rate)") }
        if let method = graphics.method { parts.append("M\(FrameMethod.allCases.firstIndex(of:method)!)") }
        // Four switches and the scaling in one number, each 0 for not chosen: the letters run out.
        let more = Self.later.reversed().reduce(graphics.scaling.map { Scaling.allCases.firstIndex(of:$0)! + 1 } ?? 0) { $0*3 + (graphics[keyPath:$1].map { $0 ? 2 : 1 } ?? 0) }
            + 324 * (graphics.steadyForty.map { $0 ? 2 : 1 } ?? 0) + 972 * (graphics.quickResponse.map { $0 ? 2 : 1 } ?? 0)
            + 52488 * (graphics.fineDetail.map { $0 ? 2 : 1 } ?? 0) + 157464 * (graphics.hdr.map { $0 ? 2 : 1 } ?? 0)
            + 2916 * (graphics.extraSharp.map { $0 ? 2 : 1 } ?? 0) + 8748 * (graphics.upscaler.map { Upscaler.allCases.firstIndex(of:$0)! + 1 } ?? 0)
            + 472392 * (graphics.upscalerMode.map { UpscalerMode.allCases.firstIndex(of:$0)! + 1 } ?? 0)
        if more > 0 { parts.append("D\(more)") }
        if let steadiness { parts.append("N\(Steadiness.allCases.firstIndex(of:steadiness)!)") }
        let text = parts.joined(separator:"-")
        return text + "-" + Self.check(text)
    }

    /// Finds the code anywhere in a copied message. Every value is checked, so a code cannot set what the app itself could not.
    static func read(_ message: String) throws -> SharedSetup {
        let text = message.uppercased()
        let wrong = Problem("This code is not complete. Copy the whole message and try again.")
        guard let start = text.range(of:#"SILVEX[0-9]+-"#,options:.regularExpression) else {
            throw Problem("No Silvex code was copied. Copy the message with the code first, then click Paste Code.")
        }
        guard let found = text.range(of:#"SILVEX[0-9]+(-[A-Z][0-9]{1,7})+-[0-9A-F]{4}(?![0-9A-Z-])"#,options:.regularExpression,range:start.lowerBound..<text.endIndex),
              found.lowerBound == start.lowerBound else { throw wrong }
        let whole = String(text[found]), body = String(whole.dropLast(5))
        guard check(body) == whole.suffix(4) else { throw wrong }
        let newer = Problem("This code is from a newer Silvex. Update Silvex first.")
        var fields = [Character:Int]()
        let parts = body.split(separator:"-")
        guard parts[0] == "SILVEX1" else { throw newer }
        for part in parts.dropFirst() {
            guard let value = Int(part.dropFirst()), fields.updateValue(value,forKey:part.first!) == nil else { throw wrong }
        }
        func take(_ letter: Character) -> Int? { fields.removeValue(forKey:letter) }
        guard let preset = take("P"), Preset.all.contains(where:{ $0.id == preset }), let output = take("O").flatMap({ Output(rawValue:$0) }) else { throw newer }
        var graphics = Graphics(preset:preset,output:output)
        for (letter,path,range) in numbers { if let value = take(letter) { guard range.contains(value) else { throw newer }; graphics[keyPath:path] = value } }
        for (letter,path) in switches { if let value = take(letter) { guard value < 2 else { throw newer }; graphics[keyPath:path] = value == 1 } }
        if let rate = take("R") { guard Graphics.rates.contains(rate) else { throw newer }; graphics.presentHz = rate }
        if let method = take("M") { guard FrameMethod.allCases.indices.contains(method) else { throw newer }; graphics.method = FrameMethod.allCases[method] }
        if var more = take("D") {
            guard (1..<1889568).contains(more) else { throw newer }
            graphics.upscalerMode = more >= 472392 ? UpscalerMode.allCases[more/472392 - 1] : nil; more %= 472392
            graphics.hdr = [nil,false,true][more / 157464]; more %= 157464
            graphics.fineDetail = [nil,false,true][more / 52488]; more %= 52488
            graphics.upscaler = more >= 8748 ? Upscaler.allCases[more/8748 - 1] : nil; more %= 8748
            graphics.extraSharp = [nil,false,true][more / 2916]; more %= 2916
            graphics.quickResponse = [nil,false,true][more / 972]; more %= 972
            graphics.steadyForty = [nil,false,true][more / 324]; more %= 324
            for path in later { graphics[keyPath:path] = [nil,false,true][more % 3]; more /= 3 }
            graphics.scaling = more > 0 ? Scaling.allCases[more-1] : nil
        }
        var steadiness: Steadiness?
        if let mode = take("N") { guard Steadiness.allCases.indices.contains(mode) else { throw newer }; steadiness = Steadiness.allCases[mode] }
        guard fields.isEmpty else { throw newer }
        return SharedSetup(graphics:graphics,steadiness:steadiness)
    }
    /// One line for the question before it is used.
    var summary: String {
        "\(graphics.base.name) · \(graphics.render) to \(graphics.output.name)" + (graphics.fg ? ", \(graphics.frames)x frames" : ", no made frames")
    }
}

/// The same settings as short as they go: six letters and digits for most, two or three more for each further change, and
/// no server. A code starts from a preset, or from one of six well-known sets, and lists only what differs from it.
extension SharedSetup {
    // Without I, L, O and U, which are easily misread. The first three are understood when somebody types them.
    private static let alphabet = Array("0123456789ABCDEFGHJKMNPQRSTVWXYZ")
    private static let shortest = 30, checkBits = 8
    private static let shortSwitches: [WritableKeyPath<Graphics,Bool?>] = [
        \.generation,\.extraDetail,\.lightWorld,\.sharpScreen,\.steadyEdges,\.smoothLight,\.smoothGlass,\.screenBlur,\.darkCorners,
        \.heatHaze,\.richPlants,\.richLight,\.fillScreen,\.rayTracing,\.motionBlur,\.aimShade,\.fsr4
    ]
    /// Number, setting, bits, lowest and highest value. The numbers are part of the format and never change.
    private static let shortNumbers: [(Int,WritableKeyPath<Graphics,Int?>,Int,ClosedRange<Int>)] = [
        (2,\.scale,6,40...100),(3,\.sharpness,7,0...100),(4,\.multiplier,2,2...4),(5,\.water,2,0...2),
        (6,\.viewDistance,8,20...150),(7,\.traffic,8,0...150),(8,\.crowds,8,0...150)
    ]

    private struct Bits {
        var all = [Bool](), at = 0
        mutating func put(_ value: Int, _ count: Int) { for i in (0..<count).reversed() { all.append(value >> i & 1 == 1) } }
        mutating func take(_ count: Int) -> Int? {
            guard at + count <= all.count else { return nil }
            defer { at += count }
            return all[at..<at+count].reduce(0) { $0*2 + ($1 ? 1 : 0) }
        }
    }
    private static func sum(_ bits: ArraySlice<Bool>) -> Int { Int(Array(SHA256.hash(data:Data(bits.map { $0 ? 49 : 48 })))[0]) }
    /// Some usual values depend on whether the Mac is an M5 without a fan. They are worked out here as on the Mac asked for.
    private static func on<T>(_ easy: Bool, _ work: () -> T) -> T {
        let here = Graphics.easy
        Graphics.easy = easy
        defer { Graphics.easy = here }
        return work()
    }
    private static let kinds = 0...6
    private static func start(_ preset: Int, _ kind: Int) -> Graphics? {
        var g = Graphics(preset:preset)
        switch kind {
        case 1: g.playLong(true)
        case 2: g.traceSharp()
        case 3, 4: guard preset == 7 else { return nil }; g = .air(fine:kind == 4)
        case 5: guard preset == 7 else { return nil }; g = .forty
        case 6: guard preset == 7 else { return nil }; g = .best
        default: break
        }
        return g
    }

    var short: String { Self.short(self,easy:Graphics.easy) }
    private static func short(_ setup: SharedSetup, easy: Bool) -> String {
        on(easy) {
            let g = setup.graphics
            func bits(_ kind: Int) -> Bits? {
                guard let from = start(g.preset,kind) else { return nil }
                var out = Bits()
                out.put(0,2); out.put(easy ? 1 : 0,1); out.put(g.preset - 1,4); out.put(kind,3)
                if g.output != from.output {
                    guard let outIdx = Output.allCases.firstIndex(of:g.output), outIdx < 3 else { return nil }
                    out.put(1,5); out.put(outIdx,2)
                }
                for (id,path,count,range) in shortNumbers where g[keyPath:path] != from[keyPath:path] {
                    guard let value = g[keyPath:path], range.contains(value) else { return nil }
                    out.put(id,5); out.put(value - range.lowerBound,count)
                }
                if g.presentHz != from.presentHz {
                    guard let rate = g.presentHz.flatMap({ Graphics.rates.firstIndex(of:$0) }) else { return nil }
                    out.put(9,5); out.put(rate,3)
                }
                if g.method != from.method {
                    guard let method = g.method else { return nil }
                    out.put(10,5); out.put(FrameMethod.allCases.firstIndex(of:method)!,2)
                }
                if g.scaling != from.scaling {
                    guard let scaling = g.scaling else { return nil }
                    out.put(29,5); out.put(Scaling.allCases.firstIndex(of:scaling)!,2)
                }
                if g.steadyForty != from.steadyForty {
                    guard let on = g.steadyForty else { return nil }
                    out.put(30,5); out.put(on ? 1 : 0,1)
                }
                if g.quickResponse != from.quickResponse {
                    guard let on = g.quickResponse else { return nil }
                    out.put(31,5); out.put(on ? 1 : 0,1)
                }
                // The numbers are used up. The output has a value to spare: after it come three bits more.
                func spare(_ value: Int) { out.put(1,5); out.put(3,2); out.put(value,3) }
                // If upscalerMode is set, fall back to the full SILVEX1 code (short code bits are full).
                if g.upscalerMode != from.upscalerMode { return nil }
                if g.upscaler != from.upscaler {
                    guard let up = g.upscaler else { return nil }
                    spare(Upscaler.allCases.firstIndex(of:up)!)
                }
                if g.extraSharp != from.extraSharp {
                    guard let on = g.extraSharp else { return nil }
                    spare(on ? 6 : 5)
                }
                // And its last value has two bits more.
                if g.fineDetail != from.fineDetail {
                    guard let on = g.fineDetail else { return nil }
                    spare(7); out.put(on ? 1 : 0,2)
                }
                if g.hdr != from.hdr {
                    guard let on = g.hdr else { return nil }
                    spare(7); out.put(on ? 3 : 2,2)
                }
                if let mode = setup.steadiness { out.put(11,5); out.put(Steadiness.allCases.firstIndex(of:mode)!,2) }
                for (i,path) in shortSwitches.enumerated() where g[keyPath:path] != from[keyPath:path] {
                    guard let value = g[keyPath:path] else { return nil }
                    out.put(12+i,5); out.put(value ? 1 : 0,1)
                }
                return out
            }
            // A value no slider can make has no place in a short code.
            guard (1...16).contains(g.preset), var best = kinds.compactMap(bits).min(by:{ $0.all.count < $1.all.count }) else { return setup.code }
            let length = max(shortest,(best.all.count + checkBits + 4)/5*5)
            best.put(0,length - checkBits - best.all.count)
            best.put(sum(best.all[...]),checkBits)
            var text = ""
            while let letter = best.take(5) { text.append(alphabet[letter]) }
            return text
        }
    }

    /// Nil when the text is no short code. Wrong letters are caught by a check, and by writing the code again from what was read.
    static func fromShort(_ typed: String) throws -> SharedSetup? {
        let text = typed.uppercased().filter { $0 != "-" && !$0.isWhitespace }
            .map { $0 == "O" ? "0" : $0 == "I" || $0 == "L" ? "1" : $0 }
        guard (6...48).contains(text.count) else { return nil }
        var bits = Bits()
        for letter in text { guard let value = alphabet.firstIndex(of:letter) else { return nil }; bits.put(value,5) }
        let body = bits.all.dropLast(checkBits)
        guard bits.all.suffix(checkBits).reduce(0,{ $0*2 + ($1 ? 1 : 0) }) == sum(body) else { return nil }
        bits.all = Array(body)
        guard bits.take(2) == 0 else { throw Problem("This code is from a newer Silvex. Update Silvex first.") }
        guard let easy = bits.take(1).map({ $0 == 1 }), let preset = bits.take(4).map({ $0 + 1 }), Preset.all.contains(where:{ $0.id == preset }),
              let kind = bits.take(3), let from = on(easy,{ start(preset,kind) }) else { return nil }
        var found = SharedSetup(graphics:from)
        while let id = bits.take(5), id != 0 {
            if id == 1 {
                guard let i = bits.take(2) else { return nil }
                if i < 3 { found.graphics.output = Output.allCases[i]; continue }
                guard let extra = bits.take(3) else { return nil }
                if extra == 7 {
                    guard let i = bits.take(2) else { return nil }
                    if i < 2 { found.graphics.fineDetail = i == 1 } else { found.graphics.hdr = i == 3 }
                }
                else if extra < 5 { found.graphics.upscaler = Upscaler.allCases[extra] } else { found.graphics.extraSharp = extra == 6 }
            }
            else if let (_,path,count,range) = shortNumbers.first(where:{ $0.0 == id }) {
                guard let value = bits.take(count), range.contains(value + range.lowerBound) else { return nil }
                found.graphics[keyPath:path] = value + range.lowerBound
            }
            else if id == 9 { guard let i = bits.take(3), i < Graphics.rates.count else { return nil }; found.graphics.presentHz = Graphics.rates[i] }
            else if id == 10 { guard let i = bits.take(2) else { return nil }; found.graphics.method = FrameMethod.allCases[i] }
            else if id == 11 { guard let i = bits.take(2), i < Steadiness.allCases.count else { return nil }; found.steadiness = Steadiness.allCases[i] }
            else if id == 29 { guard let i = bits.take(2), i < Scaling.allCases.count else { return nil }; found.graphics.scaling = Scaling.allCases[i] }
            else if id == 30 { guard let on = bits.take(1) else { return nil }; found.graphics.steadyForty = on == 1 }
            else if id == 31 { guard let on = bits.take(1) else { return nil }; found.graphics.quickResponse = on == 1 }
            else if shortSwitches.indices.contains(id - 12) { guard let on = bits.take(1) else { return nil }; found.graphics[keyPath:shortSwitches[id-12]] = on == 1 }
            else { return nil }
        }
        guard short(found,easy:easy) == String(text) else { return nil }
        if easy != Graphics.easy { found.graphics = same(found.graphics,from:easy) }
        return found
    }
    /// On the other kind of Mac the usual values differ, so those the friend saw are written down.
    private static func same(_ g: Graphics, from easy: Bool) -> Graphics {
        let theirs = on(easy) { (g.frames,g.edges,g.light,g.glass,g.percent,g.sharpen,g.fg) }
        var out = g
        if theirs.6 && out.frames != theirs.0 { out.multiplier = theirs.0 }
        if out.edges != theirs.1 { out.steadyEdges = theirs.1 }
        if out.light != theirs.2 { out.smoothLight = theirs.2 }
        if out.glass != theirs.3 { out.smoothGlass = theirs.3 }
        if out.percent != theirs.4 { out.scale = theirs.4 }
        if out.sharpen != theirs.5 { out.sharpness = theirs.5 }
        return out
    }
    /// A code typed or pasted by a player: alone, or somewhere in a message. Codes of Silvex 2.0 still work.
    static func find(_ message: String) throws -> SharedSetup {
        if message.range(of:"SILVEX[0-9]+-",options:[.regularExpression,.caseInsensitive]) != nil { return try read(message) }
        if let whole = try fromShort(message) { return whole }
        for word in message.split(whereSeparator:{ !$0.isLetter && !$0.isNumber }) where word.count >= 6 {
            if let setup = try fromShort(String(word)) { return setup }
        }
        throw Problem("This is not a Silvex code. Check each letter and number, then try again.")
    }
}
