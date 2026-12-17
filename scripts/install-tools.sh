#!/usr/bin/env bash
# Installs Nix, tack, direnv and nix-direnv on Arch Linux, Debian/Ubuntu, Fedora or macOS,
# then hooks direnv into your shell. Every step asks before it changes anything.
# It follows the manual steps in README.md, so you can read that section to see what it does.
set -euo pipefail

NIX_FLAGS=(--extra-experimental-features "nix-command flakes")
NIX_DAEMON_PROFILE=/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
NIX_SINGLE_PROFILE="$HOME/.nix-profile/etc/profile.d/nix.sh"

info() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok() { printf '\033[1;32m ok\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m !!\033[0m %s\n' "$*" >&2; }
die() {
    printf '\033[1;31merr\033[0m %s\n' "$*" >&2
    exit 1
}

# Reads from the terminal, so it also works when the script is piped into bash.
confirm() {
    local answer
    printf '%s [y/N] ' "$1"
    read -r answer </dev/tty || answer=""
    case "$answer" in
    [yY] | [yY][eE][sS]) return 0 ;;
    *) return 1 ;;
    esac
}

detect_os() {
    case "$(uname -s)" in
    Darwin) echo macos ;;
    Linux)
        [ -r /etc/os-release ] || die "cannot read /etc/os-release to detect your distribution"
        # shellcheck disable=SC1091
        . /etc/os-release
        case " ${ID:-} ${ID_LIKE:-} " in
        *" arch "*) echo arch ;;
        *" debian "* | *" ubuntu "*) echo debian ;;
        *" fedora "* | *" rhel "*) echo fedora ;;
        *) echo linux ;;
        esac
        ;;
    *) die "unsupported system: $(uname -s)" ;;
    esac
}

install_prerequisites() {
    local os="$1" missing=()
    command -v curl >/dev/null || missing+=(curl)
    command -v git >/dev/null || missing+=(git)

    if [ "$os" = macos ]; then
        if ! xcode-select -p >/dev/null 2>&1; then
            warn "git on macOS comes with the Xcode Command Line Tools."
            warn "Run 'xcode-select --install', finish the dialog, then run this script again."
            exit 1
        fi
        ok "curl and git are available"
        return
    fi

    if [ "${#missing[@]}" -eq 0 ]; then
        ok "curl and git are available"
        return
    fi

    info "Missing: ${missing[*]}"
    confirm "Install them with your package manager (uses sudo)?" || die "curl and git are required"
    case "$os" in
    arch) sudo pacman -S --needed --noconfirm "${missing[@]}" ;;
    debian) sudo apt-get update && sudo apt-get install -y "${missing[@]}" ;;
    fedora) sudo dnf install -y "${missing[@]}" ;;
    *) die "install ${missing[*]} with your package manager, then run this script again" ;;
    esac
}

load_nix() {
    if command -v nix >/dev/null; then return 0; fi
    # set -u would trip over unset variables inside Nix's profile scripts.
    set +u
    if [ -e "$NIX_DAEMON_PROFILE" ]; then
        # shellcheck disable=SC1090
        . "$NIX_DAEMON_PROFILE"
    elif [ -e "$NIX_SINGLE_PROFILE" ]; then
        # shellcheck disable=SC1090
        . "$NIX_SINGLE_PROFILE"
    fi
    set -u
    command -v nix >/dev/null
}

install_nix() {
    if load_nix; then
        ok "Nix is installed: $(nix --version)"
        return
    fi

    local os="$1" arch
    arch="$(uname -m)"
    info "Nix is not installed."
    confirm "Install Nix now (asks for your sudo password)?" || die "Nix is required"

    if [ "$os" = macos ] && [ "$arch" != arm64 ]; then
        # The new installer supports Apple Silicon only; Intel Macs use the scripted installer.
        curl --proto '=https' --tlsv1.2 -sSfL https://nixos.org/nix/install | sh -s -- --daemon
    elif [ "$os" != macos ] && [ ! -d /run/systemd/system ]; then
        # Without systemd there is no daemon to run, so install for this user only.
        curl --proto '=https' --tlsv1.2 -sSfL https://nixos.org/nix/install | sh -s -- --no-daemon
    else
        curl --proto '=https' --tlsv1.2 -sSfL https://channels.nixos.org/nix-latest/nix-installer |
            sh -s -- install --enable-flakes
    fi

    load_nix || die "Nix was installed but is not on PATH yet: open a new terminal and run this script again"
    ok "Nix is installed: $(nix --version)"
}

