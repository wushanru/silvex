// SPDX-License-Identifier: GPL-3.0-or-later
import AppKit

/// The player's own keys, in the file the engine reads (controls.ini). The game's F10 menu changes the same file, so a
/// key set there shows here too. Keys nobody changed follow the keyboard layout, which the launcher writes at each start.
enum OwnKeys {
    enum Group: String, CaseIterable { case always = "On foot and driving", foot = "On foot", driving = "Driving", menus = "Phone and menus", mouse, hidden, flying }
    struct Action: Identifiable { let id:String, title:String, group:Group, usual:String }
    /// The engine's names say which pad button is pressed: its "sprint" is A, which jumps.
    static let actions:[Action] = [
        ("move_up","Forward, gas",Group.always,"W"),("move_down","Back, brake",.always,"S"),("move_left","Left",.always,"A"),("move_right","Right",.always,"D"),
        ("enter_vehicle","Get in or out",.always,"F"),("weapon_wheel","Weapon wheel",.always,"TAB"),("look_behind","Look behind",.always,"C, MOUSE3"),("view","Map",.always,"M"),
        ("crouch","Sprint",.foot,"SHIFT"),("sprint","Jump",.foot,"SPACE"),("reload","Crouch, reload",.foot,"CTRL"),("jump","Melee, climb",.foot,"B"),
        ("cover","Cover",.foot,"Q, MOUSE5"),("interact","Interact",.foot,"E"),("walk","Walk",.foot,"G"),("aim_key","Aim",.foot,"MOUSE2"),("shoot_key","Fire",.foot,"MOUSE1"),
        ("handbrake","Handbrake",.driving,"SPACE"),("horn","Horn",.driving,"N"),("radio_wheel","Radio",.driving,"Z, Q"),("headlights","Headlights",.driving,"H"),
        ("confirm","Accept",.menus,"ENTER"),("cancel","Back",.menus,"BACKSPACE"),("dpad_up","Phone, up",.menus,"UP"),("dpad_down","Down",.menus,"DOWN"),("dpad_left","Left",.menus,"LEFT"),("dpad_right","Right",.menus,"RIGHT"),
        ("right_stick_up","",.hidden,"I"),("right_stick_down","",.hidden,"K"),("right_stick_left","",.hidden,"J"),("right_stick_right","",.hidden,"L"),
        ("melee","",.hidden,"none"),("focus","",.hidden,"X, CAPSLOCK"),("spin","",.hidden,"V"),("menu","",.hidden,"ESC"),("pause","",.hidden,"P"),("map","",.hidden,"none"),
        ("right_stick_mouse","",.hidden,"ALT"),("drive_gas","",.hidden,"none"),("drive_brake","",.hidden,"none"),("drive_left","",.hidden,"none"),("drive_right","",.hidden,"none"),
        ("soft_trigger","",.hidden,"O"),("left_stick_drag","",.hidden,"MOUSE4"),("right_stick_drag","",.hidden,"R"),
        ("flight_throttle_up","",.flying,"W, NUMADD"),("flight_throttle_down","",.flying,"S, NUMSUBTRACT"),("flight_yaw_left","",.flying,"A, NUM7"),("flight_yaw_right","",.flying,"D, NUM9"),
        ("flight_pitch_down","",.flying,"NUM8, I"),("flight_pitch_up","",.flying,"NUM5, K"),("flight_roll_left","",.flying,"NUM4, J"),("flight_roll_right","",.flying,"NUM6, L"),
        ("flight_fire","",.flying,"SPACE, NUM0"),("flight_gear","",.flying,"G")
    ].map { Action(id:$0.0,title:$0.1,group:$0.2,usual:$0.3) }
    static let shown:[Group] = [.always,.foot,.driving,.menus]
    static let table = Dictionary(uniqueKeysWithValues:actions.map { ($0.id,$0) })

    static func usual(_ id:String,on letters:String) -> String { KeyLayout.shown(table[id]?.usual ?? "",on:letters) }
    static func keys(_ id:String,_ own:[String:String],on letters:String) -> String { own[id] ?? usual(id,on:letters) }
    private static func list(_ keys:String) -> [String] { keys.split(separator:",").map { $0.trimmingCharacters(in:.whitespaces).uppercased() }.filter { !$0.isEmpty && $0 != "NONE" } }
    /// The key itself, before a mouse button that does the same.
    static func main(_ keys:String) -> String? { let all = list(keys); return all.first { !$0.hasPrefix("MOUSE") } ?? all.first }
    static func name(_ key:String) -> String {
        ["SHIFT":"Shift","CTRL":"Ctrl","ALT":"Option","SPACE":"Space","TAB":"Tab","ENTER":"Return","BACKSPACE":"Backspace","ESC":"Esc","CAPSLOCK":"Caps Lock","UP":"↑","DOWN":"↓","LEFT":"←","RIGHT":"→",
         "DELETE":"Delete","INSERT":"Insert","HOME":"Home","END":"End","PAGEUP":"Page Up","PAGEDOWN":"Page Down","MOUSE1":"Left click","MOUSE2":"Right click","MOUSE3":"Middle click","MOUSE4":"Mouse 4","MOUSE5":"Mouse 5",
         "NUMADD":"Num +","NUMSUBTRACT":"Num -","NUMMULTIPLY":"Num *","NUMDIVIDE":"Num /","NUMDECIMAL":"Num ."][key] ?? (key.hasPrefix("NUM") ? "Num " + key.dropFirst(3) : key)
    }

