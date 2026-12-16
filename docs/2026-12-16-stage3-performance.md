# Etap III — wydajność historii i trendów FitBirek

Punkt odniesienia: `59367a5` (kod klienta taki jak w `25858f6`, Web
1.26.0+46). Pomiary na serwerze, dane syntetyczne. Bez zmian produkcji.

## Historia i trendy

`flutter test tests/tools/history_benchmark.dart -r expanded` w obrazie
`fit-web:verification-1.26.0-46-25858f6`. Dla A zamontuj tylko `tests/tools`
w `/app/tests/tools`, dla B dodatkowo `lib` w `/app/lib`. Ten sam obraz,
Flutter 3.35.4, SQLite w pamięci, 1000 zakończonych treningów z poprawnym
planem pięciu ćwiczeń po dwie serie. Kolejność A/B/B/A, jedna rozgrzewka
i pięć prób w każdym procesie, mediana z dziesięciu prób na wariant.

| Pomiar | A | B |
|---|---:|---:|
| Odczyt i mapowanie 10 000 serii do trendów | 1244 ms | 678 ms |
| Montaż ekranu historii do `pumpAndSettle` | 348 ms | 307 ms |
| Szczyt RSS procesu do końca odczytów trendów (dwa przebiegi) | 405 / 420 MiB | 243 / 232 MiB |

To porównanie w testach Flutter debug. RSS obejmuje cały proces. Czas otwarcia
jest zmienny (A: 308–662 ms, B: 206–433 ms). Nie wyciągać z tego wniosków
o FPS, czasie na telefonie ani o pamięci samej aplikacji Web.

- `TrainingTrendRepository` pobiera tylko pola odczytywane przez `TrendRow`.
  Wcześniej każdy wiersz serii zawierał również cały opis prowadzenia sesji.
  Filtry, sortowanie i obserwacja obu tabel pozostają w zapytaniu.
- `WorkoutHomePage` tworzy karty historii i dekoduje prowadzenie na żądanie.
  Obserwuje identyfikator aktywnej sesji zamiast każdej zmiany treningu.
  Nadal wczytuje wszystkie sesje i filtruje zakończone w pamięci.
- Test zamknięcia ostatniego odbiorcy wykazał, że `allSessionsProvider`
  pozostawał w kontenerze. Po zmianie na `autoDispose` test przechodzi.
  Dostawcy serii i trendów mają już automatyczne zwalnianie. To nie jest
  dowód wykluczający inne wycieki. Wykresy wagi i wyników nadal sortują
  historię przy budowie; najpierw zmierzyć to na urządzeniu.

## SQLite — kolejny kandydat

`EXPLAIN QUERY PLAN` dla Drift 16: `outbox_dispatch` obsługuje wysyłkę,
historia sesji wymaga skanu i sortowania, a `sessionLiveSetsProvider`
skanuje `sets_log` dla każdej obserwowanej sesji. W kopii w pamięci
(Python, SQLite 3.45.1, 1000 sesji × 10 serii), 100 odczytów
`SELECT * FROM sets_log WHERE sesja_id=? AND deleted_at_utc IS NULL`
dla ID 10,20,…,1000, po rozgrzewce, mediana 10 prób:

- bez indeksu: 40,98 ms;
- `CREATE INDEX trial ON sets_log(sesja_id) WHERE deleted_at_utc IS NULL`:
  2,48 ms, wzrost o 26 stron po 4096 B.

Indeks tylko w eksperymencie. Przed zmianą Drift zmierzyć koszt zapisu i
otwarcia bazy Web, sprawdzić starą kartę, migrację i klienta awaryjnego.
Obecny wariant awaryjny obsługuje Drift 16, nie przyszły schemat 17.

## Start, PWA i środowisko

Pierwsza klatka `flutter-first-frame` dla wydanego Web z lokalnego serwera
HTTP, Chromium 148 headless, 390×844, pięć nowych kontekstów bez logowania:
5448, 4669, 3605, 4579, 3996 ms (mediana 4579 ms). To punkt odniesienia,
nie czas gotowości zalogowanego użytkownika. Osobno zmierzyć start po
aktualizacji PWA i powrót z tła. Kontroler offline anuluje timer przy
dezaktywacji; testy poprzedniego wydania opisuje
[raport](releases/2026-12-16-sync-recovery-1.26.0-46.md). Telefon fizyczny,
klatki i pełna synchronizacja na urządzeniu pozostają niezweryfikowane.

