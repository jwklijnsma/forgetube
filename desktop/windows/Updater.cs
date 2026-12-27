using System.Diagnostics;
using System.IO;
using System.Net.Http;
using System.Security.Cryptography;
using System.Text.RegularExpressions;

namespace Forgetube;

/// <summary>
/// Finds, downloads and installs new releases from GitHub. The questions to the user are in
/// MainWindow.cs. A running exe can't overwrite itself, so the downloaded exe is started with
/// --finish-update: it waits for the old one to close, copies itself over it and starts it.
/// </summary>
public static class Updater
{
    public const string FinishArgument = "--finish-update";
    private const string Repository = "https://github.com/jwklijnsma/forgetube";
    private const string TempPrefix = "Forgetube-update-";
    public const string ReleasePage = Repository + "/releases/latest";

    private static readonly HttpClient Http = new() { Timeout = TimeSpan.FromMinutes(10) };

    private static int[]? Parse(string version)
    {
        var match = Regex.Match(version, @"\A([0-9]{1,5})\.([0-9]{1,5})\.([0-9]{1,5})\z");
        return match.Success
            ? new[] { int.Parse(match.Groups[1].Value), int.Parse(match.Groups[2].Value), int.Parse(match.Groups[3].Value) }
            : null;
    }

    /// <summary>False for local builds (0.0.0) and anything that isn't a plain X.Y.Z version.</summary>
    public static bool IsNewer(string latest, string current)
    {
        if (Parse(latest) is not { } n || Parse(current) is not { } o || o.All(part => part == 0)) return false;
        return (n[0], n[1], n[2]).CompareTo((o[0], o[1], o[2])) > 0;
    }

    /// <summary>The version in the address that <see cref="ReleasePage"/> redirects to.</summary>
    public static string? VersionFrom(string address)
    {
        const string prefix = Repository + "/releases/tag/v";
        if (!address.StartsWith(prefix, StringComparison.Ordinal)) return null;
        var version = address[prefix.Length..];
        return Parse(version) == null ? null : version;
    }

    /// <summary>The SHA-256 of a file in the text of SHA256SUMS.txt.</summary>
    public static string? Checksum(string sums, string file)
    {
        foreach (var line in sums.Split('\n'))
        {
            var match = Regex.Match(line.Trim(), @"\A([0-9a-fA-F]{64})\s+\*?(.+)\z");
            if (match.Success && match.Groups[2].Value == file) return match.Groups[1].Value.ToLowerInvariant();
        }
        return null;
    }

    public static async Task<string?> LatestVersionAsync()
    {
        using var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(15));
        using var request = new HttpRequestMessage(HttpMethod.Head, ReleasePage);
        using var response = await Http.SendAsync(request, timeout.Token);     // follows the redirect
        return VersionFrom(response.RequestMessage?.RequestUri?.ToString() ?? "");
    }

    /// <summary>Downloads the exe to a new temporary folder and checks it against the release's checksum.</summary>
    public static async Task<string> DownloadAsync(string version)
    {
        var name = $"Forgetube-v{version}-windows-x64.exe";
        var url = $"{Repository}/releases/download/v{version}/";
        var expected = Checksum(await Http.GetStringAsync(url + "SHA256SUMS.txt"), name)
            ?? throw new InvalidDataException($"No checksum for {name}.");
        var data = await Http.GetByteArrayAsync(url + name);
        if (Convert.ToHexString(SHA256.HashData(data)).ToLowerInvariant() != expected)
            throw new InvalidDataException("The download is damaged.");
        var folder = Directory.CreateTempSubdirectory(TempPrefix).FullName;
        var file = Path.Combine(folder, "Forgetube.exe");
        await File.WriteAllBytesAsync(file, data);
        return file;
    }

    /// <summary>Starts the downloaded exe, which replaces this one. Close the app right after this.</summary>
    public static void Start(string downloaded, string current)
    {
        // Fail now, while the app is still open, when its folder can't be written to.
        using (File.Create(Path.Combine(Path.GetDirectoryName(current)!, Path.GetRandomFileName()), 1, FileOptions.DeleteOnClose)) { }
        var start = new ProcessStartInfo(downloaded) { UseShellExecute = false };
        start.ArgumentList.Add(FinishArgument);
        start.ArgumentList.Add(current);
        start.ArgumentList.Add(Environment.ProcessId.ToString());
        Process.Start(start);
    }

    /// <summary>Runs in the downloaded exe: waits for the old app, replaces it and starts it.</summary>
    public static void Finish(string source, string target, int oldProcess)
    {
        try
        {
            using var old = Process.GetProcessById(oldProcess);
            old.WaitForExit(30_000);
        }
        catch (ArgumentException) { /* already closed */ }

        Replace(source, target);
        Process.Start(new ProcessStartInfo(target) { UseShellExecute = false });
    }

    /// <summary>Puts source in the place of target. Target is never left half written.</summary>
    public static void Replace(string source, string target)
    {
        var next = target + ".new";
        File.Copy(source, next, overwrite: true);
        for (var attempt = 1; ; attempt++)
        {
            try
            {
                File.Move(next, target, overwrite: true);
                return;
            }
            catch (Exception e) when (e is IOException or UnauthorizedAccessException)
            {
                // Windows or a virus scanner can hold on to the old exe for a moment.
                if (attempt < 20) { Thread.Sleep(500); continue; }
                File.Delete(next);
                throw;
            }
        }
    }

    /// <summary>Removes downloads of earlier updates.</summary>
    public static void CleanUp()
    {
        foreach (var folder in Directory.EnumerateDirectories(Path.GetTempPath(), TempPrefix + "*"))
        {
            try { Directory.Delete(folder, recursive: true); }
            catch (Exception e) when (e is IOException or UnauthorizedAccessException) { /* still in use */ }
        }
    }
}
