import Cocoa
import WebKit

// MARK: - Network-level ad blocking (ported from the Android AdBlocker)

enum AdBlocker {

    static let blockedHosts = [
        "doubleclick.net",
        "googlesyndication.com",
        "googleadservices.com",
        "adservice.google.",
        "pagead.google.com",
        "youtube-ui.com",          // ad pattern scripts
        "google-analytics.com",
        "googletagmanager.com"
    ]

    static let blockedKeywords = [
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
    ]

    static func isAd(_ urlString: String) -> Bool {
        let lower = urlString.lowercased()
        return blockedHosts.contains { lower.contains($0) } ||
               blockedKeywords.contains { lower.contains($0) }
    }

    /// Compiles a WebKit content rule list that blocks the same hosts and
    /// URL patterns natively — requests never leave the machine.
    static func compileContentRuleList(completion: @escaping (WKContentRuleList?) -> Void) {
        let rules = (blockedHosts + blockedKeywords).map { part in
            ["trigger": ["url-filter": NSRegularExpression.escapedPattern(for: part)],
             "action": ["type": "block"]]
        }
        guard let json = try? JSONSerialization.data(withJSONObject: rules) else { return completion(nil) }
        WKContentRuleListStore.default().compileContentRuleList(
            forIdentifier: "com.forgetube.blocklist",
            encodedContentRuleList: String(decoding: json, as: UTF8.self)
        ) { list, error in
            if let error { NSLog("Requests to ad servers are not blocked: %@", "\(error)") }
            DispatchQueue.main.async { completion(list) }
        }
    }
}

// MARK: - YouTube URL helpers (ported from the Android app)

enum YouTubeURL {

    private static let idRegex = try! NSRegularExpression(pattern: "^[A-Za-z0-9_-]{11}$")

    private static func isVideoId(_ s: String) -> Bool {
        idRegex.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) != nil
    }

    /// Extracts an 11-character video id from any YouTube URL form:
    /// watch?v=, youtu.be/, /shorts/, /embed/, /live/, /v/, or a bare id.
    static func extractVideoId(_ input: String) -> String? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return nil }
        if isVideoId(trimmed) { return trimmed }

        guard let comps = URLComponents(
            string: trimmed.contains("://") ? trimmed : "https://" + trimmed
        ), let host = comps.host?.lowercased() else { return nil }

        if host == "youtu.be" {
            let id = String(comps.path.drop(while: { $0 == "/" }))
            return isVideoId(id) ? id : nil
        }

        if host.hasSuffix("youtube.com") || host.hasSuffix("youtube-nocookie.com") {
            if let v = comps.queryItems?.first(where: { $0.name == "v" })?.value,
               isVideoId(v) {
                return v
            }
            let segments = comps.path.split(separator: "/").map(String.init)
                .filter { !$0.isEmpty }
            let prefixes: Set<String> = ["shorts", "embed", "live", "v"]
            if let idx = segments.firstIndex(where: { prefixes.contains($0) }),
               idx + 1 < segments.count, isVideoId(segments[idx + 1]) {
                return segments[idx + 1]
            }
            return nil
        }
        return nil
    }

    static func watchUrl(_ videoId: String) -> String {
        "https://www.youtube.com/watch?v=\(videoId)&autoplay=1"
    }

    static func searchUrl(_ query: String) -> String {
        "https://www.youtube.com/results?search_query=" +
            (query.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? query)
    }

    static func looksLikeUrl(_ input: String) -> Bool {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.hasPrefix("http://") || trimmed.hasPrefix("https://") ||
            (trimmed.contains(".") && !trimmed.contains(" "))
    }
}

// MARK: - Visual ad blocking script (same JS as the Android app)

enum AdScript {

