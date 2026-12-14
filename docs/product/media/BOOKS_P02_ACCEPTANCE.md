# BOOK-P02f — procedura akceptacji skanera książek

13.12.2026. **Przygotowanie, nie wykonana akceptacja DEV.** Historycznie flagi były false; od 14.12.2026 domyślne wartości to true. Przed scenariuszem A01 ustaw jawnie false po obu stronach. Nie uruchamiać na bibliotece użytkownika ani produkcji. Zgodnie z decyzją §13 BOOKS_SPEC dalsza implementacja P03 nie czeka na naprawę historycznego CI. Test środowiskowy wymaga osobnej zgody i zaliczenia wymaganej bramki jednostkowej.

## 1. Dowody i ograniczenia

- Źródłowy audyt 25/25 punktów: Media (12) — preflight manual/daily/recovery, gate DB/root/attempt, ingest, liczniki DONE, FK/move, ochrona stale cleanup, wspólny opt-in, schema i capability; Node/Web/Infra (13) — flagi, jawna wersja, autoryzacja przed root, odmowa legacy, traversal, cache, parser subprocess, worker przed Spring, oba widoki i cache wersji, compose.
- Wyizolowano faktyczną funkcję attachBookScanCapability z app.js i wykonano 6/6 przypadków z atrapami DOM/API: DISABLED, READY, zła wersja, offline, wyjątek API i brak pól. Nie jest to Playwright ani test przeglądarkowy.
- Generator syntetyczny wykonany w lokalnym kontenerze: 8/8 SHA-256 i rozmiarów zgodnych z manifestem, CRC ZIP i EPUB poprawne, istniejący katalog odrzucony. Bez uruchamiania Alice; PDF/EPUB nie były w tym kroku parsowane przez Node.
- Raport CI 2026-12-13 15:51:28 UTC: Media 1474 c86415c SUCCESS 274/274, Node 1475 8ebd689 FAILED (maven_home_permission_denied, docker_daemon_unavailable), Web 1477 78b9b17 RUNNING, Infra 1476 bccc44b RUNNING. Zaległe CI naprawiane w P12.
- Nie ma dowodu wykonania migracji na PostgreSQL, rzeczywistej negocjacji RabbitMQ ani pracy parsera w fat JAR Windows/Linux. Statyczne asercje nie potwierdzają poprawności runtime.

## 2. Przygotowanie izolowanego DEV

1. Zweryfikować dokładne SHA komponentów, CI i backup bazy DEV. Użyć osobnego testowego Node i odrębnej bazy/vhost od produkcji; brak rzeczywistych źródeł BOOK na testowym środowisku. Przed aktywacją wykonać kontrolę skanów oczekujących i automatycznych. Nie aktywować flag globalnie, jeśli istnieją inne biblioteki BOOK. Pozostawić harmonogram dobowy wyłączony na czas prób ręcznych.
2. Utworzyć nowy katalog syntetyczny (Python 3, biblioteka standardowa; rodzic musi istnieć). Polecenia wykonać z katalogu repozytorium Infra. Manifest zapisać POZA biblioteką:

   Windows PowerShell:
   ```powershell
   python .\scripts\create-book-fixtures.py C:\tmp\alice-book-p02-fixture | Out-File C:\tmp\alice-book-p02-manifest.json -Encoding utf8
   ```

   Linux:
   ```bash
   python3 scripts/create-book-fixtures.py /tmp/alice-book-p02-fixture > /tmp/alice-book-p02-manifest.json
   ```

   Skrypt odmawia pracy w istniejącym katalogu, nie pobiera plików, nie łączy się z Alice i nie wykonuje skanowania. 10 plików na dysku, z czego 8 do indeksowania; ignore.exe to nie wykonywalny tekst, .hidden poza zakresem. Manifest zawiera rozmiar, hash i rolę oczekiwanych wpisów.
3. Dodać wyłącznie dokładny testowy root do media.roots i zarejestrować bibliotekę BOOK w Źródłach. Ustawić obie flagi jawnie na false; sprawdzić DISABLED, brak jobu po próbie POST. Potem — dopiero po zgodzie na test — włączyć na DEV ALICE_MEDIA_BOOK_SCAN_ENABLED=true po stronie Media oraz alice.media.book-scan-enabled: true w konfiguracji tego Node. Restart tylko komponentów DEV. Sprawdzić gotowość, nie uruchamiać skanowania innych bibliotek.

## 3. Scenariusze akceptacyjne (wszystkie NIE WYKONANO)

