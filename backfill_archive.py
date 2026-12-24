"""Upload missing historical snapshots to the archive service."""

import argparse
from datetime import date, timedelta
import json
import os
from pathlib import Path
from urllib.parse import urlencode, urlsplit
from urllib.request import HTTPRedirectHandler, Request, build_opener

from ingest_snapshots import snapshot_date


MAX_BYTES = 16 * 1024 * 1024


class NoRedirect(HTTPRedirectHandler):
    # Never forward credentials to a redirected host.
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


def backfill(root, url, token):
    files = {day: path for path in root.glob('*.db') if (day := snapshot_date(path))}
    if not files:
        raise ValueError(f'No dated snapshots in {root}')
    opener = build_opener(NoRedirect())

    def request(path, query, payload=None):
        headers = {'Authorization': f'Bearer {token}'}
        if payload is not None:
            headers['Content-Type'] = 'application/octet-stream'
        with opener.open(Request(f'{url}/{path}?{urlencode(query)}', data=payload, headers=headers), timeout=120) as response:
            return json.load(response)

    days = sorted(files)
    start, end = date.fromisoformat(days[0]), date.fromisoformat(days[-1])
    imported = 0
    while start <= end:
        stop = start + timedelta(days=min(89, (end - start).days))
        first, last = start.isoformat(), stop.isoformat()
        gaps = request('gaps', {'from': first, 'to': last}).get('gaps')
        if not isinstance(gaps, list) or not all(isinstance(day, str) and first <= day <= last for day in gaps):
            raise ValueError('Invalid archive gaps response')
        for day in sorted(set(gaps).intersection(files)):
            with files[day].open('rb') as snapshot:
                payload = snapshot.read(MAX_BYTES + 1)
            if len(payload) > MAX_BYTES:
                raise ValueError(f'{files[day]} exceeds the 16 MiB submission limit')
            result = request('db', {'date': day}, payload)
            if type(result.get('imported')) is not bool:
                raise ValueError(f'Invalid archive submission response for {day}')
            imported += result['imported']
            print(f'{day}: {"imported" if result["imported"] else "already present"}', flush=True)
        if stop == end:
            break
        start = stop + timedelta(days=1)
    return imported


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('directory', type=Path)
    args = parser.parse_args()
    url = os.environ.get('ARCHIVE_URL', '').rstrip('/')
    parsed = urlsplit(url)
    token = os.environ.get('ARCHIVE_API_TOKEN')
    if parsed.scheme != 'https' or not parsed.hostname or url != f'https://{parsed.netloc}' or parsed.username is not None:
        parser.error('Set ARCHIVE_URL to the archive service HTTPS base URL')
    if not token:
        parser.error('Set ARCHIVE_API_TOKEN')
    try:
        print(f'Imported {backfill(args.directory, url, token)} snapshot(s).')
    except (OSError, ValueError) as error:
        parser.exit(1, f'Backfill failed: {error}\n')


if __name__ == '__main__':
    main()
