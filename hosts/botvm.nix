# Grok Bot box: Debian container (not NixOS), no systemd, user `box`.
# Standalone home-manager (homeHosts in flake.nix). Only /workspace survives
# when the box is replaced, so Nix is reinstalled by the bootstrap, and there's
# no systemd timer for nh clean. From the checkout in /workspace/dotfiles (just
# and nh aren't installed on a fresh box, the dev shell has them):
#
#   ./scripts/bootstrap.py
#   nix develop -c just home botvm
#   just clean
{ pkgs, ... }:

{
  imports = [
    ../modules/cli/home.nix
    ../modules/cli/home-linux.nix
    ../modules/dotfiles/home.nix
    ../modules/work/home.nix
    ../modules/grokbot-skills/home.nix
  ];

  home = {
    stateVersion = "26.05";

    # Same as base's environment.systemPackages on NixOS/darwin, plus zsh
    # (programs.zsh.enable there) for the linked .zshrc, not a login shell here
    packages = with pkgs; [
      curl
      git
      jujutsu
      just
      tmux
      tree
      unzip
      watch
      zsh
    ];
  };

  targets.genericLinux.enable = true;

  programs = {
    home-manager.enable = true;

    # Same as base's programs.nh, without clean: there's no systemd timer, use
    # just clean instead
    nh.enable = true;

    direnv = {
      enable = true;
      silent = true;
    };

    # Agent shells are bash, keep it minimal
    bash = {
      enable = true;
      bashrcExtra = ''
        if [ -e "$HOME/.nix-profile/etc/profile.d/nix.sh" ]; then
          . "$HOME/.nix-profile/etc/profile.d/nix.sh"
        fi
        if [ -e "$HOME/.nix-profile/etc/profile.d/hm-session-vars.sh" ]; then
          . "$HOME/.nix-profile/etc/profile.d/hm-session-vars.sh"
        fi
        export PATH="$PATH:$HOME/.local/bin"
      '';
    };
  };

  dotfiles = {
    # /home is not persistent on the box, /workspace is
    checkoutRoot = "/workspace/dotfiles";
    # Shared with other agents: no plaintext credentials, use the gh CLI login
    sharedHost = true;
    gitCredentialHelper = "gh";
    wallpaper.enable = false;
    # Desktop-only files
    excludeFiles = [
      "./.config/feh/themes"
      "./.config/kitty/kitty.conf"
      "./.config/kitty/kitty.d/keymaps.conf"
      "./.config/kitty/kitty.d/theme.conf"
      "./.config/kitty/navigator.py"
      "./.config/mpv/input.conf"
      "./.config/mpv/mpv.conf"
      "./.config/niri/config.kdl"
      "./.config/noctalia/config.toml"
      "./.config/sway/config"
      "./.config/sway/config.d/keymaps"
      "./.config/sway/config.d/theme"
      "./.config/vimium/config.json"
      "./.config/zathura/zathurarc"
      "./.config/zed/keymap.json"
      "./.config/zed/settings.json"
      "./.local/bin/toggle-recording"
    ];
  };

  # Skills live in a separate private repository (not here), e.g.:
  # grokbot.skillsSource = "/workspace/grokbot-skills/skills";
}
