// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation

/// Setup → Uninstall Silvex. Everything goes to the Trash, so a click too many can still be undone in Finder.
enum Uninstall {
    /// In Silvex's own folder. They stay when the player keeps their saves, and a new Silvex finds them there.
    static let saves = ["Saves","Save files","Backups"]

    /// All that Silvex put on this Mac, the app last. `library` is the Library folder of the player's home.
    static func items(app: URL, support: URL, library: URL, id: String, keepSaves: Bool) -> [URL] {
        let fm = FileManager.default
        func there(_ url: URL) -> Bool { (try? fm.attributesOfItem(atPath:url.path)) != nil }
        var list = [URL]()
        if keepSaves, saves.contains(where:{ there(support.appendingPathComponent($0)) }) {
            let names = (try? fm.contentsOfDirectory(atPath:support.path)) ?? []
            list = names.filter { !saves.contains($0) }.sorted().map { support.appendingPathComponent($0) }
        } else { list = [support] }
        // The first is a link that setup makes to build the engine. macOS makes the others for every app.
        list += ["Caches/silvex-wine-12","Caches/\(id)","HTTPStorages/\(id)","Saved Application State/\(id).savedState"].map { library.appendingPathComponent($0) }
        if app.pathExtension == "app" { list.append(app) }
        return list.filter(there)
    }
    /// The app stays when something before it did, so that the player can try again. Returns what is still there.
    static func run(_ items: [URL], trash: (URL) throws -> Void = { try FileManager.default.trashItem(at:$0,resultingItemURL:nil) }) -> [URL] {
        var left = [URL]()
        for item in items {
            if item.pathExtension == "app", !left.isEmpty { left.append(item); continue }
            do { try trash(item) } catch { left.append(item) }
        }
        return left
    }
}
