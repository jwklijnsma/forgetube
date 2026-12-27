// Opens a page in WebKit with the blocklist of the macOS app. Started by run.sh, which adds
// AdBlocker from desktop/macos/main.swift.   Usage: blocklist-test <address>
import Cocoa
import WebKit

final class Page: NSObject, WKNavigationDelegate {
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { exit(0) }
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        print("FAIL  the page did not open: \(error.localizedDescription)")
        exit(1)
    }
}

let app = NSApplication.shared
let page = Page()
let webView = WKWebView(frame: NSRect(x: 0, y: 0, width: 800, height: 600))
webView.navigationDelegate = page
AdBlocker.compileContentRuleList { list in
    guard let list else {
        print("FAIL  WebKit refuses the blocklist")
        exit(1)
    }
    print("ok    WebKit accepts the blocklist")
    webView.configuration.userContentController.add(list)
    webView.load(URLRequest(url: URL(string: CommandLine.arguments[1])!))
}
DispatchQueue.main.asyncAfter(deadline: .now() + 60) {
    print("FAIL  the page did not finish")
    exit(1)
}
app.run()
