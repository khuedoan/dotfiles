platform := if os() == "macos" { "darwin" } else { "os" }

switch $host="":
    nh {{platform}} switch . ${host:+-H "$host"} --ask

build $host="":
    nh {{platform}} build . ${host:+-H "$host"} --out-link ./result

# Switch a standalone home-manager host (or user@host), without prompting for agents
home $host:
    case "$host" in *@*) ;; *) host="$(id -un)@$host" ;; esac; \
    nh home switch . -c "$host" -b hm-bak

home-build $host:
    case "$host" in *@*) ;; *) host="$(id -un)@$host" ;; esac; \
    nh home build . -c "$host" --out-link ./result

update:
    nix flake update

fmt:
    nix run nixpkgs#nixfmt-tree

check:
    nix flake check

# Use a small configuration on the live ISO because dependencies download to tmpfs.
install $host $disk:
    sudo disko-install \
        --write-efi-boot-entries \
        --flake ".#$host" \
        --disk main "$disk"

bootstrap:
    ./scripts/bootstrap.py

install-pxe:
    # TODO fix auto address detection in nixie
    sudo env "PATH=$PATH" "SSH_AUTH_SOCK=$SSH_AUTH_SOCK" nixie \
        --installer path:.#nixosConfigurations.installer \
        --flake path:. \
        --hosts hosts/hosts.json \
        --deployment-ssh-user khuedoan \
        --address 192.168.1.30

ssh-keygen:
    ssh-tpm-keygen

clean:
    nh clean user --keep-since 30d --no-gcroots
