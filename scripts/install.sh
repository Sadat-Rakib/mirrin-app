#!/bin/sh
# Installs the latest Mirrin release for this machine.
#   curl -fsSL https://raw.githubusercontent.com/Sadat-Rakib/mirrin-app/main/scripts/install.sh | sh
#   ... | sh -s -- --dry-run      show what would happen
#   MIRRIN_INSTALL_DIR=~/bin ... | sh
set -eu

REPO="Sadat-Rakib/mirrin-app"
DRY_RUN=0
for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,5p' "$0" 2>/dev/null || true; exit 0 ;;
    *) echo "mirrin install: unknown option $arg" >&2; exit 2 ;;
  esac
done

say() { printf 'mirrin install: %s\n' "$*"; }
die() { printf 'mirrin install: %s\n' "$*" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || die "needs $1"; }

need uname; need tar; need mkdir
if command -v curl >/dev/null 2>&1; then
  fetch() { curl -fsSL --retry 3 -o "$2" "$1"; }
elif command -v wget >/dev/null 2>&1; then
  fetch() { wget -q -O "$2" "$1"; }
else
  die "needs curl or wget"
fi

os=$(uname -s); arch=$(uname -m)
case "$arch" in
  x86_64|amd64) arch=x86_64 ;;
  arm64|aarch64) arch=aarch64 ;;
  *) die "unsupported CPU $arch (x86_64 and ARM64 are supported)" ;;
esac
case "$os" in
  Linux) triple="$arch-unknown-linux-gnu" ;;
  Darwin) triple="$arch-apple-darwin" ;;
  *) die "unsupported system $os; on Windows download the .msi from https://github.com/$REPO/releases/latest" ;;
esac

asset="mirrin-$triple.tar.gz"
url="https://github.com/$REPO/releases/latest/download/$asset"

if [ -n "${MIRRIN_INSTALL_DIR:-}" ]; then
  dir=$MIRRIN_INSTALL_DIR
elif [ -w /usr/local/bin ]; then
  dir=/usr/local/bin
else
  dir=$HOME/.local/bin
fi

say "downloading $url"
say "installing to $dir/mirrin"
[ "$DRY_RUN" = 1 ] && { say "dry run, nothing changed"; exit 0; }

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT INT TERM
fetch "$url" "$tmp/$asset" || die "download failed: $url"
fetch "$url.sha256" "$tmp/$asset.sha256" || die "checksum download failed: $url.sha256"

expected=$(cut -d' ' -f1 "$tmp/$asset.sha256")
if command -v sha256sum >/dev/null 2>&1; then
  actual=$(sha256sum "$tmp/$asset" | cut -d' ' -f1)
else
  need shasum
  actual=$(shasum -a 256 "$tmp/$asset" | cut -d' ' -f1)
fi
[ "$expected" = "$actual" ] || die "checksum mismatch for $asset"
say "checksum verified"

tar -xzf "$tmp/$asset" -C "$tmp"
mkdir -p "$dir"
cp "$tmp/mirrin-$triple/mirrin" "$dir/mirrin.new"
chmod 755 "$dir/mirrin.new"
mv "$dir/mirrin.new" "$dir/mirrin"
say "installed $("$dir/mirrin" --version 2>/dev/null || echo mirrin)"
case ":$PATH:" in
  *":$dir:"*) ;;
  *) say "add $dir to your PATH to run mirrin" ;;
esac
