{ pkgs, ... }:

{
  environment = {
    packages = with pkgs; [
      git
      neovim
      openssh
      tmux
    ];
    etcBackupExtension = ".bak";
  };

  nix.extraOptions = ''
    experimental-features = nix-command flakes
  '';

  time.timeZone = "Asia/Ho_Chi_Minh";

  android-integration = {
    termux-reload-settings.enable = true;
    termux-setup-storage.enable = true;
  };

  system.stateVersion = "24.05";
}
