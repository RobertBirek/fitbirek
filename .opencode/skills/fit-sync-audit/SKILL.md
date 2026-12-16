---
name: fit-sync-audit
description: Użyj przy audycie synchronizacji FitBirek, utracie zmian offline, konfliktach profilu, duplikatach, migracjach Drift oraz ocenie integralności importu i odzyskiwania.
---

# Audyt synchronizacji FitBirek

Od katalogu repozytorium przeczytaj `AGENTS.md`, `docs/modules/sync.md`
i `docs/modules/backup.md`. Ustal badany SHA, typ encji i granicę awarii.
Pracuj na syntetycznych danych w izolowanej bazie. Audyt nie upoważnia do
czyszczenia kolejki, odblokowania profilu ani naprawiania danych użytkownika.

Prześledź zapis od transakcji Drift przez `lib/core/database/daos/sync_dao.dart`,
`lib/core/sync/` i `backend/app/sync/` do ACK, pull i ponownego otwarcia.
Porównaj stan przed awarią i po niej, nie tylko status w UI.

| Próba | Warunek zaliczenia |
|---|---|
| 10 000 niezależnych wpisów bez blokad | 100 paczek po 100, bez zgubionych ani powtórzonych ID. Osobno sprawdź ponad 100 wstrzymanych na początku i uszkodzony koniec. |
| Rodzic i serie, utrata ACK, ponowna edycja | Rodzic pierwszy, najwyżej jedna operacja encji w paczce. `attempted` zachowuje ID i bajty, następca przeżywa ACK. |
| Zapis podczas pull, powrót sieci w trakcie błędu | Dodatkowy przebieg bez równoległej wysyłki. Bez sieci 15/30/60/120/300 s, ręczne ponowienie omija zwłokę, sukces ją zeruje. |
| Druga karta blokuje profil po otwarciu dialogu | W transakcji ponownie sprawdź konto, powiązanie i `SyncQuarantine.heldKeys()` przed zmianą outboxa. Dodatkowa blokada pozostawia operacje nienaruszone. |
| A→B→A, wylogowanie lub cofnięcie dostępu | Samo ID konta nie wystarcza. Sprawdź generację, trwałe uprawnienia, brak udostępnienia starych bajtów i brak zapisu. |
| Import, cofnięcie kilka razy, restart | Jedna lokalna kopia na konto, bez zagnieżdżania `syncRecovery`. Sprawdź także błędny plik, aktywny szkic, nieaktualną kopię i brak miejsca: dane, poprzedni punkt i kolejka pozostają spójne. |
| Migracja i stara karta | Sprawdź zachowanie `attempted`, kursora i blokad po otwarciu starszej bazy. Starszy klient ma odmówić zapisu do nowszego schematu. |

```sh
flutter test test/core/sync_recovery_test.dart test/core/sync_service_test.dart test/core/sync_persistence_test.dart test/core/profile_collection_quarantine_test.dart
flutter test test/core/database test/features/settings/settings_backup_authority_test.dart test/features/settings/backup_snapshot_test.dart
```

Przy kontrakcie serwera uruchom z `backend/`:
`.venv/bin/python -m pytest -q tests/test_sync.py` (Docker, Testcontainers).
Nie zakładaj, że wymienione testy pokrywają każdy wariant. Podaj dla każdego
problemu: wpływ, plik i linię, reprodukcję, oczekiwany i rzeczywisty wynik,
zalecenie oraz luki w dowodach. Nie publikuj payloadów ani identyfikatorów kont.
