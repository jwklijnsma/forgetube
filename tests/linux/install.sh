#!/usr/bin/env bash
# Runs as root in a container: adds the test repository the way the docs say, installs
# Forgetube from it and starts it.
set -euo pipefail
url=http://localhost:8000
if command -v apt-get > /dev/null; then
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -q
  apt-get install -y -q curl ca-certificates xvfb xauth dbus-x11
  install -d -m 0755 /etc/apt/keyrings
  curl -fsSLo /etc/apt/keyrings/forgetube.asc $url/forgetube.asc
  curl -fsSLo /etc/apt/sources.list.d/forgetube.sources $url/forgetube.sources
  apt-get update -q
  apt-get install -y -q forgetube
  apt-cache policy forgetube | grep -F $url
else
  dnf install -y -q curl xorg-x11-server-Xvfb xorg-x11-xauth dbus-x11 dbus-daemon
  curl -fsSLo /etc/yum.repos.d/forgetube.repo $url/forgetube.repo
  dnf install -y forgetube
  dnf list --installed forgetube
fi
forgetube --version
# WebKit's own sandbox can't start inside a container.
export WEBKIT_DISABLE_SANDBOX_THIS_IS_DANGEROUS=1 GTK_A11Y=none LIBGL_ALWAYS_SOFTWARE=1
xvfb-run -a dbus-run-session /src/tests/linux/smoke.py
