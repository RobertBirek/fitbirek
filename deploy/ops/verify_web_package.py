"""Compare the public FitBirek Web package with an extracted release candidate."""

import argparse
import hashlib
import json
import re
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from urllib.parse import unquote
from urllib.request import urlopen


def fetch(path):
    with urlopen('https://fit.birek.online/' + path, timeout=30) as response:
        if response.status != 200:
            raise ValueError(f'HTTP {response.status}: {path}')
        return response.read()


def verify(candidate, get):
    raw = (candidate / 'offline_package.json').read_bytes()
    manifest = json.loads(raw)
    key = manifest.pop('packageId')
    canonical = json.dumps(manifest, separators=(',', ':'), ensure_ascii=False).encode()
    if hashlib.sha256(canonical).hexdigest() != key:
        raise ValueError('candidate packageId mismatch')
    shell = manifest['shellId']
    if not re.fullmatch('[a-f0-9]{64}', shell):
        raise ValueError('invalid shellId')
    files = {f['path']: f for f in manifest['files']}
    required = {'index.html', 'version.json', 'main.dart.js', 'flutter_bootstrap.js'}
    if (len(files) != len(manifest['files']) or not required <= files.keys()
            or not set(manifest['core']) <= files.keys()
            or sum(f['bytes'] for f in files.values()) != manifest['totalBytes']):
        raise ValueError('candidate manifest mismatch')
    worker = (candidate / 'flutter_service_worker.js').read_bytes()
    if raw.strip() not in worker:
        raise ValueError('candidate worker mismatch')
    for path, data in [('offline_package.json', raw), ('flutter_service_worker.js', worker)]:
        if get(path) != data:
            raise ValueError(f'public mismatch: {path}')

    def check(path):
        # Manifest paths are already URI-encoded by generate_offline_package.dart.
        local = (candidate / unquote(path)).resolve()
        if not local.is_relative_to(candidate.resolve()) or path.startswith('/'):
            raise ValueError(f'invalid asset path: {path}')
        data = local.read_bytes()
        if len(data) != files[path]['bytes'] or hashlib.sha256(data).hexdigest() != files[path]['sha256']:
            raise ValueError(f'candidate mismatch: {path}')
        if get(path) != data:
            raise ValueError(f'public mismatch: {path}')

    with ThreadPoolExecutor(max_workers=4) as pool:
        list(pool.map(check, files))
    html = (candidate / 'index.html').read_text(encoding='utf-8')
    for path in ('main.dart.js', 'flutter_bootstrap.js'):
        url = f'{path}?fit-shell={shell}'
        if url not in html or get(url) != (candidate / path).read_bytes():
            raise ValueError(f'public shell mismatch: {url}')
    version = json.loads((candidate / 'version.json').read_bytes())
    return dict(packageId=key, files=len(files), totalBytes=manifest['totalBytes'],
                version=version['version'], build=version['build_number'])


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('candidate', type=Path, help='Extracted /usr/share/nginx/html')
    print(json.dumps(verify(parser.parse_args().candidate, fetch)))