| ID | Próba | Oczekiwany wynik |
|---|---|---|
| A01 | Obie flagi false; Media on/Node off; brak Node; starszy Node | DISABLED/NOT_READY/UNAVAILABLE/UNSUPPORTED odpowiednio; brak skutecznego skanu |
| A02 | Obie flagi on i zgodna wersja; ręczny skan | COMPLETED, 8 indexed, 0 skipped, 8 hashy zgodnych z manifestem; 0 automatycznych publikacji |
| A03 | PDF i EPUB metadata, book.json | Oddzielne niezatwierdzone źródła, tytuł Alice fixture, ISBN 9780132350884; PDF_INFO, EPUB_OPF, BOOK_JSON; TXT tylko FILENAME |
| A04 | Uszkodzony PDF | Hash zachowany, PARSE_ERROR, sugestia nazwy, brak utraty indeksu; brak wykonywania HTML/EXE |
| A05 | Powtórzenie skanu i modyfikacja TXT | UUID niezmienione; powtórzenie 8 unchanged; zmodyfikowany plik ma nowy hash; aktualna migawka związana z hashem |
| A06 | Przemianowanie jedynego PDF w katalogu | Stary UUID i relacja zachowane; jedna kopia; świeża ścieżka; brak zmian fizycznych poza ręcznym rename |
| A07 | Dwie kopie PDF i niejednoznaczne przeniesienie | Oddzielne tożsamości, bez automatycznego scalenia; relacje zachowane |
| A08 | Dowiązanie poza root, niedostępny katalog, błędna ścieżka | Skipped lub FAILED; żadnych danych poza root; brak masowego unavailable |
| A09 | Anulowanie, utrata Node, wznowienie | CANCELLED/INTERRUPTED, stare próby ignorowane; wznowiony skan nie oznacza brakujących plików |
| A10 | Powtórzony BATCH, niezgodny DONE, zła wersja i root | Brak cofnięcia checkpointu; brak fałszywego sukcesu i zmiany dostępności; tylko kontrolowane testy w izolowanym vhost |
| A11 | Przekroczony limit, timeout/OOM parsera | Proces potomny kończy się, główny Node pozostaje aktywny; fallback metadanych i hash. Weryfikacja rzeczywistego fat JAR Windows i Linux |
| A12 | Harmonogram dobowy i recovery w kontrolowanym DEV | Zgodny Node, brak podwójnego aktywnego jobu, retry tylko gdy gotowy; inne typy bez regresji |
| A13 | Stale cleanup i wyłączenie flag | Brak usunięcia BOOK przez legacy cleanup; nowe skany zablokowane; anulowanie aktywnych przed wyłączeniem |

A06 z relacją publikacji wykonać przy użyciu kontrolowanej testowej relacji (po P03 lub w osobnej zatwierdzonej próbie DB). Nie modyfikować danych rzeczywistych. A11 wymaga dodatkowego testu kontrolowanego limitu; generator podstawowy nie zawiera bomb dekompresyjnych ani plików szkodliwych.

## 4. Dowody SQL (read-only, po podstawieniu UUID testowej biblioteki)

```sql
SELECT id,status,attempt,resumed,files_indexed,files_skipped,files_added,
       files_updated,files_unchanged,files_missing,error_message
FROM media_scan_job
WHERE library_id = '<TEST_UUID>'::uuid ORDER BY created_at DESC LIMIT 10;

SELECT f.id,f.relative_path,f.sha256,f.available,
       b.format,b.role_hint,b.metadata->>'status' AS metadata_status,
       b.sha256=f.sha256 AS snapshot_matches
FROM media_file f LEFT JOIN book_file_scan_metadata b ON b.file_id=f.id
WHERE f.library_id = '<TEST_UUID>'::uuid ORDER BY f.relative_path;
```

Zapisać ID jobów, SHA komponentów, liczby i wynik każdego przypadku, bez sekretów lub realnych danych użytkownika. Do weryfikacji A06 porównać UUID przed/po i relacje. P02f nie wprowadza zmian do bazy.

## 5. Zatrzymanie/rollback

Anulować wyłącznie aktywne joby testowej biblioteki z istniejącej historii; poczekać na potwierdzenie zatrzymania Node, wyłączyć obie flagi i przywrócić konfigurację DEV. Zachować addytywny schemat i dowody; nie wykonywać DROP tabel ani masowego DELETE. Testowy root usunąć ręcznie dopiero po potwierdzeniu, że jest to wyłącznie katalog syntetyczny, a nie rzeczywista biblioteka. Przy błędach runtime zachować flagi false i odnotować blokadę aktywacji.

## 6. Status i kolejność

P02f — audyt źródłowy i przygotowanie akceptacji zakończone. Akceptacja runtime nadal oczekuje. P03 może rozpocząć się w kodzie bez włączania BOOK scan; dane demonstracyjne nie mogą zostać zaimportowane do właściwego katalogu. P12: pełne CI i testy DEV pozostają wymagane. Decyzją użytkownika z 14.12.2026 usunięto obowiązkowy opt-in (domyślnie true), bez deklarowania zaliczenia akceptacji.
