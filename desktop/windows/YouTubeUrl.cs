using System.Text.RegularExpressions;

namespace Forgetube;

/// <summary>
/// Helpers to recognise YouTube links and turn user input into URLs
/// (ported from the Android app).
/// </summary>
public static class YouTubeUrl
{
    private static readonly Regex IdRegex = new("^[A-Za-z0-9_-]{11}$",
        RegexOptions.Compiled);

    /// <summary>
    /// Extracts an 11-character video id from pretty much any YouTube URL form:
    /// watch?v=, youtu.be/, /shorts/, /embed/, /live/, /v/, or a bare id.
    /// </summary>
    public static string? ExtractVideoId(string input)
    {
        var trimmed = input.Trim();
        if (trimmed.Length == 0) return null;
        if (IdRegex.IsMatch(trimmed)) return trimmed;

        Uri uri;
        try
        {
            uri = new Uri(trimmed.Contains("://") ? trimmed : "https://" + trimmed);
        }
        catch
        {
            return null;
        }

        var host = uri.Host.ToLowerInvariant();
        var path = uri.AbsolutePath;

        if (host == "youtu.be")
        {
            var id = path.Trim('/');
            return IdRegex.IsMatch(id) ? id : null;
        }

        if (host.EndsWith("youtube.com") || host.EndsWith("youtube-nocookie.com"))
        {
            var v = GetQueryParameter(uri.Query, "v");
            if (v != null && IdRegex.IsMatch(v)) return v;

            var segments = path.Split('/', StringSplitOptions.RemoveEmptyEntries);
            string[] prefixes = { "shorts", "embed", "live", "v" };
            for (var i = 0; i < segments.Length - 1; i++)
            {
                if (prefixes.Contains(segments[i]) && IdRegex.IsMatch(segments[i + 1]))
                    return segments[i + 1];
            }
            return null;
        }

        return null;
    }

    public static string WatchUrl(string videoId) =>
        $"https://www.youtube.com/watch?v={videoId}&autoplay=1";

    public static string SearchUrl(string query) =>
        "https://www.youtube.com/results?search_query=" + Uri.EscapeDataString(query);

    /// <summary>True when the text looks like a web address rather than a search query.</summary>
    public static bool LooksLikeUrl(string input)
    {
        var trimmed = input.Trim();
        return trimmed.StartsWith("http://") || trimmed.StartsWith("https://") ||
               (trimmed.Contains('.') && !trimmed.Contains(' '));
    }

    private static string? GetQueryParameter(string query, string name)
    {
        foreach (var part in query.TrimStart('?').Split('&'))
        {
            var idx = part.IndexOf('=');
            if (idx <= 0) continue;
            var key = Uri.UnescapeDataString(part[..idx]);
            if (key == name) return Uri.UnescapeDataString(part[(idx + 1)..]);
        }
        return null;
    }
}