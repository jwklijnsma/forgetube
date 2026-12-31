package com.forgetube

/**
 * JavaScript injected into every loaded page.
 *
 * Network blocking alone cannot catch everything (some ads ride along on the
 * main page), so this script:
 *  1. hides known ad containers / overlays with CSS,
 *  2. auto-clicks "Skip ad" buttons,
 *  3. re-runs on every DOM mutation so late-loading ads disappear too.
 */
object AdScript {

    val javascript: String = """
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
    """.trimIndent()
}