    static let javascript = """
    (function () {
        if (window.__forgetubeInstalled) return;
        window.__forgetubeInstalled = true;

        var AD_SELECTORS = [
            'ytd-ad-slot-renderer',
            'ytd-promoted-sparkles-web-renderer',
            'ytd-promoted-video-renderer',
            'ytd-display-ad-renderer',
            'ytd-search-promo-renderer',
            'ytd-banner-promo-renderer',
            'ytd-statement-banner-renderer',
            'ytd-mealbar-promo-renderer',
            'ytd-compact-promoted-video-renderer',
            'ytd-masthead-ad',
            '#masthead-ad',
            '#player-ads',
            '.ytp-ad-module',
            '.ytp-ad-overlay-container',
            '.ytp-ad-player-overlay',
            '.ytp-ad-progress',
            '.ytp-ad-status',
            '.ytp-ad-text',
            '.ytp-ad-skip-button-container',
            '.ytp-ad-pingup-container',
            '.video-ads',
            '.ytp-ad-slot-renderer',
            '.ad-container',
            '#ads .ytp-ad'
        ];

        function hideAds() {
            try {
                for (var i = 0; i < AD_SELECTORS.length; i++) {
                    var els = document.querySelectorAll(AD_SELECTORS[i]);
                    for (var j = 0; j < els.length; j++) {
                        els[j].style.setProperty('display', 'none', 'important');
                    }
                }

                // Auto-skip: classic + modern skip buttons
                var skip = document.querySelector(
                    '.ytp-ad-skip-button, .ytp-ad-skip-button-modern, .ytp-skip-ad-button');
                if (skip && skip.offsetParent !== null) {
                    skip.click();
                }

                // Any other visible "skip ad" button. Not just "skip": YouTube's
                // "Skip navigation" button takes the cursor out of the search box
                var btns = document.querySelectorAll('button');
                for (var k = 0; k < btns.length; k++) {
                    var label = (btns[k].getAttribute('aria-label') || '').toLowerCase();
                    var text = (btns[k].textContent || '').toLowerCase();
                    if (btns[k].offsetParent !== null &&
                        (label.indexOf('skip ad') >= 0 || text.indexOf('skip ad') >= 0)) {
                        btns[k].click();
                    }
                }
            } catch (e) { /* page navigating away */ }
        }

        hideAds();

        var observer = new MutationObserver(function () { hideAds(); });
        observer.observe(document, {
            childList: true,
            subtree: true
        });

        // Safety net in case mutations are batched or missed
        setInterval(hideAds, 1000);
    })();
    """
}

// MARK: - Watch history (UserDefaults)

final class History {

    private let defaults = UserDefaults.standard
    private let key = "forgetube.history"
    private let maxItems = 30

    func all() -> [String] {
        defaults.stringArray(forKey: key) ?? []
    }

    func add(_ url: String) {
        var items = all()
        items.removeAll { $0 == url }
        items.insert(url, at: 0)
        if items.count > maxItems { items = Array(items.prefix(maxItems)) }
        defaults.set(items, forKey: key)
    }

    func clear() {
        defaults.removeObject(forKey: key)
    }
}

// MARK: - App

final class AppDelegate: NSObject, NSApplicationDelegate, WKNavigationDelegate {

    private var window: NSWindow!
    private var webView: WKWebView!
    private var urlField: NSTextField!
    private var recentPopup: NSPopUpButton!
    private let history = History()

    // Layout constants for the top bar
    private let barHeight: CGFloat = 48
    private let playWidth: CGFloat = 80
    private let searchWidth: CGFloat = 92
    private let recentWidth: CGFloat = 150
    private let clearWidth: CGFloat = 64

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        buildMenu()
        buildWindow()

