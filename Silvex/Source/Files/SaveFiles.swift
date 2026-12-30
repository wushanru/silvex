// SPDX-License-Identifier: GPL-3.0-or-later
import Compression
import CryptoKit
import Foundation

/// What a .svx file says about itself, readable without opening the save in it.
struct SaveInfo: Codable, Equatable {
    /// How it came to be: the player's own copy, one Silvex made, or one from somebody else.
    enum Origin: String, Codable { case copy, automatic, replaced, added }
    var title: String           // the game's number, such as 7952987A
    var name: String
    var made: Date
    var saved: Date             // when the game last wrote one of the saves in it
    var saves: Int
    var bytes: Int
    var origin = Origin.copy
    var app = SelfUpdate.version
}

/// One copy in the list.
struct SaveCopyFile: Identifiable, Equatable {
    let url: URL
    let info: SaveInfo
    let size: Int
    var id: String { url.lastPathComponent }
}

/// The game's saves as one file with the ending .svx, to keep or to send to somebody else who plays with Silvex.
///
/// In it are the newest complete version of each save and nothing about the player, the Mac or the game's own files. The file
/// is sealed: Silvex opens it, other launchers do not, and one that was damaged or changed on its way is refused before
/// anything is touched. Silvex is open source and so is the way the seal is made, so this keeps honest people's files where
/// they work. It is no lock against somebody who sets out to open one.
///
/// Layout: "SILVEXS1", the length of the description (4 bytes), the description as JSON, 16 random bytes, the sealed data.
enum SaveFiles {
    static let ending = "svx"
    /// Files from before 3.0.0 end in .silvex. They are the same inside and go on working.
    static let endings = [ending,"silvex"]
    static let type = "io.github.zidhuship.silvex.save"
    private static let mark = Data("SILVEXS1".utf8)
    private static let most = 256 << 20, mostFiles = 4000
    static let automaticCopies = 5

    /// The files of one game: its number, and each save's path below `saves` with its contents.
    /// `dates` has when the game wrote each version, by its folder. Files from build 39 are without it. Two are the same when
    /// the saves in them are, whatever the dates.
    struct Contents: Codable, Equatable {
        var title: String
        var files: [String:Data]
        var dates: [String:Date]?
        static func == (a: Contents,b: Contents) -> Bool { a.title == b.title && a.files == b.files }
    }

    static let damaged = Problem("This save file is damaged or was changed. Ask for it to be sent again. Nothing was changed.")

    // MARK: The game's folder

