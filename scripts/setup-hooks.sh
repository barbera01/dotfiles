#!/usr/bin/env sh
# Install gitleaks + pre-commit and enable this repo's pre-commit hook.
# Safe to re-run. Linux and macOS.
set -eu

GITLEAKS_VERSION="${GITLEAKS_VERSION:-8.30.1}"
BIN_DIR="${BIN_DIR:-$HOME/.local/bin}"
repo=$(cd "$(dirname "$0")/.." && pwd)
export PATH="$BIN_DIR:$PATH"

has() { command -v "$1" >/dev/null 2>&1; }

install_gitleaks() {
  if has brew; then brew install gitleaks; return; fi

  case "$(uname -s)" in
    Linux) os=linux ;;
    Darwin) os=darwin ;;
    *) echo "Unsupported OS: install gitleaks manually" >&2; exit 1 ;;
  esac
  case "$(uname -m)" in
    x86_64 | amd64) arch=x64 ;;
    aarch64 | arm64) arch=arm64 ;;
    *) echo "Unsupported CPU: install gitleaks manually" >&2; exit 1 ;;
  esac

  file="gitleaks_${GITLEAKS_VERSION}_${os}_${arch}.tar.gz"
  url="https://github.com/gitleaks/gitleaks/releases/download/v${GITLEAKS_VERSION}"
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT

  curl -fsSL -o "$tmp/$file" "$url/$file"
  curl -fsSL -o "$tmp/checksums.txt" "$url/gitleaks_${GITLEAKS_VERSION}_checksums.txt"
  if has sha256sum; then sum="sha256sum"; else sum="shasum -a 256"; fi
  (cd "$tmp" && grep " $file\$" checksums.txt | $sum -c -)

  tar -xzf "$tmp/$file" -C "$tmp" gitleaks
  mkdir -p "$BIN_DIR"
  install -m 755 "$tmp/gitleaks" "$BIN_DIR/gitleaks"
}

install_precommit() {
  if has uv; then uv tool install pre-commit
  elif has pipx; then pipx install pre-commit
  elif has brew; then brew install pre-commit
  else echo "Install uv, pipx or brew first, then re-run" >&2; exit 1
  fi
}

has gitleaks || install_gitleaks
has pre-commit || install_precommit

cd "$repo"
pre-commit install
echo "gitleaks $(gitleaks version): pre-commit hook enabled"
