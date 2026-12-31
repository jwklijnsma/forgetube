using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.Wpf;

namespace Forgetube;

/// <summary>
/// Main window: URL bar + Play/Search/Clear/Recent controls above a WebView2
/// that renders YouTube with ads blocked at the network level and in the DOM.
/// </summary>
public class MainWindow : Window
{
    private readonly WebView2 _webView = new();
    private readonly TextBox _urlField = new();
    private readonly ComboBox _recentBox = new();
    private readonly History _history = new();

    private static readonly Brush AppBackground =
        new SolidColorBrush(Color.FromRgb(0x1E, 0x1E, 0x22));
    private static readonly Brush BarBackground =
        new SolidColorBrush(Color.FromRgb(0x2A, 0x2A, 0x30));
    private static readonly Brush FieldBackground =
        new SolidColorBrush(Color.FromRgb(0x3A, 0x3A, 0x42));
    private static readonly Brush Accent =
        new SolidColorBrush(Color.FromRgb(0xFF, 0x3B, 0x3B));

    public MainWindow()
    {
        Title = "Forgetube";
        Width = 1100;
        Height = 750;
        MinWidth = 640;
        MinHeight = 420;
        Background = AppBackground;
        WindowStartupLocation = WindowStartupLocation.CenterScreen;

        BuildUi();
        Loaded += OnLoaded;
    }

