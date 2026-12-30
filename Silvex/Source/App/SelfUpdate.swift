// SPDX-License-Identifier: GPL-3.0-or-later
import AppKit
import CryptoKit

/// A release on GitHub that is newer than this app.
struct Release: Equatable {
    var version: String
    var notes: String
    var download: URL
    var size: Int64
    var sha256: String
}

/// Looks for a new Silvex, and installs it. Nothing here runs by itself: each step starts with a click.
enum SelfUpdate {
    static let latest = URL(string:"https://api.github.com/repos/zidhuship/silvex/releases/latest")!
    static let id = "Silvex.dmg"
    static let version = Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "0"
    enum State: Equatable {
        case idle, checking, current, found(Release), loading(Release,Double), installing(Release), failed(String)
    }
    /// The newest release, or nil when this version is as new. Only GitHub's own answer decides, and only a download of this project is taken.
    static func read(_ data: Data,current: String) throws -> Release? {
        struct Asset: Decodable { let name: String; let size: Int64; let digest: String?; let browser_download_url: URL }
        struct Answer: Decodable { let tag_name: String; let body: String?; let assets: [Asset]; let draft: Bool?; let prerelease: Bool? }
        guard let answer = try? JSONDecoder().decode(Answer.self,from:data) else { throw Problem("GitHub's answer could not be read. Try again later.") }
        let version = answer.tag_name.hasPrefix("v") ? String(answer.tag_name.dropFirst()) : answer.tag_name
        guard version.range(of:#"^\d+(\.\d+){1,3}$"#,options:.regularExpression) != nil else { throw Problem("GitHub's answer could not be read. Try again later.") }
        guard answer.draft != true, answer.prerelease != true, ModLibrary.isNewer(version,than:current) else { return nil }
        guard let asset = answer.assets.first(where:{ $0.name == id }), asset.browser_download_url.scheme == "https", asset.browser_download_url.host == "github.com",
              asset.browser_download_url.path.hasPrefix("/zidhuship/silvex/releases/download/"), (1..<2_000_000_000).contains(asset.size),
              let sum = asset.digest, sum.range(of:"^sha256:[0-9a-f]{64}$",options:.regularExpression) != nil else {
            throw Problem("Silvex \(version) is out, but its download could not be checked. Open the release page to get it.")
        }
        return Release(version:version,notes:plain(answer.body ?? ""),download:asset.browser_download_url,size:asset.size,sha256:String(sum.dropFirst(7)))
    }
    /// The notes without Markdown's marks.
    static func plain(_ text: String) -> String {
        let lines = text.replacingOccurrences(of:"\r",with:"").components(separatedBy:"\n").map { line in
            line.replacingOccurrences(of:"^#+ *",with:"",options:.regularExpression)
                .replacingOccurrences(of:"^[-*] +",with:"• ",options:.regularExpression)
                .replacingOccurrences(of:#"\[([^\]]+)\]\([^)]+\)"#,with:"$1",options:.regularExpression)
                .replacingOccurrences(of:"[*`]+",with:"",options:.regularExpression)
        }
        return String(lines.joined(separator:"\n").replacingOccurrences(of:"\n{3,}",with:"\n\n",options:.regularExpression).trimmingCharacters(in:.whitespacesAndNewlines).prefix(4000))
    }
    /// No cookies, no cache, and nothing about the player or their Mac in the request.
    private static func session(_ delegate: URLSessionDelegate? = nil) -> URLSession {
        let setup = URLSessionConfiguration.ephemeral
        setup.httpAdditionalHeaders = ["User-Agent":"Silvex","Accept-Language":"en"]
        setup.httpCookieStorage = nil
        setup.timeoutIntervalForRequest = 20
        return URLSession(configuration:setup,delegate:delegate,delegateQueue:nil)
    }
    private static func clear(_ error: Error) -> Error { error is URLError ? Problem("Could not reach GitHub. Check your internet connection, then try again.") : error }
    static func check(_ url: URL = latest,current: String) async throws -> Release? {
        let session = session()
        defer { session.finishTasksAndInvalidate() }
        var request = URLRequest(url:url)
        request.setValue("application/vnd.github+json",forHTTPHeaderField:"Accept")
        do {
            let (data,answer) = try await session.data(for:request)
            if let code = (answer as? HTTPURLResponse)?.statusCode, code != 200 {
                throw Problem(code == 403 || code == 429 ? "GitHub is busy. Try again in an hour." : "GitHub answered with an error (\(code)). Try again later.")
            }
            return try read(data,current:current)
        } catch { throw clear(error) }
    }
    static func digest(_ url: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom:url)
        defer { try? handle.close() }
        var sum = SHA256()
        while let part = try handle.read(upToCount:1 << 20), !part.isEmpty { sum.update(data:part) }
        return sum.finalize().map { String(format:"%02x",$0) }.joined()
    }
    /// Downloads into `folder` and compares the sum. A file that differs is deleted.
    static func download(_ release: Release,into folder: URL,progress: @escaping @Sendable (Double) -> Void) async throws -> URL {
        final class Watch: NSObject, URLSessionDownloadDelegate, @unchecked Sendable {
            let place: URL, tell: @Sendable (Double) -> Void
            var done: CheckedContinuation<Void,Error>?, broken: Error?
            init(_ place: URL,_ tell: @escaping @Sendable (Double) -> Void) { self.place = place; self.tell = tell }
            func urlSession(_ s: URLSession,downloadTask: URLSessionDownloadTask,didWriteData: Int64,totalBytesWritten: Int64,totalBytesExpectedToWrite: Int64) {
                if totalBytesExpectedToWrite > 0 { tell(Double(totalBytesWritten)/Double(totalBytesExpectedToWrite)) }
            }
            func urlSession(_ s: URLSession,downloadTask: URLSessionDownloadTask,didFinishDownloadingTo location: URL) {
                do {
                    if let code = (downloadTask.response as? HTTPURLResponse)?.statusCode, code != 200 { throw Problem("GitHub answered with an error (\(code)). Try again later.") }
                    try FileManager.default.moveItem(at:location,to:place)
                } catch { broken = error }
            }
            func urlSession(_ s: URLSession,task: URLSessionTask,didCompleteWithError error: Error?) {
                if let error = error ?? broken { done?.resume(throwing:error) } else { done?.resume() }
                done = nil
            }
        }
        let place = folder.appendingPathComponent(id)
        let watch = Watch(place,progress), session = session(watch)
        defer { session.finishTasksAndInvalidate() }
        do { try await withCheckedThrowingContinuation { watch.done = $0; session.downloadTask(with:release.download).resume() } } catch { throw clear(error) }
        guard try digest(place) == release.sha256 else {
            try? FileManager.default.removeItem(at:place)
            throw Problem("The download does not match what GitHub lists, so it was deleted. Nothing was changed. Try again.")
        }
        return place
    }
    @discardableResult private static func run(_ tool: String,_ arguments: [String]) throws -> Data {
        let task = Process(), pipe = Pipe()
        task.executableURL = URL(fileURLWithPath:tool)
        task.arguments = arguments
        task.standardOutput = pipe
        task.standardError = FileHandle.nullDevice
        task.standardInput = FileHandle.nullDevice
        try task.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        task.waitUntilExit()
        guard task.terminationStatus == 0 else { throw Problem("The update could not be installed. Silvex is as it was. You can install it from the release page.") }
        return data
    }
    /// Checks the app on the disk image and puts it where `app` is. The old one goes only once the new one is whole.
    static func install(_ image: URL,over app: URL,version: String) throws {
        let fm = FileManager.default
        let parent = app.deletingLastPathComponent()
        guard fm.isWritableFile(atPath:parent.path) else { throw Problem("Silvex may not change the folder it is in. Install the update from the release page.") }
        let disk = image.deletingLastPathComponent().appendingPathComponent("disk",isDirectory:true)
        try fm.createDirectory(at:disk,withIntermediateDirectories:true)
        try run("/usr/bin/hdiutil",["attach",image.path,"-readonly","-nobrowse","-noautoopen","-mountpoint",disk.path])
        defer { _ = try? run("/usr/bin/hdiutil",["detach",disk.path,"-force"]) }
        let new = disk.appendingPathComponent("Silvex.app"), info = Bundle(url:new)?.infoDictionary
        guard info?["CFBundleIdentifier"] as? String == Bundle(url:app)?.bundleIdentifier, info?["CFBundleShortVersionString"] as? String == version else {
            throw Problem("The download is not Silvex \(version), so nothing was changed.")
        }
        try run("/usr/bin/codesign",["--verify","--deep","--strict",new.path])
        let ready = parent.appendingPathComponent(".Silvex-update-" + UUID().uuidString + ".app")
        defer { try? fm.removeItem(at:ready) }
        try run("/usr/bin/ditto",[new.path,ready.path])
        try run("/usr/bin/codesign",["--verify","--deep","--strict",ready.path])
        _ = try fm.replaceItemAt(app,withItemAt:ready)
    }
    /// Opens the new app once this one has ended.
    @MainActor static func restart(_ app: URL) {
        let task = Process()
        task.executableURL = URL(fileURLWithPath:"/bin/sh")
        task.arguments = ["-c","while /bin/kill -0 \"$1\" 2>/dev/null; do /bin/sleep 0.2; done; exec /usr/bin/open \"$2\"","sh",String(ProcessInfo.processInfo.processIdentifier),app.path]
        try? task.run()
        NSApp.terminate(nil)
    }
}
