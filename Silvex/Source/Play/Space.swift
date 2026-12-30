// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation

/// Something in Silvex's own folder that the player can do without.
struct SpaceItem: Identifiable, Equatable {
    let id: String
    let title, detail: String
    let files: [URL]
    let bytes: Int64
    /// Backups can hold saves, so they go to the Trash. What Silvex can make again is removed at once.
    let trash: Bool
    var size: String { ByteCountFormatter.string(fromByteCount:bytes,countStyle:.file) }
}

/// Lists old shaders, backups and logs. It never lists the saves, the game, the engine in use or the shaders in use.
enum SpaceSaver {
    /// The newest automatic backups of each game are never offered.
    static let kept = 3
    private static let fm = FileManager.default
    private static let keys: Set<URLResourceKey> = [.isDirectoryKey,.isSymbolicLinkKey,.isRegularFileKey,.contentModificationDateKey,.totalFileAllocatedSizeKey]

    /// What is really in this folder: no links, and no folder that is one itself.
    private static func children(_ folder: URL) -> [URL] {
        guard folder.resolvingSymlinksInPath().path == folder.path,
              let list = try? fm.contentsOfDirectory(at:folder,includingPropertiesForKeys:Array(keys),options:.skipsHiddenFiles) else { return [] }
        return list.filter { (try? $0.resourceValues(forKeys:keys))?.isSymbolicLink == false }.sorted { $0.lastPathComponent < $1.lastPathComponent }
    }
    /// Its size on disk and the date of its newest file.
    private static func measure(_ url: URL) -> (bytes:Int64,newest:Date) {
        let own = try? url.resourceValues(forKeys:keys)
        var bytes = Int64(own?.isDirectory == true ? 0 : own?.totalFileAllocatedSize ?? 0), newest = own?.isDirectory == true ? Date.distantPast : own?.contentModificationDate ?? .distantPast
        guard own?.isDirectory == true, let all = fm.enumerator(at:url,includingPropertiesForKeys:Array(keys)) else { return (bytes,newest) }
        for case let file as URL in all {
            guard let info = try? file.resourceValues(forKeys:keys), info.isRegularFile == true else { continue }
            bytes += Int64(info.totalFileAllocatedSize ?? 0)
            newest = max(newest,info.contentModificationDate ?? .distantPast)
        }
        return (bytes,newest)
    }
    static func scan(_ folder: URL = Library.directory) -> [SpaceItem] {
        let root = folder.standardizedFileURL
        guard root.path != "/", root.resolvingSymlinksInPath().path == root.path else { return [] }
        var items = [SpaceItem]()
        // Shaders: a new engine starts a folder of its own. The newest one, and any used at about the same time, are in use.
        let shaders = children(root.appendingPathComponent("MetalCache",isDirectory:true)).filter { ShaderCache.isFolder($0.lastPathComponent) }.map { ($0,measure($0)) }
        if let latest = shaders.map(\.1.newest).max() {
            let old = shaders.filter { $0.1.newest < latest.addingTimeInterval(-3600) }
            if !old.isEmpty {
                items.append(SpaceItem(id:"shaders",title:"Old shaders",detail:"Made for an earlier engine. The ones in use stay",
                                       files:old.map(\.0),bytes:old.reduce(0) { $0 + $1.1.bytes },trash:false))
            }
        }
        let logs = children(root.appendingPathComponent("Logs",isDirectory:true)).filter { $0.pathExtension == "txt" }
        if !logs.isEmpty {
            items.append(SpaceItem(id:"logs",title:"Logs",detail:"Copy the log first if you still need help with a problem",files:logs,bytes:logs.reduce(0) { $0 + measure($1).bytes },trash:false))
        }
        let backups = root.appendingPathComponent("Backups",isDirectory:true)
        var old = [URL]()
        for game in children(backups.appendingPathComponent("Autosaves",isDirectory:true)) {
            // The date comes first in each name.
            old += children(game).filter { $0.lastPathComponent.hasPrefix("Silvex ") }.dropLast(kept)
        }
        if !old.isEmpty {
            items.append(SpaceItem(id:"autosaves",title:"Older save backups",detail:"The newest \(kept) of each game stay",files:old,bytes:old.reduce(0) { $0 + measure($1).bytes },trash:true))
        }
        for file in children(backups) where file.lastPathComponent != "Autosaves" {
            items.append(SpaceItem(id:"backup/" + file.lastPathComponent,title:file.lastPathComponent,detail:"In your Backups folder. It can hold saves",files:[file],bytes:measure(file).bytes,trash:true))
        }
        return items.filter { $0.bytes > 0 }
    }
    /// Looks again first, and touches only what is still on the list. Returns what is gone and what could not be cleared.
    static func clear(_ chosen: [SpaceItem], in folder: URL = Library.directory,
                      trash: (URL) throws -> Void = { try FileManager.default.trashItem(at:$0,resultingItemURL:nil) }) -> (gone:Int64,failed:[String]) {
        let now = Dictionary(uniqueKeysWithValues:scan(folder).map { ($0.id,$0) })
        var gone: Int64 = 0, failed = [String]()
        for item in chosen {
            guard let current = now[item.id] else { continue }
            for file in item.files where current.files.contains(file) {
                let size = measure(file).bytes
                do { if item.trash { try trash(file) } else { try fm.removeItem(at:file) }; gone += size }
                catch { if !failed.contains(item.title) { failed.append(item.title) } }
            }
        }
        return (gone,failed)
    }
}
