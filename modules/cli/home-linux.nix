# Home-manager part for Linux, shared by NixOS hosts and standalone home-manager
{ pkgs, ... }:

{
  home.packages = with pkgs.unstable; [
    # AI sandboxing
    bubblewrap
    socat
  ];
}
