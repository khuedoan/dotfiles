#!/usr/bin/env python3

import shutil
import subprocess
import sys
import tempfile
import urllib.request


def run_installer(url: str, shell: str, *args: str) -> None:
    with tempfile.NamedTemporaryFile() as script:
        with urllib.request.urlopen(url) as response:
            shutil.copyfileobj(response, script)
        script.flush()
        subprocess.run([shell, script.name, *args], check=True)


def main() -> None:
    platform = sys.platform
    if platform not in ("darwin", "linux"):
        raise SystemExit("Bootstrap requires macOS or Linux")

    if platform == "darwin":
        run_installer("https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh", "bash")
    run_installer("https://nixos.org/nix/install", "sh", "--daemon")


if __name__ == "__main__":
    main()
