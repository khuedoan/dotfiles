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


def install_nix(platform: str) -> None:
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
