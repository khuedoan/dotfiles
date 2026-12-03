# Home-manager part, shared by NixOS/darwin hosts and standalone home-manager.
# Raw dotfiles in ./home are symlinked out of the store from the checkout.
{ config, lib, ... }:

let
  cfg = config.dotfiles;
  sourceRoot = ./home;

  relativeFiles = builtins.filter (relativePath: !builtins.elem relativePath cfg.excludeFiles) (
    map (lib.path.removePrefix sourceRoot) (lib.filesystem.listFilesRecursive sourceRoot)
  );

  # An empty `helper =` drops the raw config's "store" and any system helper
  credentialHelpers = {
    gh = [
      ""
      "!gh auth git-credential"
    ];
    osxkeychain = [
      ""
      "osxkeychain"
    ];
    none = [ "" ];
  };

  dotfiles = lib.genAttrs relativeFiles (relativePath: {
    # This improves iteration speed but provides fewer Nix guarantees.
    source = config.lib.file.mkOutOfStoreSymlink "${cfg.checkoutRoot}/modules/dotfiles/home/${relativePath}";
  });
in
{
  options.dotfiles = {
    checkoutRoot = lib.mkOption {
      type = lib.types.str;
      default = "${config.home.homeDirectory}/Projects/dotfiles";
      defaultText = lib.literalExpression ''"''${config.home.homeDirectory}/Projects/dotfiles"'';
      description = "Local checkout of this repository, the target of the dotfile symlinks.";
    };

    excludeFiles = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [ "./.config/sway/config" ];
      description = "Paths under modules/dotfiles/home (as ./relative/path) not to link.";
    };

    sharedHost = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Others (people or agents) can read this home directory, so no plaintext credentials.";
    };

    gitCredentialHelper = lib.mkOption {
      type = lib.types.enum [
        "store"
        "gh"
        "osxkeychain"
        "none"
      ];
      default = "store";
      description = ''
        Git credential helper. "store" is the raw git config's plaintext
        ~/.git-credentials; anything else is written to
        ~/.config/git/credentials, which the raw config includes last.
      '';
    };

    wallpaper.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to download the wallpaper into ~/Pictures/Wallpapers.";
    };
  };

  config = {
    assertions = [
      {
        assertion = !(cfg.sharedHost && cfg.gitCredentialHelper == "store");
        message = "dotfiles: gitCredentialHelper = \"store\" keeps plaintext credentials, not allowed with sharedHost = true";
      }
    ];

    home.file =
      dotfiles
      // lib.optionalAttrs (cfg.gitCredentialHelper != "store") {
        ".config/git/credentials".text = ''
          [credential]
        ''
        + lib.concatMapStrings (
          helper: "\thelper =${lib.optionalString (helper != "") " ${helper}"}\n"
        ) credentialHelpers.${cfg.gitCredentialHelper};
      }
      // lib.optionalAttrs cfg.wallpaper.enable {
        "Pictures/Wallpapers/astronaut-jellyfish.jpg".source = builtins.fetchurl {
          url = "https://github.com/user-attachments/assets/b63195d0-7fe3-4ab5-95c7-20127123836c";
          sha256 = "1g120j4z6665j4wh2g84m4rb24gvzdxyhx9lqym68cwn8ny2j7fz";
        };
      };
  };
}
