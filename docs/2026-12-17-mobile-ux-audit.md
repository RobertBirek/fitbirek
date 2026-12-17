# Etap IV — obsługa telefonu, 17 grudnia 2026

Punkt odniesienia: `3b1118a`, Web 1.27.0+48. Przegląd dotyczy wejścia
do aplikacji, pięciu zakładek, aktywnego treningu, przerwy i wykresów.

## Odtworzone problemy i poprawki

- **Ciężar i powtórzenia.** Parser obsługiwał przecinek, ale pole żądało
  klawiatury liczb całkowitych. Dla ciężaru w seriach i izometrii aplikacja
  prosi teraz o klawiaturę dziesiętną. W serii „Dalej” przenosi fokus do
  powtórzeń. Przy szerokości poniżej 280 px wewnątrz formularza lub większym
  tekście pola zajmują osobne wiersze.
- **Odczuwana intensywność.** Dla RPE 3 zmierzono kontrast etykiety 2,21:1
  w jasnym motywie i 4,39:1 w ciemnym. Kolor nadal oznacza intensywność
  na suwaku i tle, a liczba używa `onSurface`. Dla 3, 6 i 9 w obu motywach
  test wymaga co najmniej 4,5:1. Suwak przekazuje wartość „RPE: … na 10”.
- **Wykresy.** Na jasnej karcie kontrast dat dla wagi wynosił 2,43:1.
  Przy 320 px i tekście 200% daty nachodziły na siebie. Osie korzystają
  z `onSurfaceVariant`. Waga i wyniki mają wspólny, zawijany zakres dat
  poza wykresem. Dla jednego dnia pokazuje godziny, dla różnych lat
  pełne daty, na szerokim ekranie również datę pośrednią. Położenie
  punktów i historia tekstowa pozostają oparte na faktycznych pomiarach.

## Dowody i ograniczenia

- `test/app/main_shell_contrast_test.dart`: pięć zakładek reaguje na dotyk
  przy 320 px i tekście 200%. Testy opisów i minimalnych celów dotyku
  Flutter dla Androida i iOS przeszły w obu motywach.
- `test/features/workout/session_tracking_test.dart`: 320×640, tekst 200%,
  symulowane 280 px klawiatury, lewa strona, 12,5 kg × 8, wybór RPE,
  pojedynczy zapis w SQLite, przejście do timera i obsługa przerwy.
- `test/core/training_accessibility_test.dart` i `chart_time_axis_test.dart`:
  kontrast, semantyka, historia i odstępy czasu. Pełny przebieg Flutter
  Europe/Warsaw: 1869 PASS. Analiza i format bez uwag.
- Playwright, lokalny obraz 1.27.0+48: przy 320×640 i 390×844 rozpoznano
  pola E-mail i Hasło oraz przycisk logowania. Bez użycia konta produkcyjnego.
- Do wykonania na fizycznych urządzeniach: obsługa kciukiem, dostępność
  separatora dziesiętnego na klawiaturze systemowej, VoiceOver/TalkBack,
  wznowienie aktywnej sesji po zablokowaniu telefonu. Symulacja nie ocenia
  zasięgu dłoni ani działania natywnego czytnika.
