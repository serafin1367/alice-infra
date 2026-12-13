# BOOK-P02 — audyt gotowości i kolejność zmian
13.12.2026 — przygotowanie, NIE implementacja ani zgoda na odblokowanie.
Wymagania nadrzędne: [BOOKS_SPEC](BOOKS_SPEC.md). Aktualizacja decyzji: implementację kontynuujemy mimo błędów CI, weryfikacja/naprawa końcowa; aktywacja runtime dopiero po ukończeniu zabezpieczeń P02.
Odczytane wersje bazowe: Media 65ddb3e, Node 27493aa, Web 17e7616.

## Stan zastany i zagrożenia
- Node: MediaScanFileTypes.classify obsługuje mp3/flac, mp4/mkv, jpg/jpeg/png. PHOTO/WALLPAPER zwracają PHOTO; nieznany kind trafia do starej gałęzi muzyka/wideo. Nie można wysyłać BOOK do starszych Node.
- MediaAgent.scan autoryzuje START przed wejściem na ścieżkę, następnie blokuje BOOK. Istnieje CHECK co ok. 3 sekundy i przed DONE, heartbeat 15 s, BATCH po 100, checkpoint oraz obsługa SOURCE_OFFLINE/ERROR. Aktualne authorizeScan przesyła scanId/libraryId/nodeId/attempt/phase, bez wersji protokołu.
- MediaScanGate sprawdza aktualny job, node, próbę i status. Aktualnie SQL wyklucza BOOK. Manualny MediaController.scan zwraca 409; oba schedulery wykluczają BOOK. Należy zmieniać je razem, nie tylko usunąć blokadę w Web.
- MediaAgent.rpc ma osobną kolejkę RPC; nieznane polecenie zwraca MEDIA_RPC_UNSUPPORTED. NodeRegistrationService publikuje ogólne capabilities, lecz aktualna wersja aplikacji może być zawsze 0.1.0-SNAPSHOT. Sam heartbeat lub numer wersji nie potwierdza obsługi BOOK.
- MediaHashIndex zapisuje .alice-media-hashes.json atomowo; klucz względna ścieżka + rozmiar + mtime. Weryfikuje pełny SHA-256, odrzuca uszkodzony cache i dowiązania. Nie tworzyć drugiego indeksu. Nie indeksować samego pliku cache ani plików tymczasowych. Przy zmianie zawartości zachować istniejącą kontrolę size/mtime przed i po odczycie.
- MediaIngest obsługuje późne wiadomości, aktywną próbę, transakcyjny BATCH, checkpoint, niedostępne źródło i pominięte pliki. Aktualnie dopuszcza brak hasha (legacy), dowolny mediaType i nie rozróżnia BOOK przy DONE. Nie wolno dopuścić pustego DONE od starego agenta jako pełnego skanu książek.
- Uzgadnianie przeniesień po hash usuwa tymczasowy nowy rekord media_file, a zachowuje stary UUID. Obecne wyłączenia dotyczą muzyki, playlist i anime, nie book_publication_file. Przed włączeniem BOOK zabezpieczyć relacje publikacji, a w dalszych etapach także kandydatów/notatki. Nie scalać różnych wydań po nazwie.
- MediaIngest używa warunku relative.contains(".."), podczas gdy cache sprawdza segmenty. Dla kolekcji książek z nazwami zawierającymi dwie kropki trzeba uzgodnić bezpieczną walidację segmentów po obu stronach; odrzucenie pliku nie może skutkować fałszywym kompletnym skanem.
- Obecny skaner przy ścieżce real poza root pomija plik bez podwyższenia skipped; przy BOOK należy jawnie rozróżniać świadomie wykluczony typ od niepełnego/niebezpiecznego odczytu. Nie dopuszczać do oznaczania wcześniejszych plików jako niedostępnych po niepełnej operacji.

## Propozycja techniczna i kolejność realizacji
1. P02a: dodać jawny negocjowany kontrakt (proponowane MEDIA_CAPABILITIES, bookScanProtocol=1). RPC preflight w Media przed utworzeniem lub wznowieniem BOOK jobu; brak odpowiedzi, starszy format, nieznane polecenie lub wyłączona funkcja oznaczają brak dispatch. W START/CHECK nowy Node przekazuje wersję BOOK; gate sprawdza ją względem rodzaju biblioteki odczytanego z DB, nie ufa wyłącznie żądaniu. Zdarzenia BOOK zawierają wersję protokołu; ingest odrzuca niekompatybilne BATCH/DONE, nie modyfikując dostępności. Zachować legacy dla pozostałych typów. Opcjonalny feature flag domyślnie false do momentu weryfikacji zgodności komponentów; preflight nie zastępuje walidacji START (możliwa podmiana wersji między RPC i startem).
2. P02b: oddzielna klasyfikacja BOOK (PDF EPUB TXT; MOBI AZW AZW3 DJVU DJVU2 DOC DOCX RTF HTML; ZIP RAR 7z; pliki towarzyszące). Przypisać fizyczny media_type=BOOK dla zaakceptowanego zakresu, techniczny format i sugerowaną rolę jako dodatkowe metadane. Nie tworzyć publikacji i nie uznawać samodzielnego obrazu za książkę. Zwykłe pliki tekstowe/HTML, opisy i obrazy są co najwyżej kandydatami/załącznikami, nie zatwierdzonymi publikacjami. Nie otwierać archiwów jako kontenerów do P06 (EPUB jako własny format dopuszcza ograniczony odczyt metadanych).
3. P02c: odczyt ograniczonych metadanych lokalnych z bezpiecznych parserów (PDF/EPUB, jawny book.json; nazwa/ścieżka jako sugestia). Bez wykonywania makr, skryptów, pobierania zewnętrznych zasobów lub OCR. Limit bajtów, liczby wpisów i czasu; XML bez zewnętrznych encji. Awaria parsera zachowuje plik i hash; raportuje stan metadanych osobno. Metadane sugestii nie zastępują zatwierdzonych danych. Dobór zależności po sprawdzeniu wersji/licencji.
4. P02d: ingest zapisuje fizyczny indeks i odrębne lokalne sugestie powiązane z file_id i SHA-256, bez nadpisywania publikacji. Przy BOOK wymagany pełny prawidłowy hash, poprawny typ i ścieżka; wadliwe dane oznaczają skan niepełny/failed. Zabezpieczyć transakcję checkpoint, idempotencję, relacje publikacji oraz skany wznawiane. Błąd metadanych nie oznacza braku fizycznego pliku.
5. P02e: dopiero po pokryciu przypadków negatywnych i pozytywnych w CI zastąpić przejściowe blokady w manual/daily/recovery/gate/Node/Web; Web informuje o braku zdolności Node i pozwala skanować wyłącznie źródło BOOK z właściwą obsługą. Stary Node nie może zakończyć skanu jako pusty sukces.
6. P02f: dokumentacja kontraktu w repozytoriach komponentów i dowody CI w Infra. DEV po zaliczeniu unit gate, kontrolowany katalog testowy; brak skanu całego dysku lub deploy produkcyjnego.