nix_profile_dir() {
    local candidate
    for candidate in "$HOME/.nix-profile" "${XDG_STATE_HOME:-$HOME/.local/state}/nix/profile"; do
        if [ -e "$candidate" ]; then
            echo "$candidate"
            return
        fi
    done
    echo "$HOME/.nix-profile"
}

install_user_tools() {
    local wanted=() profile
    profile="$(nix_profile_dir)"
    command -v tack >/dev/null || wanted+=(nixpkgs#tack)
    command -v direnv >/dev/null || wanted+=(nixpkgs#direnv)
    [ -e "$profile/share/nix-direnv/direnvrc" ] || wanted+=(nixpkgs#nix-direnv)

    if [ "${#wanted[@]}" -eq 0 ]; then
        ok "tack, direnv and nix-direnv are installed"
        return
    fi

    info "Will add to your Nix profile: ${wanted[*]}"
    confirm "Install them?" || die "tack, direnv and nix-direnv are required"
    nix "${NIX_FLAGS[@]}" profile add "${wanted[@]}"
    hash -r
    ok "tack, direnv and nix-direnv are installed"
}

configure_nix_direnv() {
    local profile direnvrc line
    profile="$(nix_profile_dir)"
    direnvrc="${XDG_CONFIG_HOME:-$HOME/.config}/direnv/direnvrc"
    line="source \"$profile/share/nix-direnv/direnvrc\""

    if [ -f "$direnvrc" ] && grep -qF "nix-direnv/direnvrc" "$direnvrc"; then
        ok "nix-direnv is already enabled in $direnvrc"
        return
    fi
    if [ ! -e "$profile/share/nix-direnv/direnvrc" ]; then
        warn "nix-direnv is not in your Nix profile; direnv will use its slower built-in 'use nix'"
        return
    fi

    info "nix-direnv caches the shell so entering the project is instant after the first time."
    if confirm "Add '$line' to $direnvrc?"; then
        mkdir -p "$(dirname "$direnvrc")"
        printf '%s\n' "$line" >>"$direnvrc"
        ok "nix-direnv enabled"
    fi
}

hook_direnv() {
    local shell_name rc hook
    shell_name="$(basename "${SHELL:-bash}")"
    # The hooks are written to the rc file literally, so they must not expand here.
    # shellcheck disable=SC2016
    case "$shell_name" in
    bash)
        rc="$HOME/.bashrc"
        # Terminal.app on macOS starts login shells, which read ~/.bash_profile.
        [ "$(uname -s)" = Darwin ] && rc="$HOME/.bash_profile"
        hook='eval "$(direnv hook bash)"'
        ;;
    zsh)
        rc="${ZDOTDIR:-$HOME}/.zshrc"
        hook='eval "$(direnv hook zsh)"'
        ;;
    fish)
        rc="${XDG_CONFIG_HOME:-$HOME/.config}/fish/config.fish"
        hook='direnv hook fish | source'
        ;;
    *)
        warn "Unknown shell '$shell_name': add the direnv hook by hand (https://direnv.net/docs/hook.html)"
        return
        ;;
    esac

    if [ -f "$rc" ] && grep -qF "direnv hook" "$rc"; then
        ok "direnv is already hooked into $rc"
        return
    fi

    info "direnv must be hooked into your shell to load .envrc files when you cd."
    if confirm "Append '$hook' to $rc?"; then
        mkdir -p "$(dirname "$rc")"
        printf '\n%s\n' "$hook" >>"$rc"
        ok "direnv hooked into $rc"
    else
        warn "Skipped. Add this line at the end of $rc yourself: $hook"
    fi
}

main() {
    local os
    os="$(detect_os)"
    info "Detected system: $os ($(uname -m))"
    [ "$os" = linux ] && warn "Unrecognised distribution: package steps may need to be done by hand."

    install_prerequisites "$os"
    install_nix "$os"
    install_user_tools
    configure_nix_direnv
    hook_direnv

    echo
    ok "All tools are installed."
    info "Next: open a NEW terminal, cd into this project and run ./scripts/setup.sh"
}

main "$@"
