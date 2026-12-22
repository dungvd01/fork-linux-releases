#!/usr/bin/env bash
# install.sh — One-line installer for Fork for Linux (binary-only release repo)
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/dungvd01/fork-linux-releases/main/install.sh | bash
#   curl -fsSL .../install.sh | bash -s -- --user     # install to ~/.local/bin (no sudo)
#   curl -fsSL .../install.sh | bash -s -- --version v0.1.0
set -euo pipefail

REPO="${FORK_RELEASE_REPO:-dungvd01/fork-linux-releases}"
MODE="auto"
TAG=""

while [ $# -gt 0 ]; do
  case "$1" in
    --user) MODE="user"; shift ;;
    --system|--deb) MODE="deb"; shift ;;
    --version|-v) TAG="$2"; shift 2 ;;
    --repo) REPO="$2"; shift 2 ;;
    *) echo "Unknown flag: $1" >&2; exit 1 ;;
  esac
done

ARCH="$(uname -m)"
if [ "$ARCH" != "x86_64" ]; then
  echo "ERROR: Prebuilt binary currently supports Linux x86_64 (detected: $ARCH)." >&2
  exit 1
fi

API_URL="https://api.github.com/repos/${REPO}/releases/latest"
if [ -n "$TAG" ]; then
  API_URL="https://api.github.com/repos/${REPO}/releases/tags/${TAG}"
fi

echo "==> Checking release from ${REPO}..."
JSON="$(curl -fsSL "$API_URL")"

TAG_NAME="$(printf '%s' "$JSON" | python3 -c 'import sys,json; print(json.load(sys.stdin)["tag_name"])')"
echo "==> Found release ${TAG_NAME}"

WORK="$(mktemp -d /tmp/fork-linux-dl.XXXXXX)"
trap 'rm -rf "$WORK"' EXIT

if [ "$MODE" = "auto" ]; then
  if command -v dpkg >/dev/null 2>&1 && [ "$(id -u)" -eq 0 ]; then
    MODE="deb"
  elif command -v dpkg >/dev/null 2>&1 && sudo -n true 2>/dev/null; then
    MODE="deb"
  else
    MODE="auto_prompt"
  fi
fi

download_asset() {
  local pattern="$1"
  local url
  url="$(printf '%s' "$JSON" | python3 -c '
import sys, json, re
pat = sys.argv[1]
data = json.load(sys.stdin)
for a in data.get("assets", []):
    if re.search(pat, a["name"]):
        print(a["browser_download_url"])
        sys.exit(0)
sys.exit(1)
' "$pattern")" || return 1
  local fname="${url##*/}"
  echo "==> Downloading ${fname}..." >&2
  curl -fL --progress-bar "$url" -o "$WORK/$fname"
  printf '%s' "$WORK/$fname"
}

verify_checksum_if_available() {
  local file="$1"
  local base
  base="$(basename "$file")"
  local sums_file
  if sums_file="$(download_asset 'SHA256SUMS' 2>/dev/null)"; then
    local expected actual
    expected="$(awk -v f="$base" '$2 == f || $2 == "*"f {print $1; exit}' "$sums_file")"
    if [ -n "$expected" ]; then
      actual="$(sha256sum "$file" | awk '{print $1}')"
      if [ "$expected" != "$actual" ]; then
        echo "ERROR: SHA-256 mismatch for $base!" >&2
        echo "  Expected: $expected" >&2
        echo "  Actual:   $actual" >&2
        exit 1
      fi
      echo "==> SHA-256 verified (${actual:0:16}...)"
    fi
  fi
}

if [ "$MODE" = "deb" ] || { [ "$MODE" = "auto_prompt" ] && command -v dpkg >/dev/null 2>&1; }; then
  if DEB_PATH="$(download_asset '\.deb$')"; then
    verify_checksum_if_available "$DEB_PATH"
    echo "==> Installing .deb package (sudo dpkg -i)..."
    if [ "$(id -u)" -eq 0 ]; then
      dpkg -i "$DEB_PATH" || apt-get install -f -y
    else
      sudo dpkg -i "$DEB_PATH" || sudo apt-get install -f -y
    fi
    echo "==> Installed Fork for Linux (${TAG_NAME}) to /usr/bin/fork-linux"
    exit 0
  fi
fi

# Fallback or --user mode: install tar.gz into ~/.local
TAR_PATH="$(download_asset '\.tar\.gz$')"
verify_checksum_if_available "$TAR_PATH"
tar -xzf "$TAR_PATH" -C "$WORK"

mkdir -p "$HOME/.local/bin" "$HOME/.local/share/applications" "$HOME/.local/share/icons/hicolor/scalable/apps"
install -Dm755 "$WORK/fork-linux/bin/fork-linux" "$HOME/.local/bin/fork-linux"
if [ -f "$WORK/fork-linux/installer/fork-linux.svg" ]; then
  install -Dm644 "$WORK/fork-linux/installer/fork-linux.svg" "$HOME/.local/share/icons/hicolor/scalable/apps/fork-linux.svg"
fi
if [ -f "$WORK/fork-linux/installer/fork-linux.desktop" ]; then
  sed "s|^Exec=.*|Exec=$HOME/.local/bin/fork-linux %F|" "$WORK/fork-linux/installer/fork-linux.desktop" \
    > "$HOME/.local/share/applications/fork-linux.desktop"
fi
echo "==> Installed Fork for Linux (${TAG_NAME}) to $HOME/.local/bin/fork-linux"
case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) echo "    Note: Add ~/.local/bin to your PATH if needed." ;;
esac
