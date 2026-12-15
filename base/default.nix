{
  config,
  lib,
  pkgs,
  platform,
  ...
}:

{
  imports = [
    ./${platform.parsed.kernel.name}.nix
  ];

  options.primaryUser = {
    username = lib.mkOption {
      type = lib.types.str;
      description = "Local account username for this host.";
    };
  };

  config = {
    environment.systemPackages = with pkgs; [
      curl
      git
      jujutsu
      just
      tmux
      tree
      unzip
      watch
    ];

    programs = {
      zsh.enable = true;
      nh = {
        enable = true;
        clean = {
          enable = true;
          extraArgs = "--keep-since 30d --no-gcroots";
        };
      };
      direnv = {
        enable = true;
        silent = true;
      };
    };

    nix = {
      settings = {
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        trusted-users = [
          config.primaryUser.username
        ];
      };
    };

    home-manager = {
      useUserPackages = true;
      useGlobalPkgs = true;
    };
  };
}