        let config = WKWebViewConfiguration()
        config.mediaTypesRequiringUserActionForPlayback = []
        config.preferences.setValue(true, forKey: "developerExtrasEnabled")
        config.userContentController.addUserScript(
            WKUserScript(
                source: AdScript.javascript,
                injectionTime: .atDocumentStart,
                forMainFrameOnly: false
            )
        )
        if let file = Bundle.main.url(forResource: "subscriptions", withExtension: "js"),
           let script = try? String(contentsOf: file, encoding: .utf8) {
            config.userContentController.addUserScript(
                WKUserScript(source: script, injectionTime: .atDocumentStart, forMainFrameOnly: true)
            )
        }

        webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = self
        webView.autoresizingMask = [.width, .height]
        webView.frame = NSRect(
            x: 0, y: 0,
            width: window.contentLayoutRect.width,
            height: window.contentLayoutRect.height - barHeight
        )
        window.contentView?.addSubview(webView)

        refreshRecent()

        // Compile the native blocklist, then start on YouTube.
        AdBlocker.compileContentRuleList { [weak self] list in
            guard let self else { return }
            if let list {
                self.webView.configuration.userContentController.add(list)
            }
            self.navigate("https://www.youtube.com")
        }

        NSApp.activate(ignoringOtherApps: true)
        checkForUpdate(askedByUser: false)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    // MARK: UI

    private func buildWindow() {
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1100, height: 750),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Forgetube"
        window.minSize = NSSize(width: 640, height: 420)
        window.appearance = NSAppearance(named: .darkAqua)
        window.center()

        let content = NSView(frame: window.contentLayoutRect)
        content.autoresizingMask = [.width, .height]
        window.contentView = content

        let w = content.bounds.width
        let bar = NSView(
            frame: NSRect(x: 0, y: content.bounds.height - barHeight, width: w, height: barHeight)
        )
        bar.autoresizingMask = [.width, .minYMargin]
        content.addSubview(bar)

        let rightMargin: CGFloat = 8
        let gap: CGFloat = 6

        let clearBtn = makeButton("Clear", width: clearWidth)
        clearBtn.action = #selector(clearHistoryClicked)
        position(clearBtn, bar: bar, rightOffset: rightMargin)

        recentPopup = NSPopUpButton(
            frame: NSRect(x: 0, y: 10, width: recentWidth, height: 28),
            pullsDown: false
        )
        recentPopup.autoresizingMask = [.minXMargin]
        recentPopup.target = self
        recentPopup.action = #selector(recentChanged)
        position(recentPopup, bar: bar, rightOffset: rightMargin + clearWidth + gap)

        let searchBtn = makeButton("Search", width: searchWidth)
        searchBtn.action = #selector(searchClicked)
        position(searchBtn, bar: bar,
                 rightOffset: rightMargin + clearWidth + gap + recentWidth + gap)

        let playBtn = makeButton("Play", width: playWidth)
        playBtn.action = #selector(playClicked)
        position(playBtn, bar: bar,
                 rightOffset: rightMargin + clearWidth + gap + recentWidth + gap + searchWidth + gap)

        urlField = NSTextField(frame: NSRect(x: 12, y: 10, width: 100, height: 28))
        urlField.autoresizingMask = [.width]
        urlField.frame = NSRect(
            x: 12, y: 10,
            width: bar.bounds.width - (12 + playWidth + searchWidth + recentWidth + clearWidth + gap * 4 + 8),
            height: 28
        )
        urlField.placeholderString = "YouTube link, video ID or search…"
        urlField.font = NSFont.systemFont(ofSize: 13)
        urlField.target = self
        urlField.action = #selector(urlFieldEnter)
        bar.addSubview(urlField)

