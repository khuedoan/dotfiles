{ config, pkgs, ... }:

{
  programs = {
    zsh.loginShellInit = ''
      if [ -z "$WAYLAND_DISPLAY" ] && [ "$XDG_VTNR" -eq 1 ]; then
        exec sway
      fi
    '';

    sway = {
      enable = true;
      wrapperFeatures.gtk = true;
      extraPackages = with pkgs; [
        autotiling
        grim
        slurp
        soteria
        wl-clipboard
      ];
    };

    noctalia = {
      enable = true;
      systemd = {
        enable = true;
        target = "sway-session.target";
      };
    };
  };

  xdg.portal = {
    enable = true;
    wlr.enable = true;
  };

  home-manager.users.${config.primaryUser.username}.gtk = {
    enable = true;
    colorScheme = "dark";
  };
}
