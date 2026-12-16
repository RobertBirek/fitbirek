# Web 1.27.0+48 — wydajność historii i wykresów

16 grudnia 2026, 17:43:16 UTC. `main` na GitHubie:
`1514846c914e9c4bbdcaa2bf8d07567d34abc62b`. Obraz z `9b6fe4a`:
różnica wyłącznie w dokumentacji i teście workerów poza obrazem.
[Pomiary i testy przed wydaniem](../2026-12-16-stage3-performance.md).

## Wdrożenie

- `config --quiet` z Push i Mentorem PASS. Kontrola obrazów 4/4 PASS:
  API/sender `sha256:31c9eefd55b35d4adfed27d175007ceddcfaa0899c3346d2b1fa018d0e3be331`,
  migrator `sha256:90923a80ad5aa1929bc36058d7816aadf0f7746528abbdd1f488cd0b173c1fdb`.
- Kopia `/docker/fit/data/backups/20261216T174237114226Z`, SHA-256 dumpa
  `d7744cbc0378550c118062a3f543c8b5735b3d342b112db9f2f50e3bda752ee1`.
  Usługa success/0, prawa 0700/0600, manifest, SHA źródła i ID zgodne.
  Izolowane odtworzenie PASS, invalid=0, baza `fit_restore` usunięta.
- Promowano `fit-web:candidate-1.27.0-48-9b6fe4a` po ID
  `sha256:79669d2a45c9d8ec6ba087afc1d57637b8fd276394769493992cfd86c5807c7f`.
  Compose `up -d --no-deps --no-build --wait --wait-timeout 180 web`.
  Działający ID zgodny, healthy, pozostałe 58 kontenerów zachowało ID.
  Bez migracji PostgreSQL. Alembic 0010, heartbeat sendera 2 s.
- HTTPS `https://fit.birek.online`: wersja 1.27.0+48, preload z `fit-shell`,
  worker, pakiet `8577aea2768348ec612f10822457be21ee0139315b6a550d18215fd667f60c16`,
  długości i SHA-256 508/508 zasobów, 48 638 239 B, CORE 31.
  `http-smoke.py` PASS z zapytaniem do bazy. Bez logowania i testu fizycznego telefonu.

## Wycofanie

Sprawdzić `fit-web:rollback-1.27.0-48-20261216T174138Z` (Web 1.26.0+46)
z ID `sha256:e435fba350a3cda4b47db1cc707abbee5ef41b0d25c410c365348201a2b0200f`.
Przywrócić tag `fit-web:production` z tego ID, przełączyć wyłącznie Web
jak wyżej i powtórzyć kontrole dla [pakietu 1.26.0](2026-12-16-sync-recovery-1.26.0-46.md).
Obie wersje obsługują Drift 16. Pozostawić indeks, IndexedDB i kolejkę.
