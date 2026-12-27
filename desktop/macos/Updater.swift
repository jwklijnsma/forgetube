import CryptoKit
import Foundation

/// Finds, downloads and installs new releases from GitHub. The questions to the user are in main.swift.
enum Updater {

    struct Failure: LocalizedError {
        let errorDescription: String?
        init(_ message: String) { errorDescription = message }
    }

    static let repository = "https://github.com/jwklijnsma/forgetube"
    static let releasePage = URL(string: repository + "/releases/latest")!

    // MARK: Rules

    private static func parse(_ version: String) -> [Int]? {
        let parts = version.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 3, parts.allSatisfy({ part in
            (1...5).contains(part.count) && part.allSatisfy { "0123456789".contains($0) }
        }) else { return nil }
        return parts.compactMap { Int($0) }
    }

    /// False for local builds (0.0.0) and anything that isn't a plain X.Y.Z version.
    static func isNewer(_ latest: String, than current: String) -> Bool {
        guard let new = parse(latest), let old = parse(current), old != [0, 0, 0] else { return false }
        return old.lexicographicallyPrecedes(new)
    }

    /// The version in the address that `releasePage` redirects to.
    static func version(from address: String) -> String? {
        let prefix = repository + "/releases/tag/v"
        guard address.hasPrefix(prefix) else { return nil }
        let version = String(address.dropFirst(prefix.count))
        return parse(version) == nil ? nil : version
    }

    /// The SHA-256 of a file in the text of SHA256SUMS.txt.
    static func checksum(of file: String, in sums: String) -> String? {
        for line in sums.split(whereSeparator: \.isNewline) {
            let parts = line.split(whereSeparator: \.isWhitespace)
            guard parts.count == 2, parts[1] == file || parts[1] == "*" + file else { continue }
            let sum = parts[0].lowercased()
            return sum.count == 64 && sum.allSatisfy(\.isHexDigit) ? sum : nil
        }
        return nil
    }

    // MARK: Network

    static func latestVersion() async throws -> String? {
        var request = URLRequest(url: releasePage, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        request.httpMethod = "HEAD"
        let (_, response) = try await URLSession.shared.data(for: request)     // follows the redirect
        return version(from: response.url?.absoluteString ?? "")
    }

    /// Downloads the app and checks it against the checksum of the release.
    static func download(_ version: String) async throws -> URL {
        let name = "Forgetube-v\(version)-macos-universal.zip"
        let base = URL(string: "\(repository)/releases/download/v\(version)/")!
        let sums = String(decoding: try await fetch(base.appendingPathComponent("SHA256SUMS.txt")), as: UTF8.self)
        guard let expected = checksum(of: name, in: sums) else { throw Failure("No checksum for \(name).") }
        let data = try await fetch(base.appendingPathComponent(name))
        let actual = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        guard actual == expected else { throw Failure("The download is damaged.") }
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".zip")
        try data.write(to: file)
        return file
    }

    private static func fetch(_ url: URL) async throws -> Data {
        let (data, response) = try await URLSession.shared.data(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw Failure("GitHub did not return \(url.lastPathComponent).")
        }
        return data
    }

    // MARK: Install

    /// Replaces the app with the one in the zip. The old app stays in place when anything fails.
    static func install(_ zip: URL, over app: URL) throws {
        let files = FileManager.default
        // macOS runs a downloaded app that wasn't moved from a read-only copy.
        guard !app.path.contains("/AppTranslocation/"),
              files.isWritableFile(atPath: app.deletingLastPathComponent().path) else {
            throw Failure("Forgetube can't replace itself here. Move it to the Applications folder first.")
        }
        let work = try files.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: app, create: true)
        defer { try? files.removeItem(at: work) }
        try run("/usr/bin/ditto", "-x", "-k", zip.path, work.path)
        let new = work.appendingPathComponent("Forgetube.app")
        try run("/usr/bin/codesign", "--verify", "--strict", new.path)
        guard let id = Bundle(url: new)?.bundleIdentifier, id == Bundle(url: app)?.bundleIdentifier else {
            throw Failure("The download is not Forgetube.")
        }
        _ = try files.replaceItemAt(app, withItemAt: new)
    }

    static func run(_ tool: String, _ arguments: String...) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = arguments
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw Failure("\(URL(fileURLWithPath: tool).lastPathComponent) failed.")
        }
    }
}
