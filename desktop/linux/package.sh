#!/usr/bin/env bash
# Builds the .deb and the .rpm. Both work on every processor type.
# Needs dpkg-deb and rpmbuild.   Usage: package.sh <version> <output folder>
set -euo pipefail
version=${1:?version, such as 1.2.3}
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Not a version: $version" >&2; exit 1; }
mkdir -p "${2:?output folder}"
out=$(cd "$2" && pwd)
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
umask 022

id=io.github.jwklijnsma.Forgetube
summary="YouTube without the ads"
homepage=https://github.com/jwklijnsma/forgetube
root=$work/root

install -Dm755 "$here/data/forgetube" "$root/usr/bin/forgetube"
install -Dm644 -t "$root/usr/share/forgetube/forgetube" "$here"/forgetube/*.py "$here/../../web/subscriptions.js"
sed -i "s/^VERSION = .*/VERSION = \"$version\"/" "$root/usr/share/forgetube/forgetube/__init__.py"
install -Dm644 -t "$root/usr/share/applications" "$here/data/$id.desktop"
install -Dm644 -t "$root/usr/share/icons/hicolor/scalable/apps" "$here/data/$id.svg"
install -Dm644 "$here/data/forgetube.1" "$root/usr/share/man/man1/forgetube.1"
gzip -9n "$root/usr/share/man/man1/forgetube.1"

# Debian, Ubuntu
deb=$work/deb
cp -a "$root" "$deb"
mkdir "$deb/DEBIAN"
cat > "$deb/DEBIAN/control" <<CONTROL
Package: forgetube
Version: $version
Architecture: all
Maintainer: Jan Wiebe Klijnsma <janwiebe@janwiebe.eu>
Installed-Size: $(du -sk "$root" | cut -f1)
Depends: python3 (>= 3.10), python3-gi, gir1.2-gtk-4.0, gir1.2-webkit-6.0
Recommends: gstreamer1.0-plugins-good, gstreamer1.0-plugins-bad, gstreamer1.0-libav
Section: video
Priority: optional
Homepage: $homepage
Description: $summary
 Opens YouTube in its own window, blocks requests to ad servers and hides or
 skips the ads that still get through.
CONTROL
(cd "$deb" && find usr -type f -print0 | sort -z | xargs -0 md5sum > DEBIAN/md5sums)
dpkg-deb --build --root-owner-group "$deb" "$out/forgetube_${version}_all.deb"

# Fedora
cat > "$work/forgetube.spec" <<SPEC
Name: forgetube
Version: $version
Release: 1
Summary: $summary
# The project has no license yet.
License: LicenseRef-Not-Specified
URL: $homepage
BuildArch: noarch
AutoReqProv: no
Requires: /usr/bin/python3, python3-gobject-base, gtk4, webkitgtk6.0, hicolor-icon-theme
Recommends: gstreamer1-plugins-good, gstreamer1-plugins-bad-free, gstreamer1-plugin-libav

%description
Opens YouTube in its own window, blocks requests to ad servers and hides or
skips the ads that still get through.

%install
cp -a $root/. %{buildroot}/

%files
/usr/bin/forgetube
/usr/share/forgetube
/usr/share/applications/$id.desktop
/usr/share/icons/hicolor/scalable/apps/$id.svg
/usr/share/man/man1/forgetube.1.gz
SPEC
rpmbuild -bb --quiet --define "_topdir $work/rpm" --define "_rpmdir $out" \
  --define "_rpmfilename forgetube-$version-1.noarch.rpm" \
  --define "_binary_payload w9.gzdio" --define "__os_install_post %{nil}" "$work/forgetube.spec"
