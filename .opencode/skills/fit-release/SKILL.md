---
name: fit-release
description: Użyj przy przygotowaniu wydania FitBirek, wdrożeniu na produkcję, wznowieniu przerwanego wdrożenia lub ocenie rollbacku Web, API i migracji.
---

# Wydanie FitBirek

Ścieżki i polecenia licz od katalogu repozytorium. Przeczytaj `AGENTS.md`,
`DEPLOY.md` (Updates, Backups and restoration, Verification), ostatni raport
w `docs/releases/` i `fit-ops-workflow`. Historyczne tagi i liczby plików
nie są kryteriami bieżącego wydania.

## Przygotowanie

1. Ustal zakres: przygotowanie, publikacja Git czy wdrożenie. Samo przygotowanie
   kończy się raportem gotowości. Przy wznowieniu porównaj faktyczne ID obrazów,
   rewizję bazy i ostatni potwierdzony krok przed powtórzeniem operacji.
2. Sprawdź `git status -sb`, SHA źródła i zdalny `main`. Buduj z czystego
   eksportu wybranego SHA. Sprawdź `pubspec.yaml`, changelog i
   `dart tools/generate_app_version.dart --check`. Jeśli wersja jest już nadana,
   nie podbijaj jej ponownie. Wykonaj `fit-qa` dla tego źródła.
3. Rozdziel Drift, format kopii i Alembic. Dla zmian danych zastosuj
   `fit-sync-audit`. **Drift 15 nie otworzy bazy 16.** Przed przełączeniem
   wymagaj przetestowanego klienta awaryjnego zgodnego z nowym schematem.
   Sam stary tag nie wystarcza. Zachowaj IndexedDB, kolejkę i `user_version`.
4. Buduj Web z `deploy/docker/web.Dockerfile`, kolejno cele `verification`
   i `runtime` z unikalnymi tagami. Sprawdź zawartość izolowanego runtime,
   wersję, worker, identyfikator pakietu oraz długość i SHA-256 każdego zasobu.
   Dla pary API/migrator wykonaj `deploy/ops/check-backend-images.py`
   według `DEPLOY.md` (także dla obecnych obrazów przy wydaniu tylko Web).
   Zapisz cztery PASS i niezmienne ID. Zmiana ID unieważnia wynik.

## Tylko przy zleconym wdrożeniu

1. Zachowaj ID i unikalne tagi wycofania. Zweryfikuj aktywne pliki Compose
   w `/docker/fit` wraz z nakładkami przez `config --quiet`. Nie wypisuj sekretów.
2. Przed zmianą tagów produkcyjnych uruchom `systemctl start fit-backup.service`.
   Potwierdź świeży katalog, Result=success, ExecMainStatus=0, prawa, manifest
   ze starymi ID i SHA-256 dumpa. Wykonaj `bash deploy/ops/restore-verify.sh
   <katalog-kopii>` z właściwym migratorem zgodnie z `DEPLOY.md`. Wymagaj
   udanego izolowanego odtworzenia i usunięcia bazy próbnej. Błąd zatrzymuje wydanie.
3. Promuj tylko sprawdzone ID. Dla zmian serwera zachowaj kolejność z `DEPLOY.md`:
   migracja pod `flock`, rewizja, API i sender, zdrowie i świeży heartbeat, Web.
   Przy samym Web sprawdź zależności i przełącz tylko `web` przez Compose
   `up -d --no-deps --no-build --wait --wait-timeout 180 web`.
4. Porównaj działające ID i starty usług. Uruchom `python3 deploy/ops/http-smoke.py`,
   powtórz publicznie kontrolę pakietu względem kandydata i sprawdź heartbeat.
   HTTP 200 nie dowodzi zgodności. Nie wykonuj zapisującego smoke na kontach produkcyjnych.
5. Przy błędzie przerwij promocję, wskaż ostatni dobry krok i zgodną ścieżkę
   naprawy. Nie przywracaj automatycznie dumpa. Zapisz w `docs/releases/`
   czas UTC, SHA, wersję, ID, kopię i próbę odtworzenia, kontrole, braki i rollback.
