.POSIX:
.PHONY: default build switch diff update fmt check install install-pxe home home-diff ssh-keygen clean

default: diff switch

build:
	./scripts/rebuild.py build --flake '.#$(host)'

diff: build
	nix run nixpkgs#dix -- \
		--verbose \
		/nix/var/nix/profiles/system ./result

switch:
	sudo ./scripts/rebuild.py switch --flake '.#$(host)'

update:
	nix flake update

fmt:
	nix run nixpkgs#nixfmt-tree

check:
	nix flake check

install:
	# This consumes significant memory on the live USB because dependencies are
	# downloaded to tmpfs. The configuration must be small, or the machine must
	# have a lot of RAM.
	sudo disko-install \
		--write-efi-boot-entries \
		--flake '.#$(host)' \
		--disk main '$(disk)'

install-pxe:
	# TODO fix auto address detection in nixie
	sudo env "PATH=$$PATH" "SSH_AUTH_SOCK=$$SSH_AUTH_SOCK" nixie \
		--installer path:.#nixosConfigurations.installer \
		--flake path:. \
		--hosts hosts/hosts.json \
		--deployment-ssh-user khuedoan \
		--address 192.168.1.30

# Standalone home-manager hosts: HOST=<host> (for $USER) or HOST=<user>@<host>
home:
	./scripts/bootstrap-home.sh '$(HOST)'

home-diff:
	attr='$(HOST)'; case "$$attr" in *@*) ;; *) attr="$$(id -un)@$$attr" ;; esac; \
	nix run --inputs-from . home-manager -- build \
		--flake ".#$$attr" \
		--option accept-flake-config true
	nix run nixpkgs#dix -- \
		--verbose \
		$${XDG_STATE_HOME:-$$HOME/.local/state}/nix/profiles/home-manager ./result

ssh-keygen:
	ssh-tpm-keygen

clean:
	nix-collect-garbage --delete-old --log-format bar
