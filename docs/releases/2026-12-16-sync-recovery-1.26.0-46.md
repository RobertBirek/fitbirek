# Web 1.26.0+46 — synchronizacja i odzyskiwanie

16 grudnia 2026, start Web **12:08:16 UTC**. Na https://fit.birek.online
potwierdzono ID kandydata w kontenerze, publiczną wersję, manifest, worker,
508/508 długości i SHA-256 (48 636 505 B), CORE 31 oraz `http-smoke.py`
z zapytaniem do bazy. Heartbeat sendera 1 s, Alembic 0010. Zmieniono tylko
`fit-web-1`; pozostałe 57 kontenerów zachowało ID.

Backup `/docker/fit/data/backups/20261216T120720792401Z`, SHA-256 dumpa
`d814795fa74a7b3b6c2ef2e5659c7a923fbb181c57b859b75d9f577eda779a20`.
Usługa success/0, prawa 0700/0600, manifest i stare obrazy zgodne.
`git_dirty=true` dotyczyło wyłącznie nieśledzonego szkicu tego raportu.
Odtworzenie w `fit_restore` PASS, invalid=0, baza próbna usunięta.
Compose z Push i Mentorem: `config --quiet`, następnie
`up -d --no-deps --no-build --wait --wait-timeout 180 web`.

## Przygotowanie obrazów

Źródła z `git archive`. Obrazy lokalne z `deploy/docker/web.Dockerfile`.
Zmiana tylko Web: Drift 15 → 16, format kopii 4, bez zmiany Alembic.

| | Kandydat | Awaryjny dla regresji synchronizacji |
|---|---|---|
| Git | `25858f6a0f2530c1cc65c583e70927dbbf8a22ca` na `origin/main` | `c784dc53f8ae3e59ff0dfde9d0eef893a3e04f87` na lokalnej `release/1.26-drift16-fallback` |
| Tag | `fit-web:candidate-1.26.0-46-25858f6` | `fit-web:fallback-1.26.1-47-c784dc5` |
| ID | `sha256:e435fba350a3cda4b47db1cc707abbee5ef41b0d25c410c365348201a2b0200f` | `sha256:f70c24c31c7054307610341ef25825cb1907f9da0bd4ed33da0a7c383fe41e82` |
| Pakiet | `85241c29aa773113b3e51fd479e25b3649aed9a75d05f4a9cd9df7a562cda824` | `4bebdad1951d932c70edccb03d5f670627f039164ea87037835bce1184b7907c` |
| Izolowany Nginx | 508/508, 48 636 505 B | 508/508, 48 623 717 B |
| Flutter UTC | 1859 PASS, 1 pominięty | 1852 PASS, 1 pominięty |

Oba: analiza, generator wersji, porównanie kodu generowanego, locka i Web SQLite,
SHA-256 i długości zasobów, wersja, CORE 31 oraz manifest workera zgodne.
Pierwszą weryfikację awaryjną przerwał restart po 953 testach; nowy przebieg ukończony.
Kandydat: Europe/Warsaw 1860 PASS, wykresy UTC 10 PASS, format 505 bez zmian,
backend 694 PASS, Node 32 PASS, generator offline PASS, Chromium 2+7+3 PASS
i Nginx 1 PASS. Fixture Nginx wymagała umask 022 zamiast 077, a kompilacja
próby Drift wymagała package_config.json z obrazu weryfikacyjnego.

Kontrola API/migratora 4/4 PASS dla:
`sha256:31c9eefd55b35d4adfed27d175007ceddcfaa0899c3346d2b1fa018d0e3be331`,
`sha256:90923a80ad5aa1929bc36058d7816aadf0f7746528abbdd1f488cd0b173c1fdb`.

## Granice wycofania

Test `test/core/fallback_reopen_test.dart` z gałęzi awaryjnej: klient 1.26.0
zapisał plik SQLite ze snapshotem i operacją attempted po utracie sieci.
Klient 1.26.1 otworzył kopię pliku, wysłał niezmienioną operację do FakeSyncApi
i obsłużył ACK. Kolejka 1 → 0, identyczny snapshot, integralność OK i schemat 16.
To próba na SQLite, nie aktualizacja PWA na fizycznym telefonie.

W razie regresji synchronizacji sprawdzić ID awaryjne, promować wyłącznie
Web zgodnie z `DEPLOY.md`, zweryfikować nowy pakiet publicznie i odświeżyć karty.
Wariant awaryjny używa synchronizacji z 1.25.3, zachowuje migrację i import
z 1.26.0. Nie naprawia regresji tych dwóch elementów. Nie wracać do klienta
Drift 15, nie usuwać IndexedDB. Po użyciu wariantu uwzględnić zajęty numer +47.

Nie sprawdzono fizycznych urządzeń, wydajności interfejsu ani pełnego cyklu
PWA z rzeczywistym kontem.
