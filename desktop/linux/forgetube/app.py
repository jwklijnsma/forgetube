"""The window: an address bar on top of a WebKit view."""

import sys
import threading
from pathlib import Path

import gi

gi.require_version("Gtk", "4.0")
gi.require_version("WebKit", "6.0")

from gi.repository import Gio, GLib, Gtk, WebKit

from . import APP_ID, VERSION, adblock, updates, youtube
from .history import History

HOME = "https://www.youtube.com"


def subscriptions_script() -> str:
    """The same file in every client: next to this one in the package, in web/ in the repository."""
    here = Path(__file__).resolve()
    file = here.with_name("subscriptions.js")
    return (file if file.exists() else here.parents[3] / "web/subscriptions.js").read_text(encoding="utf-8")


class Window(Gtk.ApplicationWindow):
    def __init__(self, app: "App"):
        super().__init__(application=app, title="Forgetube", default_width=1100, default_height=750)
        self.history = app.history
        self.web = app.new_web_view()
        self.web.connect("load-changed", self._load_changed)
        self.web.set_vexpand(True)
        self.web.set_hexpand(True)

        # A header bar disappears by itself when a video goes fullscreen.
        header = Gtk.HeaderBar()
        self.entry = Gtk.Entry(placeholder_text="YouTube link, video ID or search…", hexpand=True)
        self.entry.connect("activate", lambda _: self.play())
        header.set_title_widget(self.entry)
        header.pack_start(self._button("go-previous-symbolic", "Back", self.web.go_back))
        header.pack_start(self._button("view-refresh-symbolic", "Reload", self.web.reload))
        self.recent = Gtk.MenuButton(label="Recent", popover=Gtk.Popover())
        header.pack_end(self.recent)
        for label, action in (("Search", self.search), ("Play", self.play)):
            button = Gtk.Button(label=label)
            button.connect("clicked", lambda _, action=action: action())
            header.pack_end(button)
        self.set_titlebar(header)

        self.box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        self.box.append(self.web)
        self.set_child(self.box)
        self._refresh_recent()

    @staticmethod
    def _button(icon, tooltip, action):
        button = Gtk.Button(icon_name=icon, tooltip_text=tooltip)
        button.connect("clicked", lambda _: action())
        return button

    def play(self):
        if text := self.entry.get_text().strip():
            self.open(text)

    def search(self):
        if text := self.entry.get_text().strip():
            self.web.load_uri(youtube.search_url(text))

    def open(self, text: str):
        url = youtube.address_for(text)
        if youtube.video_id(text):
            self.history.add(url)
            self._refresh_recent()
        self.web.load_uri(url)

    def _load_changed(self, web, event):
        if event == WebKit.LoadEvent.COMMITTED:
            self.entry.set_text(web.get_uri() or "")

    def _refresh_recent(self):
        items = self.history.all()
        self.recent.set_sensitive(bool(items))
        listing = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)

        def add(label, action):
            button = Gtk.Button(label=label, has_frame=False)
            button.get_child().set_xalign(0)
            button.connect("clicked", lambda _: (self.recent.popdown(), action()))
            listing.append(button)

        for url in items:
            add(url, lambda url=url: self.web.load_uri(url))
        listing.append(Gtk.Separator())
        add("Clear", self._clear_recent)
        scroller = Gtk.ScrolledWindow(
            child=listing, propagate_natural_height=True, propagate_natural_width=True,
            max_content_height=400, hscrollbar_policy=Gtk.PolicyType.NEVER,
        )
        self.recent.get_popover().set_child(scroller)

    def _clear_recent(self):
        self.history.clear()
        self._refresh_recent()

    def offer_update(self, latest: str):
        bar = Gtk.Box(spacing=12, margin_start=12, margin_end=12, margin_top=6, margin_bottom=6)
        bar.append(Gtk.Label(label=f"Forgetube {latest} is available. You have version {VERSION}.", hexpand=True, xalign=0))
        page = Gtk.Button(label="Open Download Page")
        page.connect("clicked", lambda _: Gio.AppInfo.launch_default_for_uri(updates.RELEASE_PAGE, None))
        later = Gtk.Button(label="Later")
        later.connect("clicked", lambda _: self.box.remove(bar))
        bar.append(page)
        bar.append(later)
        self.box.prepend(bar)


class App(Gtk.Application):
    def __init__(self, data: Path | None = None, cache: Path | None = None, home: str = HOME):
        super().__init__(application_id=APP_ID, flags=Gio.ApplicationFlags.HANDLES_COMMAND_LINE)
        self.data = data or Path(GLib.get_user_data_dir(), "forgetube")
        self.cache = cache or Path(GLib.get_user_cache_dir(), "forgetube")
        self.home = home
        self.history = History(self.data / "history.txt")
        self.window = None
        self.rules = None

    def do_command_line(self, command_line):
        text = " ".join(command_line.get_arguments()[1:]).strip()
        if self.window:
            if text:
                self.window.open(text)
            self.window.present()
        else:
            self._start(text)
        return 0

    def _start(self, text):
        self.hold()     # there is no window yet while WebKit compiles the blocklist
        store = WebKit.UserContentFilterStore.new(str(self.cache / "blocklist"))

        def compiled(store, result):
            try:
                self.rules = store.save_finish(result)
            except GLib.Error as error:
                print(f"forgetube: requests to ad servers are not blocked: {error.message}", file=sys.stderr)
            self.window = Window(self)
            self.window.present()
            self.release()
            if text:
                self.window.open(text)
            else:
                self.window.web.load_uri(self.home)
            self._check_for_update()

        store.save("forgetube", GLib.Bytes.new(adblock.content_rules()), None, compiled)

    def new_web_view(self):
        content = WebKit.UserContentManager()
        if self.rules:
            content.add_filter(self.rules)
        content.add_script(WebKit.UserScript.new(
            adblock.JAVASCRIPT, WebKit.UserContentInjectedFrames.ALL_FRAMES,
            WebKit.UserScriptInjectionTime.START, None, None,
        ))
        content.add_script(WebKit.UserScript.new(
            subscriptions_script(), WebKit.UserContentInjectedFrames.TOP_FRAME,
            WebKit.UserScriptInjectionTime.START, None, None,
        ))
        session = WebKit.NetworkSession.new(str(self.data / "web"), str(self.cache / "web"))
        session.get_cookie_manager().set_persistent_storage(
            str(self.data / "web" / "cookies.sqlite"), WebKit.CookiePersistentStorage.SQLITE)
        return WebKit.WebView(
            network_session=session,
            user_content_manager=content,
            website_policies=WebKit.WebsitePolicies(autoplay=WebKit.AutoplayPolicy.ALLOW),
        )

    def _check_for_update(self):
        """Runs at every start, and only speaks up when there is a new version."""
        if VERSION == "0.0.0" or updates.has_package_source():
            return

        def check():
            try:
                latest = updates.latest_version()
            except OSError:
                return      # no connection
            if latest and updates.is_newer(latest, VERSION):
                GLib.idle_add(lambda: self.window.offer_update(latest))

        threading.Thread(target=check, daemon=True).start()


def main():
    if sys.argv[1:] == ["--version"]:
        print(f"Forgetube {VERSION}")
        return 0
    GLib.set_prgname(APP_ID)
    GLib.set_application_name("Forgetube")
    return App().run(sys.argv)