    // MARK: The file

    private static func line(_ text:String) -> (String,String)? {
        let bare = text.prefix { $0 != ";" }
        guard let at = bare.firstIndex(of:"=") else { return nil }
        let id = bare[..<at].trimmingCharacters(in:.whitespaces).lowercased()
        return table[id] == nil ? nil : (id,list(String(bare[bare.index(after:at)...])).joined(separator:", "))
    }
    private static func walk(_ text:String) -> (rest:[String],own:[String:String]) {
        var rest = [String](), own = [String:String](), letters:String?
        for row in text.replacingOccurrences(of:"\r\n",with:"\n").components(separatedBy:"\n") {
            if row == "; Silvex layout end" { letters = nil; continue }
            if row.hasPrefix("; Silvex layout ") { letters = String(row.dropFirst(16)); continue }
            if let (id,keys) = line(row) { let said = keys.isEmpty ? "none" : keys; if letters.map({ said != usual(id,on:$0) }) ?? (said != "none" || usual(id,on:KeyLayout.us) != "none") { own[id] = said } }
            else if letters == nil { rest.append(row) }
        }
        while rest.last?.isEmpty == true { rest.removeLast() }
        return (rest,own)
    }
    /// What the player set, here or in the game. The part Silvex wrote for the layout is not the player's.
    static func read(_ text:String) -> [String:String] { walk(text).own }
    static func write(_ own:[String:String],into text:String) -> String {
        let lines = walk(text).rest + actions.compactMap { action in own[action.id].map { "\(action.id) = \($0)" } }
        return lines.isEmpty ? "" : lines.joined(separator:"\n") + "\n"
    }
    static var file:URL { Library.saves.appendingPathComponent("controls.ini") }
    static func load(_ file:URL = file) -> [String:String] { read((try? String(contentsOf:file,encoding:.utf8)) ?? "") }
    static func save(_ own:[String:String],to file:URL = file) throws {
        let there = FileManager.default.fileExists(atPath:file.path)
        // A file that is there and cannot be read is left alone.
        let text = there ? try String(contentsOf:file,encoding:.utf8) : ""
        guard there || !own.isEmpty else { return }
        try FileManager.default.createDirectory(at:file.deletingLastPathComponent(),withIntermediateDirectories:true,attributes:[.posixPermissions:0o700])
        try Data(write(own,into:text).utf8).write(to:file,options:.atomic)
        try FileManager.default.setAttributes([.posixPermissions:0o600],ofItemAtPath:file.path)
    }

    // MARK: Changing a key

    private static func meet(_ a:Group,_ b:Group) -> Bool {
        if a == .flying || b == .flying { return false }
        return a == b || ![a,b].allSatisfy { $0 == .foot || $0 == .driving }
    }
    /// Gives an action a key. Whatever had that key at the same time takes the old one. Mouse buttons stay.
    static func set(_ id:String,to key:String,in own:[String:String],on letters:String) -> [String:String] {
        guard let action = table[id] else { return own }
        var next = own
        let before = list(keys(id,own,on:letters)), old = before.first { !$0.hasPrefix("MOUSE") }
        guard key != old else { return own }
        func put(_ id:String,_ keys:[String]) {
            var seen = Set<String>()
            let text = keys.filter { seen.insert($0).inserted }.joined(separator:", ")
            next[id] = text == usual(id,on:letters) ? nil : text.isEmpty ? "none" : text
        }
        for other in actions where other.id != id && meet(action.group,other.group) {
            let had = list(keys(other.id,own,on:letters))
            if had.contains(key) { put(other.id,had.compactMap { $0 == key ? old : $0 }) }
        }
        put(id,[key] + before.filter { $0 != old && $0 != key })
        return next
    }
    /// The engine's name of a pressed key. Nil for one it cannot use: 1 to 9 pick weapons, Esc is the menu.
    static func key(code:UInt16,characters:String?) -> String? {
        let special:[UInt16:String] = [49:"SPACE",48:"TAB",36:"ENTER",76:"ENTER",51:"BACKSPACE",117:"DELETE",114:"INSERT",115:"HOME",119:"END",116:"PAGEUP",121:"PAGEDOWN",123:"LEFT",124:"RIGHT",125:"DOWN",126:"UP",
            56:"SHIFT",60:"SHIFT",59:"CTRL",62:"CTRL",58:"ALT",61:"ALT",69:"NUMADD",78:"NUMSUBTRACT",67:"NUMMULTIPLY",75:"NUMDIVIDE",65:"NUMDECIMAL",
            82:"NUM0",83:"NUM1",84:"NUM2",85:"NUM3",86:"NUM4",87:"NUM5",88:"NUM6",89:"NUM7",91:"NUM8",92:"NUM9"]
        if let name = special[code] { return name }
        guard let letter = characters?.uppercased().first else { return nil }
        if KeyLayout.us.contains(letter) { return String(letter) }
        // Russian or Arabic letters: the game sees the US ones.
        if !letter.isASCII, letter.isLetter, let at = KeyLayout.places.firstIndex(of:code) { return String(Array(KeyLayout.us)[at]) }
        return nil
    }
}
