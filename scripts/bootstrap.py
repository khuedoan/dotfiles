#!/usr/bin/env python3

import os
import shutil
import subprocess
import sys
import tempfile
import urllib.request
from pathlib import Path

NIX_INSTALLER = "https://nixos.org/nix/install"


def run_installer(url: str, shell: str, *args: str) -> None:
    with tempfile.NamedTemporaryFile() as script:
        with urllib.request.urlopen(url) as response:
            shutil.copyfileobj(response, script)
        script.flush()
        subprocess.run([shell, script.name, *args], check=True)


def nix_installed() -> bool:
    return shutil.which("nix") is not None or any(
        Path(profile, "bin/nix").exists()
        for profile in (Path.home() / ".nix-profile", "/nix/var/nix/profiles/default")
    )


def install_installer_deps() -> None:
    # The Nix installer needs curl and xz, which minimal images often lack
    missing = [tool for tool in ("curl", "xz") if shutil.which(tool) is None]
    if not missing:
        return
    if shutil.which("apt-get"):
        packages = ["xz-utils" if tool == "xz" else tool for tool in missing]
        subprocess.run(["sudo", "apt-get", "update", "-qq"], check=True)
        subprocess.run(
            ["sudo", "env", "DEBIAN_FRONTEND=noninteractive", "apt-get", "install", "-y", "-qq", *packages],
            check=True,
        )
    elif shutil.which("dnf"):
        subprocess.run(["sudo", "dnf", "install", "-y", *missing], check=True)
    else:
        raise SystemExit(f"Install {' '.join(missing)} first")


def install_nix(platform: str) -> None:
    if platform == "linux":
        install_installer_deps()
    if platform == "linux" and not Path("/run/systemd/system").is_dir():
        # No init system to supervise the daemon (e.g. a container)
        if not Path("/nix").exists():
            subprocess.run(
                ["sudo", "install", "-d", "-m", "0755", "-o", str(os.getuid()), "-g", str(os.getgid()), "/nix"],
                check=True,
            )
        run_installer(NIX_INSTALLER, "sh", "--no-daemon", "--yes")
    else:
        run_installer(NIX_INSTALLER, "sh", "--daemon")


def enable_flakes() -> None:
    conf = Path.home() / ".config/nix/nix.conf"
    if conf.exists() and "flakes" in conf.read_text():
        return
    conf.parent.mkdir(parents=True, exist_ok=True)
    with conf.open("a") as f:
        f.write("experimental-features = nix-command flakes\n")


def main() -> None:
    platform = sys.platform
    if platform not in ("darwin", "linux"):
        raise SystemExit("Bootstrap requires macOS or Linux")

    if platform == "darwin":
        run_installer("https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh", "bash")
    if not nix_installed():
        install_nix(platform)
    if platform == "linux":
        enable_flakes()


if __name__ == "__main__":
    main()
