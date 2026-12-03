{ config, pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    file
    gcc
    gnumake
    killall
    python3
  ];

  programs = {
    gnupg.agent.enable = true;
  };

  home-manager.users.${config.primaryUser.username} = import ./home-linux.nix;
}