`release/1.26-drift16-fallback` potwierdzona na GitHubie: `c784dc5`.
Na dysku 63 GiB wolne (84% zajęte). Docker raportuje 17,47 GB możliwego
do odzyskania cache kompilacji i 32,91 GB obrazów; wskazania współdzielonych
warstw nie są gwarancją odzysku. Najpierw ocenić przestarzały cache,
zachować obrazy produkcyjne, weryfikacyjne, testowe i awaryjne. Nic nie usunięto
ze współdzielonego cache, obrazów ani wolumenów.

Weryfikacja zmian: 1861 testów Flutter w Europe/Warsaw, analiza bez uwag,
506 plików sprawdzonych formatowaniem. Benchmark uruchamiany osobno.

## Druga część — kandydat 1.27.0+48

Źródło aplikacji `9b6fe4a3eeb77732218d41af4caa822d0f4d38b4` na `perf/stage3-history`.
Kandydat z `git archive`, `fit-web:candidate-1.27.0-48-9b6fe4a`,
ID `sha256:79669d2a45c9d8ec6ba087afc1d57637b8fd276394769493992cfd86c5807c7f`.
Izolowany Nginx: zgodne wersja, worker, długości i SHA-256 508/508 zasobów,
48 638 239 B, CORE 31, pakiet `8577aea2768348ec612f10822457be21ee0139315b6a550d18215fd667f60c16`.

- `sets_live_session`: częściowy indeks bez zmiany `user_version`. Na SQLite
  3.45.1 w RAM mediana 10 prób po rozgrzewce: zbiorczy zapis 10 tys. serii
  14,61 → 15,89 ms, zbudowanie indeksu na tych danych 2,25 ms, ponowne
  `CREATE INDEX IF NOT EXISTS` 0,052 ms. Bez pomiaru kosztu IndexedDB.
  Stara baza 16 po ponownym otwarciu używa indeksu. Na dwóch kopiach
  pliku stworzonego w 1.27.0 wykonano `fallback_reopen_test.dart` z gałęzi
  awaryjnej: 1.26.0 i 1.26.1 zachowały snapshot, wysłały oryginalną
  operację do FakeSyncApi i obsłużyły ACK. Bez migracji backendu.
- Wykresy: min/max w przebiegu tworzącym punkty, bez drugiego sortowania
  wyników. Historia wagi: 5 najnowszych i po rozwinięciu do 10 starszych
  wpisów na stronę. Pełny zakres punktów pozostaje na wykresie.
- Chromium 148, lokalny HTTP, 390×844, nowe konteksty, A/B/B/A ×3 na
  identycznym wydanym pakiecie 1.26.0 z podmianą tylko HTML w pamięci:
  mediana czasu do pierwszej klatki 3512,5 → 3161,5 ms. Wariant B pobierał
  skrypt przez `preload` z dokładnym `fit-shell`, jeden transfer na stronę.
  Osobna próba faktycznego kandydata: 4514/4298/3811/3757/3944 ms, mediana
  3944 ms. Jeden reload offline po aktywacji workera: pierwsza klatka
  po 1501 ms. To nie jest pomiar logowania, urządzenia ani łącza mobilnego.
- Flutter Europe/Warsaw 1863 PASS, Docker UTC 1862 PASS i jeden pominięty,
  wykresy UTC 11 PASS. Analiza, format, wersja, pliki generowane, lock
  i Web SQLite zgodne. Node 32 PASS, generator offline PASS, Chromium
  2+7+3 PASS, Nginx 1 PASS. `test_legacy_to_custom_two_tabs` przekroczył
  limit 30 s przy pierwszej próbie; osobno i przy powtórzeniu pełnego
  zestawu aktualizacji PASS. Przyczyny timeoutu nie potwierdzono.
  Brak historycznego obrazu 1.14.0 uniemożliwił pierwszy start testu
  workerów; po wskazaniu obrazu kandydata przez `FIT_WEB_FIXTURE_IMAGE`
  wszystkie trzy testy przeszły. Zmiana fixture nie wchodzi do obrazu Web.
- Docker: usunięto po ID 29 nieużywanych, niewspółdzielonych wpisów
  BuildKit z październikowych kompilacji Flutter (łącznie ok. 4,05 GB
  według BuildKit). Obrazy produkcyjny i awaryjny zachowały swoje ID.
  Po kompilacji kandydata 64 GiB wolne. Bez usuwania obrazów i wolumenów.

Wydanie przygotowane lokalnie. Przed promocją wymagane standardowe kontrole
z `DEPLOY.md`. Nie testowano na fizycznym telefonie.
