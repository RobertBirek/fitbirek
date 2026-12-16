---
name: fit-qa
description: Użyj do regresji FitBirek przed wydaniem, pomiarów wydajności, kontroli PWA offline, aktualizacji workera i testów mobilnych lub dostępności.
---

# Weryfikacja FitBirek

Z katalogu repozytorium przeczytaj `AGENTS.md`, właściwy przewodnik
`docs/modules/` i `fit-flutter-workflow`. Ustal SHA, zakres oraz środowisko.
Zacznij od testu zmienionego modułu. Dla pełnej regresji wykonaj poniższe grupy.

## Klient i serwer

Flutter 3.35.4, Dart 3.9.2. Przy braku SDK użyj obrazu weryfikacyjnego
z aktualnym źródłem i zgodnym lockiem. Sprawdź wersję przed budową.

```sh
dart tools/generate_app_version.dart --check
dart format --output=none --set-exit-if-changed lib test tools
flutter analyze
TZ=Europe/Warsaw flutter test -r expanded
TZ=UTC flutter test test/core/chart_time_axis_test.dart
docker build --target verification -f deploy/docker/web.Dockerfile -t fit-web:verified .
```

Porównaj wygenerowane pliki z SHA w izolowanym katalogu, w tym Drift,
Freezed, JSON oraz zgodność Web SQLite z `pubspec.lock`. Z `backend/` uruchom
`.venv/bin/python -m pytest -q` (Python 3.12, Docker i PostgreSQL 16 przez
Testcontainers; przygotowanie środowiska: `make test-health`).

## PWA

Sprawdź wymagania w `docs/modules/offline-package.md`. Użyj lokalnego
Playwright/Chromium, loopback i izolowanego Nginx.

```sh
node --test tests/tools/offline_worker_test.cjs tests/tools/offline_client_test.cjs
dart tests/tools/generate_offline_package_test.dart
python3 tests/tools/offline_browser_test.py
python3 tests/tools/offline_update_browser_test.py
python3 tests/tools/offline_workers_browser_test.py
python3 tests/tools/offline_nginx_test.py
```

Sprawdź zimny start bez sieci, utratę cache, aktualizację z otwartą starą
kartą i zapis offline → restart → powrót sieci → pojedynczy wynik.
Przy zmianach kolejki lub odzyskiwania użyj `fit-sync-audit`.

## Wydajność i urządzenia

- Porównaj bazowy i badany SHA na tym samym urządzeniu, danych i trybie
  profile/release. Zapisz liczbę prób, medianę czasu startu, czas pierwszej
  paczki i opróżnienia kolejki 10 tys. zmian, szczyt pamięci i zgubione klatki.
  Test poprawności paczek nie jest pomiarem czasu interfejsu.
- Na urządzeniach testowych sprawdź osobno Android i iOS, PWA i aplikację
  natywną według zakresu. Zanotuj model, system, przeglądarkę, start po
  ubiciu procesu, pracę offline, powrót z tła, skalę tekstu 200%,
  TalkBack lub VoiceOver i obsługę przycisków bez obcięcia tekstu.
- Raportuj grupami: środowisko, polecenie lub scenariusz, PASS/FAIL/
  NIEZWERYFIKOWANE, liczby zaliczonych i pominiętych, pierwszy błąd oraz
  wynik powtórki. Bez urządzenia oznacz test fizyczny NIEZWERYFIKOWANE.
  Zielony Flutter nie rozstrzyga wyników PWA ani telefonu.
