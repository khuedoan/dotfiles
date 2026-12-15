{ config, pkgs, ... }:

{
  environment = {
    systemPackages = with pkgs; [
      colima
      coreutils
      docker
      gnupg
      mosh
      pinentry-tty
    ];

    systemPath = [
      "${config.homebrew.prefix}/bin"
    ];
  };

  # Create /etc/zshrc that loads the nix-darwin environment.
  programs = {
    zsh = {
      enableBashCompletion = false;
      enableCompletion = false;
      promptInit = "";
    };
  };
}
