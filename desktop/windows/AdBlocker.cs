namespace Forgetube;

/// <summary>
/// Network-level ad blocking (ported from the Android AdBlocker).
/// YouTube serves ads and ad telemetry from a handful of well-known hosts
/// and URL patterns; anything matching is cancelled before it is fetched.
/// </summary>
public static class AdBlocker
{
    private static readonly string[] BlockedHosts =
    {
        "doubleclick.net",
        "googlesyndication.com",
        "googleadservices.com",
        "adservice.google.",
        "pagead.google.com",
        "youtube-ui.com",          // ad pattern scripts
        "google-analytics.com",
        "googletagmanager.com"
    };

    private static readonly string[] BlockedKeywords =
    {
        "ad_break",
        "ad_pattern",
        "/pagead/",
        "/ads/",
        "doubleclick",
        "googlesyndication",
        "googleadservices",
        "get_ads",
        "youtubei/v1/ad",
        "partnerads",
        "ads-ec",
        "/pcs/activepage"
    };

    public static bool IsAd(string? url)
    {
        if (string.IsNullOrWhiteSpace(url)) return false;
        var lower = url.ToLowerInvariant();
        return BlockedHosts.Any(lower.Contains) || BlockedKeywords.Any(lower.Contains);
    }
}