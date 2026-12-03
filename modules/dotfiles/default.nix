{ config, ... }:

{
  home-manager.users.${config.primaryUser.username} = import ./home.nix;
}
