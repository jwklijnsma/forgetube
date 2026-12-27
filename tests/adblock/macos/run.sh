#!/usr/bin/env bash
# Checks on a Mac that WebKit accepts the blocklist of the app and stops ad requests with it.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'kill "${server:-}" 2>/dev/null || true; rm -rf "$work"' EXIT

{ echo 'import WebKit'; sed -n '/^enum AdBlocker/,/^}/p' "$here/../../../desktop/macos/main.swift"; } > "$work/AdBlocker.swift"
swiftc "$work/AdBlocker.swift" "$here/main.swift" -o "$work/blocklist-test"

mkdir "$work/site"
echo '<!doctype html><script src="/pagead/ad.js"></script><script src="/normal.js"></script>' > "$work/site/index.html"
port=8765
python3 -m http.server "$port" --bind 127.0.0.1 --directory "$work/site" 2> "$work/requests" &
server=$!
curl -s --retry 20 --retry-connrefused --retry-delay 1 -o /dev/null "http://127.0.0.1:$port/"

"$work/blocklist-test" "http://127.0.0.1:$port/"
cat "$work/requests"
grep -q 'GET /normal.js' "$work/requests" || { echo "FAIL  the page did not load its own script"; exit 1; }
if grep -q 'GET /pagead/' "$work/requests"; then echo "FAIL  a request to an ad address was not blocked"; exit 1; fi
echo "ok    the ad request never left"
