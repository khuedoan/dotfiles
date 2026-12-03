#!/usr/bin/env bash
# Bootstrap a standalone home-manager host (no NixOS or nix-darwin), e.g. the
# Grok Bot box or a Fedora machine: installs single-user Nix if missing, then
# applies homeConfigurations."<user>@<host>" from this repository.
#
# Idempotent: safe to re-run, every step is skipped if already done.
#
# Usage: ./scripts/bootstrap-home.sh <host|user@host>   (or: make home HOST=<host>)
#   HOST=botvm ./scripts/bootstrap-home.sh
#
# Environment:
#   HOST        host or user@host, if not given as an argument; a bare host
#               means "$USER@host"
#   CHECKOUT    repository checkout to apply from, cloned if missing (default:
#               the checkout containing this script, else ~/Projects/dotfiles).
#               Should match the host's dotfiles.checkoutRoot.
#   REPO_URL    repository to clone (default: https://github.com/khuedoan/dotfiles)
#   BACKUP_EXT  extension for files home-manager replaces (default: hm-bak)
#   GC_OLDER_THAN  if set (e.g. 30d), collect garbage older than that after
#               applying, for hosts without a timer for nix.gc

set -euo pipefail

target="${1:-${HOST:-}}"
if [ -z "$target" ]; then
    echo "usage: $0 <host|user@host>   (or HOST=<host> $0)" >&2
    exit 2
fi
case "$target" in
*@*) attr="$target" ;;
*) attr="${USER:-$(id -un)}@$target" ;;
esac

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -z "${CHECKOUT:-}" ]; then
    if git -C "$script_dir" rev-parse --show-toplevel >/dev/null 2>&1; then
        CHECKOUT="$(git -C "$script_dir" rev-parse --show-toplevel)"
    else
        CHECKOUT="$HOME/Projects/dotfiles"
    fi
fi
REPO_URL="${REPO_URL:-https://github.com/khuedoan/dotfiles}"
BACKUP_EXT="${BACKUP_EXT:-hm-bak}"
GC_OLDER_THAN="${GC_OLDER_THAN:-}"

log() { printf '\033[1m==> %s\033[0m\n' "$*"; }

# 1. Nix, single-user (works without an init system to supervise a daemon)
if ! command -v nix >/dev/null 2>&1 && [ ! -x "$HOME/.nix-profile/bin/nix" ]; then
    # The installer needs curl and xz, which minimal images often lack
    missing=()
    command -v curl >/dev/null 2>&1 || missing+=(curl)
    command -v xz >/dev/null 2>&1 || missing+=(xz)
    if [ ${#missing[@]} -gt 0 ]; then
        log "Installing ${missing[*]}"
        if command -v apt-get >/dev/null 2>&1; then
            sudo apt-get update -qq
            sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "${missing[@]/#xz/xz-utils}"
        elif command -v dnf >/dev/null 2>&1; then
            sudo dnf install -y "${missing[@]}"
        else
            echo "error: install ${missing[*]} first" >&2
            exit 1
        fi
    fi
    log "Installing Nix (single-user)"
    if [ ! -d /nix ]; then
        sudo install -d -m 0755 -o "$(id -u)" -g "$(id -g)" /nix
    fi
    curl --proto '=https' --tlsv1.2 -fsSL https://nixos.org/nix/install | sh -s -- --no-daemon --yes
else
    log "Nix already installed"
fi

if [ -e "$HOME/.nix-profile/etc/profile.d/nix.sh" ]; then
    # shellcheck disable=SC1091
    . "$HOME/.nix-profile/etc/profile.d/nix.sh"
fi

# 2. Enable flakes
mkdir -p "$HOME/.config/nix"
if ! grep -qs '^experimental-features.*flakes' "$HOME/.config/nix/nix.conf"; then
    log "Enabling flakes"
    echo 'experimental-features = nix-command flakes' >>"$HOME/.config/nix/nix.conf"
fi

# 3. Repository checkout
if [ ! -d "$CHECKOUT/.git" ]; then
    log "Cloning $REPO_URL to $CHECKOUT"
    git clone "$REPO_URL" "$CHECKOUT"
else
    log "Using checkout at $CHECKOUT"
fi

# Dotfiles are symlinked to the host's dotfiles.checkoutRoot, not to $CHECKOUT
checkout_root="$(nix eval --raw "$CHECKOUT#homeConfigurations.\"$attr\".config.dotfiles.checkoutRoot" 2>/dev/null || true)"
if [ -n "$checkout_root" ] && [ "$checkout_root" != "$CHECKOUT" ]; then
    echo "warning: $attr links dotfiles to $checkout_root, but CHECKOUT is $CHECKOUT" >&2
fi

# 4. Apply, with the home-manager version locked in the flake. Files in the
# way (e.g. the distribution's .bashrc) are renamed with BACKUP_EXT.
log "Applying $CHECKOUT#$attr"
nix run --inputs-from "$CHECKOUT" home-manager -- switch \
    -b "$BACKUP_EXT" \
    --flake "$CHECKOUT#$attr" \
    --option accept-flake-config true

# 5. Garbage collection, after the new generation is in place
if [ -n "$GC_OLDER_THAN" ]; then
    log "Collecting garbage older than $GC_OLDER_THAN"
    nix-collect-garbage --delete-older-than "$GC_OLDER_THAN" >/dev/null
fi

log "Done"
