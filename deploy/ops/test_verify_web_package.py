import hashlib
import json
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from urllib.parse import quote

from verify_web_package import verify


class PackageTest(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.query = '?fit-shell=' + 'a' * 64
        self.public = {
            'index.html': (f'<link href="main.dart.js{self.query}">'
                           f'<script src="flutter_bootstrap.js{self.query}"></script>').encode(),
            'main.dart.js': b'new',
            'flutter_bootstrap.js': b'loader',
            'version.json': b'{"version":"1.28.0","build_number":"49"}',
            'photo 1.webp': b'photo',
        }
        files = [dict(path=quote(p), bytes=len(b), sha256=hashlib.sha256(b).hexdigest())
                 for p, b in self.public.items()]
        content = dict(protocolVersion=1, shellId='a' * 64, files=files,
                       core=['index.html'], totalBytes=sum(map(len, self.public.values())))
        key = hashlib.sha256(json.dumps(content, separators=(',', ':')).encode()).hexdigest()
        manifest = json.dumps(dict(packageId=key, **content), separators=(',', ':')).encode()
        self.public['offline_package.json'] = manifest
        self.public['flutter_service_worker.js'] = b'const manifest=' + manifest
        for path, data in self.public.items():
            (self.root / path).write_bytes(data)
        self.public['photo%201.webp'] = self.public.pop('photo 1.webp')
        for path in ('main.dart.js', 'flutter_bootstrap.js'):
            self.public[path + self.query] = self.public[path]

    def test_encoded_path_and_real_query(self):
        self.assertEqual(verify(self.root, self.public.__getitem__)['files'], 5)

    def test_stale_responses_even_with_http_200(self):
        for path in self.public:
            with self.subTest(path=path):
                stale = {**self.public, path: b'old'}
                with self.assertRaisesRegex(ValueError, 'mismatch'):
                    verify(self.root, stale.__getitem__)