## Testy akceptacji P02
| Obszar | Przypadek | Oczekiwany wynik |
|---|---|---|
| Kompatybilność | stary Node, timeout RPC, brak wersji START, stary DONE | brak skutecznego BOOK skanu, zachowane wcześniejsze dane |
| Klasyfikacja | dokumenty, archiwa, okładka, pliki obce, plik cache | indeks fizyczny wyłącznie zgodnie z regułami; brak automatycznych publikacji |
| Hash | ponowny skan, zmiana rozmiaru/mtime, forceRehash, plik zmieniany podczas odczytu | cache lub pełny SHA-256; niepełny skan nie ukrywa plików |
| Bezpieczeństwo | symlink, traversal, polskie znaki, nazwa z dwiema kropkami | brak wyjścia poza root, poprawna legalna ścieżka |
| Metadane | uszkodzony PDF/EPUB/book.json, niedostępny parser | hash i indeks pozostają, sugestia ma status błędu |
| Ingest | zduplikowany BATCH, stara próba, ERROR, SOURCE_OFFLINE, resume | brak duplikacji; poprawny checkpoint, brak masowego unavailable |
| Relacje | zmiana ścieżki tej samej kopii, wiele identycznych hashy | zachowanie UUID i powiązań; brak nieuprawnionego scalenia |
| Regresja | MUSIC VIDEO ANIME PHOTO WALLPAPER | dotychczasowe zachowanie |
Wszystkie powyższe punkty są propozycją wykonawczą, nie zrealizowanymi testami.

## Aktualny stan P02a (13.12.2026)
Kod kontraktu rozpoznawania możliwości i ochrony przed przedwczesnymi wynikami jest zapisany. bookScanReady=false i scanEnabled=false. Preflight dispatchu oraz autoryzacja zgodnego skanu zostają na P02e. Decyzja o odroczeniu napraw CI jest opisana w BOOKS_SPEC §13. Następny krok P02b.

## Aktualny stan P02b (13.12.2026)
Node eda5f24dc060bfbb48f3d36366ade7582f2d04b3: dodano BookFileClassification oraz integrację w pętli MediaAgent, BOOK ma oddzielną ścieżkę klasyfikacji bez fallbacku MUSIC/VIDEO. BATCH przygotowane z mediaType=BOOK, bookFormat (rzeczywiste rozszerzenie wielkimi literami), bookRoleHint (PRIMARY/COVER/DESCRIPTION/ATTACHMENT/ARCHIVE). Dokumenty PDF EPUB TXT MOBI AZW AZW3 DJVU DJVU2 DOC DOCX RTF są kandydatami PRIMARY; HTML/HTM domyślnie ATTACHMENT; ZIP RAR 7z ARCHIVE; JPG JPEG PNG WEBP GIF BMP TIF TIFF ATTACHMENT lub COVER przy konwencjonalnych nazwach; book.json i opisowe nazwy dokumentów DESCRIPTION. Dotfiles, pozostałe JSON, skrypty, EXE, audio, video, DOCM, SVG wykluczone. Jest to decyzja techniczna zakresu początkowej allowlisty, nie zmiana K1–K14. Role są sugestiami, bez automatycznych relacji, publikacji, otwierania lub wypakowania plików. Zachowany istniejący mechanizm hash/cache.
Weryfikacja: skopiowano dokładne źródła BookFileClassification.java i MediaScanFileTypes.java, sprawdzono ich blob SHA-1 względem GitHub (f7ca8e308f03521dbdfeffb4c7a8938bc86dd5d9 i 301f21f642418f5f42da2ae1134adfe1a7e8078f), skompilowano javac 21 --release 17 i wykonano samodzielny harness: 69/69 kontroli PASS. Dodano test JUnit BookFileClassificationTest (6 metod); pełny Maven/CI i integracja MediaAgent nieuruchomione. Brak zmian Media/Web, migracji i wdrożeń. READY=false i bezwarunkowa blokada skanu pozostają.
Następny krok P02c. Własny klasyfikator pełnej nazwy jest zintegrowany w MediaAgent, ale nie jest jeszcze osiągalny podczas skanu BOOK.
