// Tests desktop/macos/Updater.swift. Usage: updater-test <Forgetube.app>
import Foundation

func check(_ ok: Bool, _ what: String) {
    print(ok ? "ok    \(what)" : "FAIL  \(what)")
    if !ok { exit(1) }
}

let base = "https://github.com/jwklijnsma/forgetube/releases"
check(Updater.isNewer("1.0.10", than: "1.0.9"), "numbers are compared, not text")
check(Updater.isNewer("2.0.0", than: "1.9.9"), "major version")
check(!Updater.isNewer("1.0.1", than: "1.0.1"), "same version")
check(!Updater.isNewer("1.0.1", than: "1.1.0"), "older version")
check(!Updater.isNewer("9.9.9", than: "0.0.0"), "a local build never updates")
check(Updater.version(from: base + "/tag/v1.2.3") == "1.2.3", "version from the redirect")
check(Updater.version(from: base) == nil, "no release")
check(Updater.version(from: "https://example.com/releases/tag/v1.2.3") == nil, "another site")
let sum = String(repeating: "ab", count: 32)
check(Updater.checksum(of: "a.zip", in: "x  b.zip\n\(sum)  a.zip\n") == sum, "checksum")
check(Updater.checksum(of: "b.zip", in: "x  b.zip\n") == nil, "bad checksum")

// Install a "new" app over an "old" one.
let files = FileManager.default
let work = files.temporaryDirectory.appendingPathComponent(UUID().uuidString)
let old = work.appendingPathComponent("installed/Forgetube.app")
let new = work.appendingPathComponent("new/Forgetube.app")
let zip = work.appendingPathComponent("new.zip")
for app in [old, new] {
    try files.createDirectory(at: app.deletingLastPathComponent(), withIntermediateDirectories: true)
    try files.copyItem(at: URL(fileURLWithPath: CommandLine.arguments[1]), to: app)
}
func version(_ app: URL) -> String? {
    NSDictionary(contentsOf: app.appendingPathComponent("Contents/Info.plist"))?["CFBundleShortVersionString"] as? String
}
try Updater.run("/usr/bin/plutil", "-replace", "CFBundleShortVersionString", "-string", "9.9.9",
                new.appendingPathComponent("Contents/Info.plist").path)
try Updater.run("/usr/bin/ditto", "-c", "-k", "--keepParent", new.path, zip.path)
do { try Updater.install(zip, over: old); check(false, "a changed app is refused") } catch {
    check(version(old) != "9.9.9", "an app with a broken signature is refused and the old one stays")
}
try Updater.run("/usr/bin/codesign", "--force", "--sign", "-", new.path)
try files.removeItem(at: zip)
try Updater.run("/usr/bin/ditto", "-c", "-k", "--keepParent", new.path, zip.path)
try Updater.install(zip, over: old)
check(version(old) == "9.9.9", "the new app is in place")
try Updater.run("/usr/bin/codesign", "--verify", "--strict", old.path)
try files.removeItem(at: work)

// The real thing, read only: the newest release downloads and its checksum is right.
if let latest = try await Updater.latestVersion() {
    let file = try await Updater.download(latest)
    check(files.fileExists(atPath: file.path), "release \(latest) downloads")
    try files.removeItem(at: file)
} else {
    check(false, "GitHub gives the latest version")
}
