# Dotfiles

Minimal, performance-focused configuration using Nix.
[Extremely snappy](#performance) without sacrificing convenience.

![Screenshot](https://github.com/user-attachments/assets/baab84b5-d5cd-46a1-813a-8004a95d2ccf)

My [`dotfiles`](./modules/dotfiles/home) are optimized for Linux, but since
they are POSIX compliant, they should work on macOS or BSD as well (as long as
the necessary packages are available).

Please feel free to copy bits and pieces that you like ;)

## Overview

Repository layout:

- `flake.nix`: entrypoint
- `hosts/`: one per machine, each host imports the modules it needs.
- `base/`: shared baseline
- `modules/` composable modules that hosts can mix and match:
  - `cli`: shared command-line tools and development packages
  - `gui`: graphical apps and desktop settings for non-headless machines
  - `dotfiles`: configuration for nvim, tmux, zsh, fzf, sway, and more!
  - `personal`: personal-machine configuration
  - `work`: work-specific packages and configuration
  - `grokbot-skills`: Grok Bot skills sync (home-manager only)
- Modules follow this pattern:
  - `default.nix`: entrypoint (Nix convention)
  - `darwin.nix`: Darwin override
  - `linux.nix`: Linux override
  - `home.nix`: home-manager part, also used by standalone home-manager hosts
    such as `hosts/botvm.nix`

## Customize the configuration

Fork this repo, then:

- Add a new host to `hosts/${HOSTNAME}.nix` (or update an existing
one) to match your machine and it to `flake.nix`
- Customize the host's composable modules
- Set your username and hostname
- Replace the SSH public keys and dotfiles repository URLs (if you don't want to use my dotfiles)
- Replace any host-specific hardware settings
- Follow installation and usage instruction below
- Customize the rest of the repo for your needs and clean up things that you
  don't use

## Installation

Review the base, hosts, and modules directories and adjust the configuration to
match your machines before installing.

### NixOS (manual)

Boot into the NixOS live ISO, then install the tools needed for the initial
bootstrap:

```sh
nix-shell -p git just neovim disko
```

Clone the repository and run the installer:

```sh
git clone https://github.com/khuedoan/dotfiles
cd dotfiles
just install HOSTNAME /dev/DISK
```

Replace `HOSTNAME` with the host module you want to install and `/dev/DISK` with
the target disk device.

### NixOS (PXE)

Install NixOS over the network using [nixie](https://github.com/khuedoan/nixie)

```sh
just install-pxe
```

### macOS

Before the first run:

- Update `primaryUser.username` values in `hosts/`
- Go to `Settings > Privacy & Security > Full Disk Access` and allow Terminal

On a fresh Mac, run bootstrap once to install Nix and Homebrew:

```sh
git clone https://github.com/khuedoan/dotfiles
cd dotfiles
./scripts/bootstrap.py
```

Then apply the configuration from a new terminal in the repository:

```sh
NIX_CONFIG='extra-experimental-features = nix-command flakes' \
  nix develop -c just switch HOSTNAME
```

Replace `HOSTNAME` with the matching entry in `flake.nix`, then reboot.

### Other Linux distributions

While full system configuration only works on NixOS and macOS, other Linux
distributions can use [standalone home-manager](https://nix-community.github.io/home-manager/nix-flakes/standalone.html)
as well.

Bootstrap once with:

```sh
./scripts/bootstrap.py
```

Without systemd (e.g. in a container), it installs single-user Nix.

The host file is a home-manager module that imports the modules' `home.nix`
parts (see `hosts/botvm.nix`, the Grok Bot box). To add a machine:

- Create `hosts/${HOSTNAME}.nix`
- Add it to `homeHosts` in `flake.nix` with its `user` and `system`; this
  creates `homeConfigurations."USER@HOSTNAME"`, a flake check and a CI build

Then apply from a new shell in the repository:

```sh
nix develop -c just home HOSTNAME
```

`HOSTNAME` is a host (for the current user) or `USER@HOSTNAME`. Build and diff
against the current generation without switching:

```sh
just home-build HOSTNAME
```

## Usage

Enter the development shell from the repository root:

```sh
nix develop
```

Apply changes on an installed machine:

```sh
just
```

Update packages:

```sh
just update
```

Build a specific host without switching:

```sh
just build HOSTNAME
```

Generate an SSH key backed by TPM hardware:

```sh
just ssh-keygen
```

Clean up Nix store:

```sh
just clean
```

## Testing

Tests run in GitHub Actions workflows.

You can also test this locally in VMs:

NixOS:

1. Run `nh os build-vm . -H HOSTNAME --out-link ./result`.
2. Run the generated VM launcher under `./result/bin/`.

macOS:

1. Install [UTM](https://getutm.app)
2. Download [macOS IPSW recovery file](https://ipsw.me/product/Mac)
3. Create a macOS VM in UTM using the downloaded IPSW file
4. Run `xcode-select --install` in the new VM
5. (Optional) Clone the VM to a new one for easy rollback ([UTM doesn't support snapshot yet](https://github.com/utmapp/UTM/issues/2688)) <!-- TODO -->
6. Follow [the above steps](#macos)

## Performance

I always try to lazy load where possible.
This section attempts to demonstrate how snappy it is.

> - Last updated: December 7, 2023
> - Hardware: Ryzen 5 5600X, 32GB of RAM, running NixOS 23.11

Opening Zsh:

`time zsh -i -c exit` (47ms)

```
zsh -i -c exit  0.04s user 0.01s system 100% cpu 0.047 total
```

Opening Neovim with 14 plugins:

`time nvim --headless +qa` (47ms)

```
nvim --headless +qa  0.03s user 0.01s system 83% cpu 0.047 total
```

## Acknowledgements

- [LunarVim/LunarVim Neovim config](https://github.com/ChristianChiarulli/LunarVim)
- [LunarVim/nvim-basic-ide Neovim config](https://github.com/LunarVim/nvim-basic-ide)
- [siduck76/NvChad Neovim config](https://github.com/siduck76/NvChad)
- [nvim-lua/kickstart.nvim config](https://github.com/nvim-lua/kickstart.nvim)
- [mattydebie/bitwarden-rofi script](https://github.com/mattydebie/bitwarden-rofi)
- [LazyVim/LazyVim config and lazy loading](https://github.com/LazyVim/LazyVim)
- [Vim statusline without a plugin](https://shapeshed.com/vim-statuslines)
- [Microphone tuning guide by Paul W. Frields](https://fedoramagazine.org/tune-up-your-sound-with-pulseeffects-microphones), [EasyEffects preset by MateusRodCosta](https://gist.github.com/MateusRodCosta/a10225eb132cdcb97d7c458526f93085) and the [modified version by jtrv](https://github.com/jtrv/.cfg/blob/morpheus/.config/easyeffects/input/fifine_male_voice_noise_reduction.json)
- [Swap two containers in Sway](https://www.reddit.com/r/swaywm/comments/z6t24k/comment/iy6mqxs)
- [How core Git developers configure Git](https://blog.gitbutler.com/how-git-core-devs-configure-git)
- [The Git Commands I Run Before Reading Any Code](https://piechowski.io/post/git-commands-before-reading-code)
- [Setup nix, nix-darwin and home-manager from scratch on an M1 Macbook Pro](https://gist.github.com/jmatsushita/5c50ef14b4b96cb24ae5268dab613050)
- [herdr's agent detection](https://github.com/herdrdev/herdr/tree/master/src/detect)
