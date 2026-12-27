#!/usr/bin/env bash
# Builds a signed apt and dnf repository from the packages in a folder.
# Needs apt-ftparchive (apt-utils), createrepo_c, rpmsign (rpm) and a GPG secret key in the keyring.
# Usage: repository.sh <folder with .deb and .rpm> <output folder> <address it gets> <key fingerprint>
set -euo pipefail
packages=$(cd "${1:?}" && pwd)
mkdir -p "${2:?}"
out=$(cd "$2" && pwd)
address=${3:?}
key=${4:?}
sign() { gpg --batch --yes --local-user "$key" --digest-algo SHA256 "$@"; }

gpg --batch --yes --armor --output "$out/forgetube.asc" --export "$key"

# apt: one flat pool, one suite "stable" for every version of Debian and Ubuntu
mkdir -p "$out/apt/pool" "$out/apt/dists/stable/main/binary-all"
cp "$packages"/*.deb "$out/apt/pool/"
cd "$out/apt"
apt-ftparchive packages pool > dists/stable/main/binary-all/Packages
gzip -9nk dists/stable/main/binary-all/Packages
for arch in amd64 arm64; do cp -R dists/stable/main/binary-all "dists/stable/main/binary-$arch"; done
apt-ftparchive -o APT::FTPArchive::Release::Origin=Forgetube \
  -o APT::FTPArchive::Release::Label=Forgetube \
  -o APT::FTPArchive::Release::Suite=stable \
  -o APT::FTPArchive::Release::Codename=stable \
  -o APT::FTPArchive::Release::Architectures="all amd64 arm64" \
  -o APT::FTPArchive::Release::Components=main release dists/stable > "$out/Release"
mv "$out/Release" dists/stable/Release
sign --clearsign --output dists/stable/InRelease dists/stable/Release
sign --armor --detach-sign --output dists/stable/Release.gpg dists/stable/Release
cat > "$out/forgetube.sources" <<SOURCES
Types: deb
URIs: $address/apt
Suites: stable
Components: main
Signed-By: /etc/apt/keyrings/forgetube.asc
SOURCES

# dnf
mkdir -p "$out/rpm"
cp "$packages"/*.rpm "$out/rpm/"
rpmsign --define "_gpg_name $key" --addsign "$out"/rpm/*.rpm
createrepo_c --quiet "$out/rpm"
sign --armor --detach-sign --output "$out/rpm/repodata/repomd.xml.asc" "$out/rpm/repodata/repomd.xml"
cat > "$out/forgetube.repo" <<REPO
[forgetube]
name=Forgetube
baseurl=$address/rpm
enabled=1
gpgcheck=1
repo_gpgcheck=1
gpgkey=$address/forgetube.asc
REPO
