#!/usr/bin/env python3
"""Download all published database release assets into dbs/."""

import os
from pathlib import Path
import shutil
import tempfile
from urllib.request import urlopen

from github import Auth, Github


DESTINATION = Path(__file__).resolve().parent / "dbs"


def main():
    DESTINATION.mkdir(parents=True, exist_ok=True)
    token = os.environ.get("GITHUB_TOKEN")
    with Github(auth=Auth.Token(token) if token else None, per_page=100) as github:
        for release in github.get_repo("jzebedee/uscis").get_releases():
            for asset in release.get_assets():
                name = asset.name
                if not name.endswith(".db") or Path(name).name != name or "\\" in name:
                    continue
                destination = DESTINATION / name
                if destination.is_file() and destination.stat().st_size == asset.size:
                    continue
                print(f"Downloading {name}", flush=True)
                temporary = None
                try:
                    with urlopen(asset.browser_download_url) as source, tempfile.NamedTemporaryFile(dir=DESTINATION, delete=False) as target:
                        temporary = Path(target.name)
                        shutil.copyfileobj(source, target)
                    if temporary.stat().st_size != asset.size:
                        raise IOError(f"Incomplete download: {name}")
                    temporary.replace(destination)
                finally:
                    if temporary is not None:
                        temporary.unlink(missing_ok=True)


if __name__ == "__main__":
    main()