        window.makeKeyAndOrderFront(nil)
    }

    private func makeButton(_ title: String, width: CGFloat) -> NSButton {
        let button = NSButton(frame: NSRect(x: 0, y: 9, width: width, height: 30))
        button.title = title
        button.bezelStyle = .rounded
        button.font = NSFont.systemFont(ofSize: 13)
        button.autoresizingMask = [.minXMargin]
        button.target = self
        return button
    }

    private func position(_ view: NSView, bar: NSView, rightOffset: CGFloat) {
        var frame = view.frame
        frame.origin.x = bar.bounds.width - rightOffset - frame.width
        view.frame = frame
        bar.addSubview(view)
    }

    private func buildMenu() {
        let mainMenu = NSMenu()

        let appItem = NSMenuItem()
        mainMenu.addItem(appItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "About Forgetube",
                        action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)),
                        keyEquivalent: "")
        appMenu.addItem(withTitle: "Check for Updates…",
                        action: #selector(checkForUpdateClicked), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Hide Forgetube",
                        action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit Forgetube",
                        action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu

        let editItem = NSMenuItem()
        mainMenu.addItem(editItem)
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        editMenu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All",
                         action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = editMenu

        NSApp.mainMenu = mainMenu
    }

    // MARK: Actions

    @objc private func urlFieldEnter() { play() }
    @objc private func playClicked() { play() }

    @objc private func searchClicked() {
        let text = urlField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        navigate(YouTubeURL.searchUrl(text))
    }

    @objc private func clearHistoryClicked() {
        history.clear()
        refreshRecent()
    }

    @objc private func recentChanged() {
        guard let item = recentPopup.selectedItem,
              let url = item.representedObject as? String else { return }
        navigate(url)
    }

    private func play() {
        let text = urlField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        if let id = YouTubeURL.extractVideoId(text) {
            let url = YouTubeURL.watchUrl(id)
            history.add(url)
            refreshRecent()
            navigate(url)
        } else if YouTubeURL.looksLikeUrl(text) {
            navigate(text.hasPrefix("http") ? text : "https://" + text)
        } else {
            navigate(YouTubeURL.searchUrl(text))
        }
    }

    private func navigate(_ url: String) {
        guard let u = URL(string: url) else { return }
        webView.load(URLRequest(url: u))
    }

    private func refreshRecent() {
        let items = history.all()
        let menu = NSMenu()
        for url in items {
            let item = NSMenuItem(title: url, action: #selector(recentChanged), keyEquivalent: "")
            item.target = self
            item.representedObject = url
            menu.addItem(item)
        }
        recentPopup.menu = menu
        recentPopup.isEnabled = !items.isEmpty
    }

    // MARK: Updates

    @objc private func checkForUpdateClicked() { checkForUpdate(askedByUser: true) }

    /// Runs at every start. Then it only speaks up when there is a new version.
    private func checkForUpdate(askedByUser: Bool) {
        let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        Task { @MainActor in
            do {
                guard let latest = try await Updater.latestVersion(), Updater.isNewer(latest, than: current) else {
                    if askedByUser { ask("There is no update", "You have version \(current).", "OK") }
                    return
                }
                guard ask("Forgetube \(latest) is available", "You have version \(current).",
                          "Update and Restart", "Later") else { return }
                window.title = "Forgetube – downloading update…"
                defer { window.title = "Forgetube" }
                do {
                    let zip = try await Updater.download(latest)
                    defer { try? FileManager.default.removeItem(at: zip) }
                    try Updater.install(zip, over: Bundle.main.bundleURL)
                    try Updater.run("/usr/bin/open", "-n", Bundle.main.bundlePath)
                    NSApp.terminate(nil)
                } catch {
                    if ask("Update failed", error.localizedDescription, "Open Download Page", "Cancel") {
                        NSWorkspace.shared.open(Updater.releasePage)
                    }
                }
            } catch {
                if askedByUser { ask("Can't check for updates", error.localizedDescription, "OK") }
            }
        }
    }

    @discardableResult
    private func ask(_ title: String, _ text: String, _ buttons: String...) -> Bool {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        buttons.forEach { alert.addButton(withTitle: $0) }
        return alert.runModal() == .alertFirstButtonReturn
    }

    // MARK: WKNavigationDelegate

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        urlField.stringValue = webView.url?.absoluteString ?? ""
    }
}

// MARK: - Entry point

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()