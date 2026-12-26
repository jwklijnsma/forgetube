using System.IO;

namespace Forgetube;

/// <summary>
/// Watch history stored as plain text (one URL per line) under
/// %LOCALAPPDATA%\Forgetube\history.txt — max 30 entries, newest first.
/// </summary>
public sealed class History
{
    private const int MaxItems = 30;

    private static string FilePath => Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
        "Forgetube", "history.txt");

    public List<string> All()
    {
        try
        {
            if (!File.Exists(FilePath)) return new List<string>();
            return File.ReadAllLines(FilePath)
                .Where(l => !string.IsNullOrWhiteSpace(l))
                .Take(MaxItems)
                .ToList();
        }
        catch
        {
            return new List<string>();
        }
    }

    public void Add(string url)
    {
        var items = All();
        items.RemoveAll(u => u == url);
        items.Insert(0, url);
        if (items.Count > MaxItems) items = items.Take(MaxItems).ToList();
        Save(items);
    }

    public void Clear()
    {
        try { File.Delete(FilePath); } catch { /* ignore */ }
    }

    private static void Save(List<string> items)
    {
        try
        {
            Directory.CreateDirectory(Path.GetDirectoryName(FilePath)!);
            File.WriteAllLines(FilePath, items);
        }
        catch { /* ignore */ }
    }
}