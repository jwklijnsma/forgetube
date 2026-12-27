using Forgetube;

static void Check(bool ok, string what)
{
    Console.WriteLine((ok ? "ok    " : "FAIL  ") + what);
    if (!ok) Environment.Exit(1);
}

const string releases = "https://github.com/jwklijnsma/forgetube/releases";
Check(Updater.IsNewer("1.0.10", "1.0.9"), "numbers are compared, not text");
Check(Updater.IsNewer("2.0.0", "1.9.9"), "major version");
Check(!Updater.IsNewer("1.0.1", "1.0.1"), "same version");
Check(!Updater.IsNewer("1.0.1", "1.1.0"), "older version");
Check(!Updater.IsNewer("9.9.9", "0.0.0"), "a local build never updates");
Check(Updater.VersionFrom(releases + "/tag/v1.2.3") == "1.2.3", "version from the redirect");
Check(Updater.VersionFrom(releases) == null, "no release");
Check(Updater.VersionFrom("https://example.com/releases/tag/v1.2.3") == null, "another site");
var sum = string.Concat(Enumerable.Repeat("ab", 32));
Check(Updater.Checksum($"x  b.exe\n{sum}  a.exe\n", "a.exe") == sum, "checksum");
Check(Updater.Checksum("x  b.exe\n", "b.exe") == null, "bad checksum");

var folder = Directory.CreateTempSubdirectory("updater-test-").FullName;
var (source, target) = (Path.Combine(folder, "new"), Path.Combine(folder, "app"));
File.WriteAllText(source, "new");
File.WriteAllText(target, "old");
Updater.Replace(source, target);
Check(File.ReadAllText(target) == "new" && Directory.GetFiles(folder).Length == 2, "the new file is in place");
Directory.Delete(folder, recursive: true);

// The real thing, read only: the newest release downloads and its checksum is right.
var latest = await Updater.LatestVersionAsync();
Check(latest != null, "GitHub gives the latest version");
var file = await Updater.DownloadAsync(latest!);
Check(File.Exists(file), $"release {latest} downloads");
Directory.Delete(Path.GetDirectoryName(file)!, recursive: true);
