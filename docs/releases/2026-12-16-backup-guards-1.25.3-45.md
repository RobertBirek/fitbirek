# Web 1.25.3+45 — ochrona importu kopii

16 grudnia 2026, start Web 07:14:55 UTC. Źródło na GitHub `main`:
`f57dd6a46f62f0a9a2c93ba1892501795ac55d4f`. Zmiany w imporcie opisuje
[kontrakt kopii](../modules/backup.md). Wydanie wyłącznie Web.

## Weryfikacja

Standardowy Dockerfile, `git archive`, generator wersji i analiza PASS.
Pierwszy przebieg: timeout `pumpAndSettle` w `active_session_recovery_test.dart:207`
dla `repeat=true`. Osobne testy recovery i protokołów w Europe/Warsaw
(w tym DST): 22 PASS. Ponowna pełna weryfikacja tego samego SHA: 1848 PASS,
1 pominięty DST w UTC. Format lib/test/tools: 500 plików bez zmian.
20 artefaktów generowanych, lock i Web SQLite łącznie zgodnych ze źródłem.
Backend: 694 PASS na etapie prac nad poprawką; kontrola obrazów 4/4 PASS.

- Verification `sha256:6be1789aea02bcf9bdd1c5f819ea16d1fcd2a51ecebee229650489047e5eb5b7`.
- Runtime `fit-web:candidate-1.25.3-45-f57dd6a`,
  `sha256:4db8dc3980c7b8fa276eb2c0f1c69a3edd22fe374c4970e0d3da928ede276323`.
- Package `4a43ca41460aa75165cdda4a098d4cb51ca3a05157a504e9a283d8f9e252a761`,
  `main.dart.js` SHA-256 `fb9c58eb2c042080fb72da838c33c07daae5e357f5061bcf2933c3a22ad79d30`.
- Izolowany Nginx i publiczny HTTPS: zgodne 508/508 plików, 48 614 340 bajtów,
  CORE 31, wersja i worker zgodne. `http-smoke.py` PASS, także MIME WASM
  mimo ostrzeżenia Nginx o zduplikowanym rozszerzeniu. Bez testu na telefonie.

## Backup i przełączenie

`/docker/fit/data/backups/20261216T071340280396Z`, SHA-256 dumpa
`db8dbe5fc5b4696ba941c17a2325ba93d95a008cb98263384bfc3f32ffaa8257`.
Sprawdzono uprawnienia, manifest, sumę i odtworzenie w `fit_restore`
(invalid=0, baza testowa usunięta). Compose z Push i Mentorem:
`config --quiet`, następnie `up -d --no-deps --no-build --wait --wait-timeout 180 web`.
Zgodne ID 98 pozostałych kontenerów; niezmienione starty API, sendera i PostgreSQL.
Heartbeat poniżej 90 s, Alembic 0010. Bez migracji produkcji.

Rollback Web: po sprawdzeniu ID poprzedniego obrazu
`fit-web:rollback-1.25.3-45-20261216T063301Z`
(`sha256:780ba53d67fc1b51f47e9ba2cca5647e07221d8335be0f398869e727661db29d`)
przywrócić tag `fit-web:production` i powtórzyć powyższe przełączenie samego Web.
Powrót usuwa zabezpieczenia importu. Nie czyścić IndexedDB ani kolejki.
