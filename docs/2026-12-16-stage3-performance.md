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