    /// The engine keeps a version of a save as a folder: its parts numbered from 0, and a list of them written last. One without
    /// its list, or without a part, is not finished. The engine passes over it, and so does this.
    private static func isWhole(_ parts: [String:Data]) -> Bool {
        guard let list = parts["manifest"] else { return false }
        var at = 0, names = 0
        while at < list.count {
            guard at + 4 <= list.count else { return false }
            let length = (0..<4).reduce(0) { $0 | Int(list[list.startIndex+at+$1]) << (8*$1) }
            guard length <= 4096, at + 4 + length <= list.count else { return false }
            at += 4 + length; names += 1
        }
        return names >= 2 && (0..<(names-2)).allSatisfy { parts[String($0)] != nil }
    }
    private static func number(_ version: String) -> Int? { version.hasPrefix("v") ? Int(version.dropFirst()) : nil }
    static func isTitle(_ name: String) -> Bool { name.range(of:"^[0-9A-Fa-f]{8}$",options:.regularExpression) != nil }
    /// Player number, configuration, save, version, part. Nothing else may come out of a file somebody sent.
    static func isPath(_ path: String) -> Bool {
        path.range(of:#"^[0-9A-Fa-f]{16}/[0-9A-Fa-f-]{1,64}/[A-Za-z0-9_%~.()+ -]{1,200}/v[0-9]{1,18}/([0-9]{1,4}|manifest)$"#,options:.regularExpression) != nil
            && !path.split(separator:"/").contains { $0 == "." || $0 == ".." }
    }

    /// The newest whole version of every save of one game, and when the game last wrote one. Nil when it has none.
    static func read(_ title: String,in saves: URL) throws -> (contents: Contents, saved: Date)? {
        let fm = FileManager.default, root = saves.appendingPathComponent(title + "/saves",isDirectory:true)
        func folders(_ url: URL) -> [String] {
            ((try? fm.contentsOfDirectory(atPath:url.path)) ?? []).filter { name in
                guard !name.hasPrefix("."), let kind = try? fm.attributesOfItem(atPath:url.appendingPathComponent(name).path)[.type] as? FileAttributeType else { return false }
                return kind == .typeDirectory
            }.sorted()
        }
        var files = [String:Data](), dates = [String:Date](), newest = Date.distantPast, size = 0
        for player in folders(root) { for set in folders(root.appendingPathComponent(player)) {
            let place = root.appendingPathComponent(player + "/" + set)
            for save in folders(place) {
                let versions = folders(place.appendingPathComponent(save)).filter { number($0) != nil }.sorted { number($0)! > number($1)! }
                for version in versions {
                    let folder = place.appendingPathComponent(save + "/" + version)
                    var parts = [String:Data]()
                    for part in (try? fm.contentsOfDirectory(atPath:folder.path)) ?? [] {
                        let path = [player,set,save,version,part].joined(separator:"/")
                        guard isPath(path) else { continue }
                        parts[part] = try Data(contentsOf:folder.appendingPathComponent(part))
                    }
                    guard isWhole(parts) else { continue }
                    if let date = try? fm.attributesOfItem(atPath:folder.appendingPathComponent("manifest").path)[.modificationDate] as? Date {
                        newest = max(newest,date); dates[[player,set,save,version].joined(separator:"/")] = date
                    }
                    for (part,data) in parts { files[[player,set,save,version,part].joined(separator:"/")] = data; size += data.count }
                    guard size <= most, files.count <= mostFiles else { throw Problem("These saves are larger than a save file can hold.") }
                    break
                }
            }
        } }
        return files.isEmpty ? nil : (Contents(title:title,files:files,dates:dates),newest)
    }
    /// The games with saves, the one played last first.
    static func titles(in saves: URL) -> [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath:saves.path)) ?? []).filter(isTitle)
            .compactMap { title in (try? read(title,in:saves)).flatMap { $0 }.map { (title,$0.saved) } }.sorted { $0.1 > $1.1 }.map(\.0)
    }
    static func count(_ files: [String:Data]) -> Int { Set(files.keys.map { $0.split(separator:"/").prefix(3).joined(separator:"/") }).count }

    // MARK: The file

    private static func key(_ salt: Data) -> SymmetricKey {
        HKDF<SHA256>.deriveKey(inputKeyMaterial:SymmetricKey(data:Data("io.github.zidhuship.silvex: a save for Silvex".utf8)),salt:salt,info:mark,outputByteCount:32)
    }
    static func pack(_ contents: Contents,info: SaveInfo) throws -> Data {
        let plist = PropertyListEncoder()
        plist.outputFormat = .binary
        let packed = try (plist.encode(contents) as NSData).compressed(using:.lzfse) as Data
        let json = JSONEncoder()
        json.dateEncodingStrategy = .secondsSince1970
        json.outputFormatting = .sortedKeys
        let words = try json.encode(info), salt = Data((0..<16).map { _ in UInt8.random(in:0...255) })
        var head = mark
        withUnsafeBytes(of:UInt32(words.count).littleEndian) { head.append(contentsOf:$0) }
        head += words + salt
        return try head + ChaChaPoly.seal(packed,using:key(salt),authenticating:head).combined
    }
    private static func split(_ data: Data) throws -> (info: SaveInfo, head: Data, salt: Data, sealed: Data) {
        let data = Data(data)
        guard data.prefix(mark.count) == mark else {
            throw data.prefix(6) == mark.prefix(6) ? Problem("This save file is from a newer Silvex. Update Silvex first.") : Problem("This is not a Silvex save file. Silvex opens files that end in .svx.")
        }
        guard data.count > 12 else { throw damaged }
        let length = (0..<4).reduce(0) { $0 | Int(data[8+$1]) << (8*$1) }
        guard length <= 65_536, data.count > 12 + length + 16 + 28 else { throw damaged }
        let json = JSONDecoder()
        json.dateDecodingStrategy = .secondsSince1970
        guard let info = try? json.decode(SaveInfo.self,from:data[12..<12+length]) else { throw damaged }
        let end = 12 + length + 16
        return (info,data[..<end],Data(data[12+length..<end]),Data(data[end...]))
    }
    /// Only so much is ever unpacked, whatever the file says.
    private static func unpacked(_ data: Data) throws -> Data {
        var at = 0, out = Data()
        let filter = try InputFilter(.decompress,using:.lzfse) { (wanted: Int) -> Data? in
            guard at < data.count else { return nil }
            defer { at += wanted }
            return data.subdata(in:at..<min(data.count,at+wanted))
        }
        while let part = try filter.readData(ofLength:1 << 18), !part.isEmpty {
            out += part
            guard out.count <= most + (4 << 20) else { throw damaged }
        }
        return out
    }
    /// The description alone, for the list.
    static func describe(_ url: URL) throws -> SaveInfo {
        let handle = try FileHandle(forReadingFrom:url)
        defer { try? handle.close() }
        return try split(try handle.read(upToCount:70_000) ?? Data()).info
    }
    /// Opens a file and checks all of it. Nothing is written.
    static func open(_ url: URL) throws -> (info: SaveInfo, contents: Contents) {
        guard let size = try url.resourceValues(forKeys:[.fileSizeKey]).fileSize, size <= most + (8 << 20) else { throw damaged }
        let (info,head,salt,sealed) = try split(Data(contentsOf:url))
        guard let box = try? ChaChaPoly.SealedBox(combined:sealed), let packed = try? ChaChaPoly.open(box,using:key(salt),authenticating:head),
              let plain = try? unpacked(packed), let contents = try? PropertyListDecoder().decode(Contents.self,from:plain) else { throw damaged }
        guard isTitle(contents.title), contents.title == info.title, !contents.files.isEmpty, contents.files.count <= mostFiles, contents.files.keys.allSatisfy(isPath) else { throw damaged }
        for (_,parts) in Dictionary(grouping:contents.files,by:{ ($0.key as NSString).deletingLastPathComponent }) {
            guard isWhole(Dictionary(uniqueKeysWithValues:parts.map { (($0.key as NSString).lastPathComponent,$0.value) })) else { throw damaged }
        }
        return (info,contents)
    }

    // MARK: Copies

    static func safe(_ name: String) -> String {
        let plain = name.replacingOccurrences(of:#"[/\\:\x00-\x1F]+"#,with:"-",options:.regularExpression).trimmingCharacters(in:CharacterSet(charactersIn:". "))
        return plain.isEmpty ? "Save" : String(plain.prefix(80))
    }
    /// Writes a copy and reads it again before it counts.
    static func write(_ contents: Contents,info: SaveInfo,to url: URL) throws {
        let fm = FileManager.default
        try fm.createDirectory(at:url.deletingLastPathComponent(),withIntermediateDirectories:true,attributes:[.posixPermissions:0o700])
        let part = url.deletingLastPathComponent().appendingPathComponent(".writing-" + UUID().uuidString)
        defer { try? fm.removeItem(at:part) }
        try pack(contents,info:info).write(to:part)
        guard try open(part).contents == contents else { throw Problem("The copy could not be checked. Free some disk space, then try again.") }
        if fm.fileExists(atPath:url.path) { _ = try fm.replaceItemAt(url,withItemAt:part) } else { try fm.moveItem(at:part,to:url) }
    }
    /// A name that is still free in `folder`.
    static func free(_ name: String,in folder: URL) -> URL {
        var url = folder.appendingPathComponent(safe(name) + "." + ending), n = 2
        while FileManager.default.fileExists(atPath:url.path) { url = folder.appendingPathComponent("\(safe(name)) \(n).\(ending)"); n += 1 }
        return url
    }
    static func info(_ contents: Contents,saved: Date,name: String,origin: SaveInfo.Origin) -> SaveInfo {
        SaveInfo(title:contents.title,name:name,made:Date(),saved:Date(timeIntervalSince1970:saved.timeIntervalSince1970.rounded()),
                 saves:count(contents.files),bytes:contents.files.values.reduce(0) { $0 + $1.count },origin:origin)
    }
    /// The copies in `folder`, newest first. A file that cannot be read is left out, not deleted.
    static func list(_ folder: URL) -> [SaveCopyFile] {
        ((try? FileManager.default.contentsOfDirectory(at:folder,includingPropertiesForKeys:[.fileSizeKey],options:.skipsHiddenFiles)) ?? [])
            .filter { endings.contains($0.pathExtension.lowercased()) }
            .compactMap { url in (try? describe(url)).map { SaveCopyFile(url:url,info:$0,size:(try? url.resourceValues(forKeys:[.fileSizeKey]).fileSize) ?? 0) } }
            .sorted { ($0.info.made,$0.id) > ($1.info.made,$1.id) }
    }
    /// Keeps the saves as they are now. Nil when there are none, or when the newest copy has the same already.
    @discardableResult static func keep(_ title: String,in saves: URL,folder: URL,name: String,origin: SaveInfo.Origin) throws -> URL? {
        guard let now = try read(title,in:saves) else { return nil }
        let size = now.contents.files.values.reduce(0) { $0 + $1.count }
        if origin != .copy, list(folder).contains(where:{ $0.info.title == title && $0.info.bytes == size && (try? open($0.url).contents) == now.contents }) { return nil }
        let url = free(name,in:folder)
        try write(now.contents,info:info(now.contents,saved:now.saved,name:name,origin:origin),to:url)
        if origin == .automatic {
            for old in list(folder).filter({ $0.info.origin == .automatic && $0.info.title == title }).dropFirst(automaticCopies) { try? FileManager.default.removeItem(at:old.url) }
        }
        return url
    }
    /// Puts the saves of a copy where the game reads them. What was there is kept as a copy first, and it is all or nothing.
    static func use(_ url: URL,in saves: URL,folder: URL,keptName: String) throws {
        let (info,contents) = try open(url), fm = FileManager.default
        let title = saves.appendingPathComponent(contents.title,isDirectory:true), place = title.appendingPathComponent("saves",isDirectory:true)
        guard (try? fm.attributesOfItem(atPath:place.path)[.type] as? FileAttributeType) != .typeSymbolicLink else { throw Problem("Your saves folder is a link to another place, so nothing was changed.") }
        try keep(contents.title,in:saves,folder:folder,name:keptName,origin:.replaced)
        let new = title.appendingPathComponent(".saves-new-" + UUID().uuidString,isDirectory:true), old = title.appendingPathComponent(".saves-old-" + UUID().uuidString,isDirectory:true)
        defer { try? fm.removeItem(at:new) }
        // The list of each version goes last, as the engine writes it.
        for (path,data) in contents.files.sorted(by:{ ($0.key.hasSuffix("/manifest") ? 1 : 0,$0.key) < ($1.key.hasSuffix("/manifest") ? 1 : 0,$1.key) }) {
            let file = new.appendingPathComponent(path)
            try fm.createDirectory(at:file.deletingLastPathComponent(),withIntermediateDirectories:true,attributes:[.posixPermissions:0o700])
            try data.write(to:file)
            guard let handle = FileHandle(forWritingAtPath:file.path) else { throw Problem("Could not write the save. Nothing was changed.") }
            try handle.synchronize(); try handle.close()
            // When the game wrote this one, not when it was put here: the engine tells the game this date.
            try? fm.setAttributes([.modificationDate:contents.dates?[(path as NSString).deletingLastPathComponent] ?? info.saved],ofItemAtPath:file.path)
        }
        let there = fm.fileExists(atPath:place.path)
        if there { try fm.moveItem(at:place,to:old) }
        do { try fm.moveItem(at:new,to:place) } catch {
            if there { try? fm.moveItem(at:old,to:place) }
            throw Problem("Could not put the save in place. Your own saves are as they were.")
        }
        guard try read(contents.title,in:saves)?.contents == contents else {
            try? fm.removeItem(at:place)
            if there { try? fm.moveItem(at:old,to:place) }
            throw Problem("The save could not be checked after it was put in place. Your own saves are as they were.")
        }
        if there { try? fm.removeItem(at:old) }
    }
    /// A stop in the middle of `use` leaves the player's own saves under another name. They go back.
    static func repair(_ saves: URL) {
        let fm = FileManager.default
        for title in ((try? fm.contentsOfDirectory(atPath:saves.path)) ?? []).filter(isTitle) {
            let folder = saves.appendingPathComponent(title), place = folder.appendingPathComponent("saves")
            for name in (try? fm.contentsOfDirectory(atPath:folder.path)) ?? [] {
                let url = folder.appendingPathComponent(name)
                if name.hasPrefix(".saves-old-") { if fm.fileExists(atPath:place.path) { try? fm.removeItem(at:url) } else { try? fm.moveItem(at:url,to:place) } }
                else if name.hasPrefix(".saves-new-") { try? fm.removeItem(at:url) }
            }
        }
    }
}
