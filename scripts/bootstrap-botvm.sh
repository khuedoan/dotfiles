#!/usr/bin/env bash
# Bootstrap the Grok Bot box (Debian container, no systemd, user `box`).
#
# Idempotent: safe to re-run, every step is skipped if already done.
# The box is replaced from time to time and only /workspace persists, so
# Nix (single-user, /nix on the root disk) is reinstalled on a fresh box.
#
# Usage: ./scripts/bootstrap-botvm.sh   (or: make botvm)

set -euo pipefail

REPO_URL="${REPO_URL:-https://github.com/khuedoan/dotfiles}"
CHECKOUT="${CHECKOUT:-/workspace/dotfiles}"
FLAKE_ATTR="${FLAKE_ATTR:-box@botvm}"
HM_REF="${HM_REF:-github:nix-community/home-manager/release-26.05}"

log() { printf '\033[1m==> %s\033[0m\n' "$*"; }

# 1. Nix, single-user (no daemon, there's no init system to supervise it)
if [ ! -x "$HOME/.nix-profile/bin/nix" ] && ! command -v nix >/dev/null 2>&1; then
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

# 3. Repository checkout on the persistent disk
if [ ! -d "$CHECKOUT/.git" ]; then
    log "Cloning $REPO_URL to $CHECKOUT"
    git clone "$REPO_URL" "$CHECKOUT"
else
    log "Using existing checkout at $CHECKOUT"
fi

# 4. Apply the home-manager configuration (back up conflicting files, e.g. Debian's .bashrc)
log "Applying $CHECKOUT#$FLAKE_ATTR"
nix run "$HM_REF" -- switch \
    -b hm-bak \
    --flake "$CHECKOUT#$FLAKE_ATTR" \
    --option accept-flake-config true

# 5. Garbage collection (no systemd timer available for nix.gc)
log "Collecting garbage older than 30 days"
nix-collect-garbage --delete-older-than 30d >/dev/null

log "Done"
