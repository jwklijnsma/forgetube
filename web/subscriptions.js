/*
 * Subscriptions without an account. All four clients run this file in every page.
 *
 * On a video or channel page, YouTube's Subscribe button (which asks you to sign in) is replaced
 * by one that keeps the channel in the web view's local storage. The page /feed/subscriptions
 * then shows the newest videos of those channels, read from YouTube's public feed per channel.
 *
 * Someone who is signed in keeps YouTube's own subscriptions: then this script does nothing.
 * YouTube only allows trusted HTML, so everything here is built with createElement.
 */
(function () {
    'use strict';
    if (window !== window.top || window.__forgetubeSubscriptions) return;
    if (!/^(www|m)\.youtube\.com$/.test(location.hostname)) return;
    window.__forgetubeSubscriptions = true;

    var KEY = 'forgetube.subscriptions';
    var FEED_PATH = '/feed/subscriptions';
    var MAX_VIDEOS = 120;
    var CHANNEL_ID = /^UC[\w-]{22}$/;

    // YouTube's own button. Each line: desktop, then mobile.
    var ON_VIDEO = '#owner ytd-subscribe-button-renderer, ' +
        'yt-compact-channel-bar-view-model yt-subscribe-button-view-model';
    var ON_CHANNEL = 'yt-page-header-view-model .ytFlexibleActionsViewModelAction:first-of-type';

    var CSS =
        '[data-forgetube-hidden], ' +
        'html[data-forgetube-feed] ytd-page-manager > :not(#forgetube-feed), ' +
        'html[data-forgetube-feed] .page-container > :not(#forgetube-feed) { display: none !important; }' +
        '.forgetube-button { font: 500 14px/36px Roboto, Arial, sans-serif; height: 36px; padding: 0 16px;' +
        ' border: 0; border-radius: 18px; cursor: pointer; white-space: nowrap; background: #e60023; color: #fff; }' +
        '.forgetube-button.subscribed { background: rgba(128, 128, 128, .25); }' +
        '.forgetube-button.subscribed, #forgetube-feed { color: var(--yt-sys-color-baseline--text-primary, inherit); }' +
        '#forgetube-feed { font: 14px/20px Roboto, Arial, sans-serif; padding: 24px 16px 80px;' +
        ' max-width: 1600px; margin: 0 auto; box-sizing: border-box; width: 100%; }' +
        '#forgetube-feed h1 { font-size: 20px; line-height: 28px; margin: 0 0 12px; }' +
        '#forgetube-feed summary { cursor: pointer; margin-bottom: 16px; }' +
        '#forgetube-feed li { display: flex; align-items: center; justify-content: space-between;' +
        ' max-width: 480px; margin-bottom: 8px; }' +
        '#forgetube-feed ul { list-style: none; margin: 0 0 24px; padding: 0; }' +
        '#forgetube-feed a { color: inherit; text-decoration: none; }' +
        '#forgetube-feed .videos { display: grid; gap: 24px 16px;' +
        ' grid-template-columns: repeat(auto-fill, minmax(min(260px, 100%), 1fr)); }' +
        '#forgetube-feed img { width: 100%; aspect-ratio: 16 / 9; object-fit: cover; border-radius: 12px;' +
        ' background: rgba(128, 128, 128, .25); display: block; margin-bottom: 8px; }' +
        '#forgetube-feed .title { font-weight: 500; font-size: 16px; line-height: 22px; overflow-wrap: anywhere; }' +
        '#forgetube-feed .about { opacity: .7; }';

    function element(tag, properties, children) {
        var made = Object.assign(document.createElement(tag), properties);
        (children || []).forEach(function (child) { made.appendChild(child); });
        return made;
    }

    // --- The list of channels: [{id, name}] ---

    function subscriptions() {
        try {
            var list = JSON.parse(localStorage.getItem(KEY)) || [];
            return list.filter(function (channel) { return CHANNEL_ID.test(channel.id); });
        } catch (e) {
            return [];
        }
    }

    function isSubscribed(id) {
        return subscriptions().some(function (channel) { return channel.id === id; });
    }

    function setSubscribed(channel, on) {
        var list = subscriptions().filter(function (other) { return other.id !== channel.id; });
        if (on) list.push({ id: channel.id, name: channel.name || '' });
        localStorage.setItem(KEY, JSON.stringify(list));
    }

    // --- Which channel is this page about? ---

    /** What the page is about, as an address, or null when it is not a video or a channel. */
    function pageAddress() {
        if (location.pathname === '/watch') {
            var video = new URLSearchParams(location.search).get('v');
            return video && '/watch?v=' + video;
        }
        var channel = location.pathname.match(/^\/(@[^/]+|(channel|c|user)\/[^/]+)/);
        return channel && channel[0];
    }

    var channelPages = {};

    /** A promise of {id, name}, or of null when it isn't known (yet). */
    function channelOf(address) {
        if (address.indexOf('/watch') === 0) {
            var player = document.getElementById('movie_player');
            var answer = player && player.getPlayerResponse && player.getPlayerResponse();
            var video = answer && answer.videoDetails;
            // Right after a click on another video, the player still has the previous one.
            var known = video && '/watch?v=' + video.videoId === address && CHANNEL_ID.test(video.channelId);
            return Promise.resolve(known ? { id: video.channelId, name: video.author } : null);
        }
        if (!channelPages[address]) {
            // Every channel page links to its feed. The page on screen can still have the link of an earlier one.
            channelPages[address] = fetch(address).then(function (response) { return response.text(); })
                .then(function (html) {
                    var id = html.match(/\/feeds\/videos\.xml\?channel_id=(UC[\w-]{22})/);
                    return id && { id: id[1], name: '' };
                })
                .catch(function () {
                    delete channelPages[address];
                    return null;
                });
        }
        return channelPages[address];
    }

    // --- The Subscribe button ---

    function subscribeButton(channel) {
        var button = element('button', { type: 'button' });
        button.draw = function () {
            var on = isSubscribed(channel.id);
            var text = on ? 'Subscribed' : 'Subscribe';
            if (button.textContent !== text) button.textContent = text;
            button.className = 'forgetube-button' + (on ? ' subscribed' : '');
            button.setAttribute('aria-pressed', on);
        };
        button.addEventListener('click', function (event) {
            event.preventDefault();
            event.stopPropagation();
            setSubscribed(channel, !isSubscribed(channel.id));
            button.draw();
        });
        button.draw();
        return button;
    }

    function replaceButtons() {
        var address = pageAddress();
        document.querySelectorAll('.forgetube-button[data-page]').forEach(function (button) {
            var original = button.nextElementSibling;
            if (button.dataset.page === address && original) return button.draw();
            if (original) original.removeAttribute('data-forgetube-hidden');
            button.remove();
        });
        // YouTube may have thrown away our button: without it, its own has to show.
        document.querySelectorAll('[data-forgetube-hidden]').forEach(function (original) {
            var before = original.previousElementSibling;
            if (!before || !before.matches('.forgetube-button')) original.removeAttribute('data-forgetube-hidden');
        });
        if (!address) return;

        document.querySelectorAll(address.indexOf('/watch') === 0 ? ON_VIDEO : ON_CHANNEL).forEach(function (original) {
            if (!original.parentElement.getClientRects().length) return;    // an earlier page, kept but not shown
            channelOf(address).then(function (channel) {
                var before = original.previousElementSibling;
                if (!channel || address !== pageAddress() || !original.parentElement) return;
                if (!before || !before.matches('.forgetube-button')) {
                    var button = subscribeButton(channel);
                    button.dataset.page = address;
                    original.parentElement.insertBefore(button, original);
                }
                original.setAttribute('data-forgetube-hidden', '');
            });
        });
    }

    // --- The page with new videos ---

    /** The feed of a channel as {name, videos}. XMLHttpRequest, because it can parse XML without trusted HTML. */
    function readFeed(id) {
        return new Promise(function (resolve, reject) {
            var request = new XMLHttpRequest();
            request.open('GET', '/feeds/videos.xml?channel_id=' + id);
            request.responseType = 'document';
            request.overrideMimeType('text/xml');
            request.timeout = 20000;
            request.onerror = request.ontimeout = reject;
            request.onload = function () {
                var feed = request.status === 200 && request.responseXML && request.responseXML.querySelector('feed');
                if (!feed) return reject();
                var text = function (parent, tag) {
                    var found = parent.getElementsByTagName(tag)[0];
                    return found ? found.textContent : '';
                };
                var name = text(feed, 'title');
                resolve({
                    name: name,
                    videos: Array.from(feed.getElementsByTagName('entry')).map(function (entry) {
                        var link = entry.getElementsByTagName('link')[0];
                        return {
                            id: text(entry, 'yt:videoId'),
                            title: text(entry, 'title'),
                            channel: name,
                            date: new Date(text(entry, 'published')),
                            isShort: !!link && /\/shorts\//.test(link.getAttribute('href'))
                        };
                    }).filter(function (video) { return /^[\w-]{11}$/.test(video.id) && !isNaN(video.date); })
                });
            };
            request.send();
        });
    }

    /** Reads all feeds, six at a time. */
    function readFeeds(channels) {
        var waiting = channels.slice(), videos = [], failed = [];
        function next() {
            var channel = waiting.shift();
            if (!channel) return null;
            return readFeed(channel.id).then(function (feed) {
                channel.name = feed.name || channel.name;
                videos = videos.concat(feed.videos);
            }, function () { failed.push(channel); }).then(next);
        }
        return Promise.all([1, 2, 3, 4, 5, 6].map(next)).then(function () {
            videos.sort(function (a, b) { return b.date - a.date; });
            return { videos: videos.slice(0, MAX_VIDEOS), failed: failed };
        });
    }

    function saveNames(channels) {
        var names = {};
        channels.forEach(function (channel) { names[channel.id] = channel.name; });
        // Read the list again: it may have changed while the feeds were loading.
        localStorage.setItem(KEY, JSON.stringify(subscriptions().map(function (channel) {
            return { id: channel.id, name: names[channel.id] || channel.name };
        })));
    }

    function videoCard(video) {
        return element('a', { href: (video.isShort ? '/shorts/' : '/watch?v=') + video.id }, [
            element('img', { src: 'https://i.ytimg.com/vi/' + video.id + '/mqdefault.jpg', alt: '', loading: 'lazy' }),
            element('div', { className: 'title', textContent: video.title }),
            element('div', {
                className: 'about',
                textContent: video.channel + ' · ' + video.date.toLocaleDateString(undefined, { dateStyle: 'medium' })
            })
        ]);
    }

    function channelList(channels) {
        var sorted = channels.slice().sort(function (a, b) { return a.name.localeCompare(b.name); });
        return element('details', {}, [
            element('summary', { textContent: channels.length + (channels.length === 1 ? ' channel' : ' channels') }),
            element('ul', {}, sorted.map(function (channel) {
                return element('li', {}, [
                    element('a', { href: '/channel/' + channel.id, textContent: channel.name || channel.id }),
                    subscribeButton(channel)
                ]);
            }))
        ]);
    }

    function feedPage() {
        var status = element('p', { className: 'about' });
        var page = element('div', { id: 'forgetube-feed' }, [
            element('h1', { textContent: 'Subscriptions' }), status
        ]);
        var channels = subscriptions();
        if (!channels.length) {
            status.textContent = 'No subscriptions yet. Open a video or a channel and choose Subscribe. ' +
                'You need no account: the list stays on this device.';
            return page;
        }
        status.textContent = 'Loading…';
        readFeeds(channels).then(function (result) {
            saveNames(channels);
            status.textContent = result.failed.length ? 'Not loaded: ' + result.failed.map(function (channel) {
                return channel.name || channel.id;
            }).join(', ') : '';
            page.appendChild(channelList(channels));
            page.appendChild(element('div', { className: 'videos' }, result.videos.map(videoCard)));
        });
        return page;
    }

    function showFeed() {
        var page = document.getElementById('forgetube-feed');
        var wanted = location.pathname === FEED_PATH;
        document.documentElement.toggleAttribute('data-forgetube-feed', wanted);
        if (!wanted) {
            if (page) page.remove();
            return;
        }
        var parent = document.querySelector('ytd-page-manager, .page-container');
        if (parent && !page) parent.insertBefore(feedPage(), parent.firstChild);
    }

    // YouTube changes pages without loading them, and redraws parts of a page, so keep looking.
    setInterval(function () {
        var signedIn = window.ytcfg && window.ytcfg.get && window.ytcfg.get('LOGGED_IN');
        if (signedIn !== false || !document.head) return;
        if (!document.getElementById('forgetube-style')) {
            document.head.appendChild(element('style', { id: 'forgetube-style', textContent: CSS }));
        }
        replaceButtons();
        showFeed();
    }, 500);
})();