    private void BuildUi()
    {
        var grid = new Grid();
        grid.RowDefinitions.Add(new RowDefinition { Height = new GridLength(48) });
        grid.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) });

        var bar = new Grid { Background = BarBackground };
        for (var i = 0; i < 6; i++)
            bar.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        bar.ColumnDefinitions[0] = new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) };
        Grid.SetRow(bar, 0);

        _urlField.Margin = new Thickness(10, 9, 6, 9);
        _urlField.Background = FieldBackground;
        _urlField.Foreground = Brushes.White;
        _urlField.CaretBrush = Brushes.White;
        _urlField.BorderBrush = FieldBackground;
        _urlField.BorderThickness = new Thickness(0);
        _urlField.Padding = new Thickness(8, 0, 8, 0);
        _urlField.VerticalContentAlignment = VerticalAlignment.Center;
        _urlField.FontSize = 13;
        _urlField.KeyDown += (_, e) =>
        {
            if (e.Key == System.Windows.Input.Key.Enter) Play();
        };
        Grid.SetColumn(_urlField, 0);
        bar.Children.Add(_urlField);

        var playBtn = MakeButton("Play", Accent);
        playBtn.Click += (_, _) => Play();
        Grid.SetColumn(playBtn, 1);
        bar.Children.Add(playBtn);

        var searchBtn = MakeButton("Search", BarBackground);
        searchBtn.Click += (_, _) => Search();
        Grid.SetColumn(searchBtn, 2);
        bar.Children.Add(searchBtn);

        _recentBox.Margin = new Thickness(6, 9, 6, 9);
        _recentBox.Width = 170;
        _recentBox.Background = FieldBackground;
        _recentBox.Foreground = Brushes.White;
        _recentBox.FontSize = 12;
        _recentBox.SelectionChanged += OnRecentChanged;
        Grid.SetColumn(_recentBox, 3);
        bar.Children.Add(_recentBox);

        var clearBtn = MakeButton("Clear", BarBackground);
        clearBtn.Click += (_, _) =>
        {
            _history.Clear();
            RefreshRecent();
        };
        Grid.SetColumn(clearBtn, 4);
        bar.Children.Add(clearBtn);

        grid.Children.Add(bar);
        Grid.SetRow(_webView, 1);
        grid.Children.Add(_webView);

        Content = grid;
    }

    private static Button MakeButton(string text, Brush background)
    {
        var btn = new Button
        {
            Content = text,
            Margin = new Thickness(3, 9, 3, 9),
            Padding = new Thickness(14, 0, 14, 0),
            Background = background,
            Foreground = Brushes.White,
            BorderBrush = background,
            FontSize = 13
        };
        return btn;
    }

    private async void OnLoaded(object sender, RoutedEventArgs e)
    {
        var env = await CoreWebView2Environment.CreateAsync();
        await _webView.EnsureCoreWebView2Async(env);

        _webView.DefaultBackgroundColor =
            System.Drawing.Color.FromArgb(0x1E, 0x1E, 0x22);
        _webView.CoreWebView2.Settings.AreDefaultContextMenusEnabled = true;
        _webView.CoreWebView2.Settings.IsStatusBarEnabled = false;

        // Inject the ad-hiding / auto-skip script before any page script runs.
        await _webView.CoreWebView2.AddScriptToExecuteOnDocumentCreatedAsync(
            AdScript.Javascript);
        using (var script = new StreamReader(
            Assembly.GetExecutingAssembly().GetManifestResourceStream("subscriptions.js")!))
        {
            await _webView.CoreWebView2.AddScriptToExecuteOnDocumentCreatedAsync(await script.ReadToEndAsync());
        }

        // Network-level ad blocking: answer matching requests with an empty
        // 204 response so nothing is ever fetched from the ad servers.
        _webView.CoreWebView2.AddWebResourceRequestedFilter(
            "*", CoreWebView2WebResourceContext.All);
        _webView.CoreWebView2.WebResourceRequested += (_, args) =>
        {
            if (AdBlocker.IsAd(args.Request.Uri))
            {
                args.Response = _webView.CoreWebView2.Environment
                    .CreateWebResourceResponse(null, 204, "Blocked", "");
            }
        };

        _webView.CoreWebView2.NavigationCompleted += (_, _) =>
        {
            _urlField.Text = _webView.Source?.ToString() ?? "";
        };

        RefreshRecent();
        Navigate("https://www.youtube.com");
        await CheckForUpdateAsync();
    }

    /// <summary>Runs at every start, and only speaks up when there is a new version.</summary>
    private async Task CheckForUpdateAsync()
    {
        var current = (Assembly.GetExecutingAssembly()
            .GetCustomAttribute<AssemblyInformationalVersionAttribute>()?.InformationalVersion ?? "").Split('+')[0];
        string? latest;
        try { latest = await Updater.LatestVersionAsync(); }
        catch { return; /* no connection */ }
        if (latest == null || !Updater.IsNewer(latest, current)) return;

        if (MessageBox.Show(this, $"You have version {current}. Update and restart now?",
                $"Forgetube {latest} is available", MessageBoxButton.YesNo) != MessageBoxResult.Yes) return;
        Title = "Forgetube – downloading update…";
        try
        {
            Updater.Start(await Updater.DownloadAsync(latest), Environment.ProcessPath!);
            Close();
        }
        catch (Exception e)
        {
            Title = "Forgetube";
            if (MessageBox.Show(this, $"{e.Message}\n\nOpen the download page?", "Update failed",
                    MessageBoxButton.YesNo) == MessageBoxResult.Yes)
                Process.Start(new ProcessStartInfo(Updater.ReleasePage) { UseShellExecute = true });
        }
    }

    private void Play()
    {
        var text = _urlField.Text.Trim();
        if (text.Length == 0) return;

        var id = YouTubeUrl.ExtractVideoId(text);
        if (id != null)
        {
            var url = YouTubeUrl.WatchUrl(id);
            _history.Add(url);
            RefreshRecent();
            Navigate(url);
        }
        else if (YouTubeUrl.LooksLikeUrl(text))
        {
            Navigate(text.StartsWith("http") ? text : "https://" + text);
        }
        else
        {
            Navigate(YouTubeUrl.SearchUrl(text));
        }
    }

    private void Search()
    {
        var text = _urlField.Text.Trim();
        if (text.Length == 0) return;
        Navigate(YouTubeUrl.SearchUrl(text));
    }

    private void OnRecentChanged(object sender, SelectionChangedEventArgs e)
    {
        if (_recentBox.SelectedItem is string url)
            Navigate(url);
    }

    private void Navigate(string url)
    {
        if (_webView.CoreWebView2 == null) return;
        if (Uri.TryCreate(url, UriKind.Absolute, out var uri))
            _webView.CoreWebView2.Navigate(uri.ToString());
    }

    private void RefreshRecent()
    {
        _recentBox.Items.Clear();
        foreach (var url in _history.All())
            _recentBox.Items.Add(url);
        if (_recentBox.Items.Count == 0)
            _recentBox.Items.Add("Recent");
    }
}