#!/usr/bin/env bash
# Removes what scripts/install-tools.sh added: tack, direnv and nix-direnv from your Nix
# profile, then (if you confirm) Nix itself. Each step asks first.
# Remove the direnv hook line from your shell config by hand afterwards (README.md shows where).
set -euo pipefail

info() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok() { printf '\033[1;32m ok\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m !!\033[0m %s\n' "$*" >&2; }

confirm() {
    local answer
    printf '%s [y/N] ' "$1"
    read -r answer </dev/tty || answer=""
    case "$answer" in
    [yY] | [yY][eE][sS]) return 0 ;;
    *) return 1 ;;
    esac
}

if command -v nix >/dev/null; then
    info "Your Nix profile contains:"
    nix --extra-experimental-features "nix-command flakes" profile list || true
    if confirm "Remove tack, direnv and nix-direnv from your Nix profile?"; then
        for pkg in tack direnv nix-direnv; do
            nix --extra-experimental-features "nix-command flakes" profile remove "$pkg" ||
                warn "$pkg was not in your Nix profile"
        done
        ok "Profile tools removed"
    fi
fi

direnvrc="${XDG_CONFIG_HOME:-$HOME/.config}/direnv/direnvrc"
if [ -f "$direnvrc" ] && grep -q "nix-direnv/direnvrc" "$direnvrc"; then
    warn "Remove the nix-direnv 'source' line from $direnvrc"
fi

if [ -x /nix/nix-installer ]; then
    info "Nix was installed with the official Nix installer."
    if confirm "Uninstall Nix completely, including /nix and everything in it?"; then
        /nix/nix-installer uninstall
    fi
elif [ -d /nix ]; then
    warn "Nix was installed with the scripted installer: follow 'Uninstalling Nix' in README.md."
else
    ok "Nix is not installed"
fi
