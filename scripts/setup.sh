#!/usr/bin/env bash
# Prepares this project: pins nixpkgs with tack (first time only), builds the shell once to
# check it works, and tells you how to turn on direnv. Safe to run again at any time.
set -euo pipefail

info() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok() { printf '\033[1;32m ok\033[0m %s\n' "$*"; }
die() {
    printf '\033[1;31merr\033[0m %s\n' "$*" >&2
    exit 1
}

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

command -v nix-shell >/dev/null ||
    die "nix-shell not found: install Nix first (README.md, step 2, or ./scripts/install-tools.sh)"

if [ -f env/nix/.tack/default.nix ]; then
    ok "nixpkgs is already pinned in env/nix/.tack"
else
    command -v tack >/dev/null ||
        die "tack not found: install it first (README.md, step 3, or ./scripts/install-tools.sh)"
    [ -e env/nix/.tack ] &&
        die "env/nix/.tack exists but has no default.nix: remove it and run this script again"
    info "Pinning nixpkgs (nixpkgs-unstable) with tack"
    (
        cd env/nix
        tack init
        tack add nixpkgs github:NixOS/nixpkgs/nixpkgs-unstable --fetch
    )
    ok "Pinned. Commit env/nix/.tack so everyone gets exactly the same packages."
fi

info "Building the shell (the first run downloads packages and can take a few minutes)"
nix-shell env/nix/shell.nix --run 'just --version && jq --version'
ok "The shell works"

echo
if command -v direnv >/dev/null; then
    info "Last step: read .envrc, then run 'direnv allow' to load the shell whenever you cd here."
else
    info "direnv is not installed: enter the shell by hand with 'nix-shell env/nix/shell.nix'."
fi
