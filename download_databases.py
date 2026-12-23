#!/usr/bin/env python3
"""Download all published database release assets into dbs/."""

from datetime import date
import os
from pathlib import Path
import shutil
import sys
import tempfile
from urllib.request import urlopen

from github import Auth, Github


DESTINATION = Path(__file__).resolve().parent / "dbs"


def main():
    DESTINATION.mkdir(parents=True, exist_ok=True)
    token = os.environ.get("GITHUB_TOKEN")
    print("Listing GitHub releases...", flush=True)
    with Github(auth=Auth.Token(token) if token else None, per_page=100, retry=None, timeout=30) as github:
        for release in github.get_repo("jzebedee/uscis").get_releases():
            try:
                release_date = date.fromisoformat(release.tag_name)
            except ValueError:
                release_date = None
            if (release_date is not None and release_date.isoformat() == release.tag_name
                    and (DESTINATION / f"{release.tag_name}.db").is_file()):
                continue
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
                    with urlopen(asset.browser_download_url, timeout=30) as source, tempfile.NamedTemporaryFile(dir=DESTINATION, delete=False) as target:
                        temporary = Path(target.name)
                        shutil.copyfileobj(source, target)
                    if temporary.stat().st_size != asset.size:
                        raise IOError(f"Incomplete download: {name}")
                    temporary.replace(destination)
                finally:
                    if temporary is not None:
                        temporary.unlink(missing_ok=True)


if __name__ == "__main__":
    try:
        main()
    except Exception as error:
        print(f"Download failed: {error}", file=sys.stderr, flush=True)
        if "rate limit" in str(error).lower():
            print("Set GITHUB_TOKEN to increase the GitHub API rate limit and try again.", file=sys.stderr)
        sys.exit(1)
