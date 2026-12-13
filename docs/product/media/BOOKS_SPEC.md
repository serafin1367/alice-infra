# Alice Media — Książki: bieżące zadanie, wymagania i plan

> Decyzja użytkownika: 2026-12-13. **Status: BIEŻĄCE ZADANIE — wymagania zatwierdzone, BOOK-P01 zaimplementowany w kodzie; BOOK-P02a–e wraz z P02c.2 i P02d.2 (kod zapisany), implementacja kontynuowana; CI do weryfikacji końcowej.** Prototyp zaakceptowany. Bieżące zadanie: BOOK-P04a — zapis i zatwierdzanie publikacji; P03a/b kod zapisany, akceptacja runtime oczekuje, skaner wyłączony. Ten dokument stanowi źródło prawdy dla Książek; zastępuje niezdecydowane warianty z [protokołu prototypowania](BOOKS_PROTOTYPE.md). Nie oznacza wdrożenia.

## 1. Zatwierdzone decyzje

| ID | Decyzja |
| --- | --- |
| K1 | Automatyczne rozpoznawanie na podstawie katalogu, nazw i metadanych, z możliwością ręcznej korekty. |
| K2 | Różne wydania i tomy: osobne publikacje połączone w serię wydawniczą. |
| K3 | Jedna publikacja z wieloma powiązanymi formatami, po potwierdzeniu zgodności. |
| K4 | Import kategorii z katalogów, z możliwością edycji i przypisania wielu kategorii. |
| K5 | Indeksowanie zawartości ZIP, RAR i 7z bez trwałego rozpakowania, z możliwością ręcznego wypakowania. |
| K6 | Metadane lokalne, zewnętrzni dostawcy oraz wspomaganie przez Alice AI. |
| K7 | Automatyczne sugestie, zatwierdzanie przez Kreator metadanych. |
| K8 | PostgreSQL oraz opcjonalny eksport pliku book.json i okładki przez Node. |
| K9 | Zachowanie istniejącej struktury i wirtualna organizacja. |
| K10 | Czytniki PDF, EPUB i TXT; pozostałe formaty tylko do pobrania. |
| K11 | Audiobooki na razie poza zakresem. |
| K12 | Postęp czytania, zakładki, notatki oraz zaznaczanie fragmentów i cytatów. |
| K13 | Wyszukiwanie książek wyłącznie po nazwach i metadanych. |
| K14 | Indeksowanie materiałów dodatkowych i przypisywanie ich do publikacji według roli. |

Zaakceptowany prototyp: Media → Książki → Biblioteka, Kategorie, Autorzy, Ulubione; kafelki/lista, filtry, szczegóły (okładka, opis, dane bibliograficzne, seria, pliki), kreator metadanych, czytnik, status czytania i Kontynuuj czytanie. Wspólne źródła, Node, SHA-256/cache, duplikaty, backupy, kwarantanna i diagnostyka Media. Bez nowego mikroserwisu.

K10 i K13 zastępują wcześniejsze propozycje konwersji, OCR, globalnego wyszukiwania pełnotekstowego, embeddingów i RAG. Wyszukiwanie wewnątrz otwartego dokumentu jest funkcją czytnika, nie indeksowaniem biblioteki. AI wspomaga metadane; nie analizuje automatycznie całej treści. Poza zakresem także automatyczna reorganizacja, audiobooki, TTS, rekomendacje i automatyczne kasowanie/scalanie duplikatów.

## 2. Architektura

| Komponent | Odpowiedzialność |
| --- | --- |
| alice-web | Produkcyjne widoki, kreator, czytniki, eksport i akcje plikowe przez API. |
| alice-microservices-media | Typ BOOK, wspólny indeks, katalog publikacji, metadane, integracje dostawców/LLM, postęp i adnotacje, bezpieczny odczyt. |
| alice-node | Skan, SHA-256/cache, odczyt metadanych, indeksowanie archiwów, ręczne wypakowanie, eksport. |
| alice-microservices-node-manager | Istniejący kontrakt komunikacji i dostępności; zmiany tylko jeśli potrzebne. |
| alice-microservices-llm | Istniejąca usługa sugestii AI. |
| alice-infra | Wymagania, kolejność, kryteria akceptacji, konfiguracja przekrojowa. |

Wykorzystać media_library, media_file, RabbitMQ SCAN i istniejące mechanizmy READ, kwarantanny i źródeł offline. Przed zmianami potwierdzić rzeczywiste API, ograniczenia schematu, listy dopuszczalnych typów, konfigurację i kompatybilność. Nie powielać indeksu fizycznych plików.

### Proponowany model domeny
Nazwy tabel/pól to projekt do technicznej weryfikacji, nie zatwierdzone DDL.
- book_publication: tytuł, podtytuł, język, ISBN, wydawca, rok, oznaczenie wydania/tomu, seria, opis, okładka, status metadanych, wersja rekordu.
- book_series: powiązania i kolejność tomów; różne wydania/tomy mają własne identyfikatory.
- book_author / book_publication_author, book_category / book_publication_category: wiele-do-wielu, hierarchia kategorii, pochodzenie import/ręczne.
- book_publication_file: relacja do media_file; role PRIMARY, COVER, DESCRIPTION, ATTACHMENT, ARCHIVE (przykładowe); wiele formatów i kopii. Nie tworzyć osobnej tożsamości fizycznego pliku.
- book_archive_entry: kontener media_file, wersja hasha archiwum, ścieżka wpisu i parametry; wpis nie jest fizycznym plikiem i nie ma fikcyjnego SHA-256. Po wypakowaniu zwykły indeks.
- book_metadata_candidate: niezatwierdzone sugestie, pochodzenie, dowody, identyfikator dostawcy i status kolejki. Zatwierdzone pola odseparowane od sugestii.
- book_reading_state: publikacja, plik i wersja treści, format, pozycja logiczna, status, ostatnia aktualizacja.
- book_annotation: zakładka/notatka/zaznaczenie/cytat, publikacja, plik i wersja, zakres tekstu/położenia. PDF strona i znormalizowane położenie/zakres; EPUB pozycja logiczna (np. CFI); TXT offset z ustalonym kodowaniem. Przy zmianie treści zachować adnotację i oznaczyć do weryfikacji, nie przenosić automatycznie do innego wydania.

## 3. Reguły przekrojowe
- Skan read-only względem oryginalnych plików; wyjątki: istniejący cache hashy i jawne operacje wypakowania, eksportu, kwarantanny. Pełny SHA-256 nowych/zmienionych plików; istniejący cache size/mtime. Brak Node/niepełny skan nie usuwa katalogu i metadanych.
- Odróżniać identyczność bajtów (duplikaty na tym samym Node, backupy na różnych) od zgodności publikacji (decyzja kreatora). Sama nazwa ani podobny tytuł nie dowodzą zgodności. Nie scalać wydań/tomów bez potwierdzenia.
- Walidacja ścieżek w Media i Node, istniejące allowed-paths/media.roots, zakaz nakładania źródeł. Nie uruchamiać skryptów, makr i EXE; nie renderować aktywnej zawartości nieobsługiwanych formatów.
- Archiwa: enumeracja bez trwałego rozpakowania, limity liczby wpisów, wielkości, czasu i zasobów; blokować traversal, ścieżki bezwzględne, niebezpieczne linki i kolizje. Archiwa zaszyfrowane/uszkodzone lub przekraczające limity oznaczyć czytelnie. Wypakowanie wyłącznie ręczne do dozwolonego katalogu, bez nadpisywania, z raportem i sprzątaniem plików tymczasowych. Dokładne limity i obsługa haseł do projektu technicznego.
- Eksport book.json i okładki tylko po zleceniu; wersjonowanie formatu, podgląd celu, kontrola kolizji, zapis atomowy. W katalogu wielu książek nie nadpisywać wspólnego book.json; wariant izolowanej lokalizacji do technicznego ustalenia. Import sidecar niezatwierdzony.
- Zewnętrzni dostawcy (propozycja Google Books i Open Library) po weryfikacji aktualnego API, warunków i limitów. Wysyłać tylko niezbędne dane bibliograficzne, bez ścieżek, całych książek i prywatnych notatek. AI i dostawcy są źródłami sugestii, nie automatycznych zapisów; brak danych nie uzasadnia wymyślania metadanych. Sekrety poza Git i frontendem.
- PDF/EPUB bez wykonywania aktywnej treści w kontekście Alice, zewnętrzne zasoby EPUB domyślnie blokowane, TXT jako tekst. Pozostałe formaty pobierane jako attachment, bez konwersji. Odczyt przez identyfikator pliku, właściwe MIME i HTTP Range dla PDF, z zachowaniem istniejącej polityki bezpieczeństwa.

## 4. Plan wykonawczy

Identyfikatory BOOK-Pxx odrębne od historycznych Media P1–P12. P00 ukończone projektowo, P01 zaimplementowane w kodzie (testy niepotwierdzone), pozostałe planowane. Kolejność jest planem technicznym, bez deklaracji terminów.

| Etap | Repozytoria | Zależności | Rezultat |
| --- | --- | --- | --- |
| BOOK-P00 | Web, Infra | — | Zaakceptowany prototyp i K1–K14 |
| BOOK-P01 | Media, Node, Web | P00 | Audyt kontraktów, migracje, rejestracja BOOK |
| BOOK-P02 | Node, Media | P01 | Skanowanie, rzeczywiste hashe, cache i źródła |
| BOOK-P03 | Media, Web | P02 | Katalog publikacji, serie, autorzy, kategorie, szczegóły |
| BOOK-P04 | Media, Web, Node | P03 | Lokalny kreator, ręczna korekta i zatwierdzenie |
| BOOK-P05 | Media, Web, LLM | P04 | Zewnętrzni dostawcy i sugestie AI |
| BOOK-P06 | Node, Media, Web | P02, P03 | Indeks archiwów, ręczne wypakowanie |
| BOOK-P07 | Media, Web, Node | P03 | Wspólne narzędzia, eksport i bezpieczny odczyt |
| BOOK-P08 | Media, Web, Node | P07 | PDF i pobieranie plików |
| BOOK-P09 | Media, Web | P08 | EPUB i TXT |
| BOOK-P10 | Media, Web | P08; P09 dla EPUB/TXT | Postęp i Kontynuuj czytanie |
| BOOK-P11 | Media, Web | P10 | Zakładki, notatki, zaznaczenia i cytaty |
| BOOK-P12 | Web, Media, Node, Infra | P01–P11 | Regresja jednostkowa, dokumentacja, przygotowanie DEV |

### BOOK-P01 — Fundament (kod zapisany; weryfikacja oczekuje)
Zinwentaryzować allowlisty kind/media_type, ograniczenia i inicjalizację schematu, zapytania plików, routing menu/źródeł/kreatora oraz kontrakt Node. Addytywne migracje zgodne z mechanizmem projektu, typ BOOK w tworzeniu/edycji/listowaniu źródeł i walidacji nakładania. Starszy Node ma zwracać czytelny błąd nieobsługiwanego typu, nie pusty udany skan. Dokumentacja API i DDL lokalnie w repo komponentu.
**Akceptacja:** testy rejestracji BOOK i walidacji ścieżek, regresja MUSIC/VIDEO/ANIME/PHOTO/WALLPAPER, brak utraty danych.

### BOOK-P02 — Skanowanie
Rozszerzyć istniejący skaner o PDF, EPUB, TXT i kandydatów MOBI/AZW/AZW3/DJVU/DJVU2/DOC/DOCX/RTF/HTML, ZIP/RAR/7z oraz pliki towarzyszące. Nie tworzyć książki z każdego JPG/HTML; klasyfikacja ról. Użyć istniejących zdarzeń SCAN/BATCH/PROGRESS/DONE/ERROR i skanów ręcznych/dobowych, wznowień i anulowania. Odczyt lokalnych metadanych; awaria parsera nie gubi indeksu fizycznego. 
**Akceptacja:** zagnieżdżone katalogi, polskie znaki, pełne hashe, cache, zmiana treści, brak Node i skan niepełny. Administrator wskazuje dozwolone źródło; nie skanować samowolnie całego dysku.

### BOOK-P03 — Katalog i szczegóły
Model publikacji, relacje plików, serie, kategorie/autorzy, ulubione; automatyczne kandydaty jawnie niezatwierdzone. API paginacji, filtry źródła, hosta, kategorii, autora, formatu, statusu; wyszukiwanie nazw/metadanych. Produkcyjne menu, kafelki/lista, szczegóły z opisem/okładką, serią, ścieżką, rozmiarem, hashem, dostępnością i rolami plików. Bez importowania danych demonstracyjnych.
**Akceptacja:** potwierdzone PDF/EPUB w jednej publikacji; różne tomy/wydania osobno; wiele kategorii, poprawne filtry/paginacja, widok offline.

### BOOK-P04 — Kreator lokalny
Kolejka kandydatów, sugestie z nazw i lokalnych metadanych, porównanie pól, ręczna korekta, rozdzielanie i łączenie powiązań po potwierdzeniu, edycja ról plików, okładki i opisu. Zapis transakcyjny, kontrola współbieżności, zatwierdzonych danych nie nadpisuje skan.
**Akceptacja:** brak automatycznego zatwierdzania, oznaczone konflikty ISBN/tomów, operacje nie zmieniają fizycznych plików i nie gubią adnotacji.

### BOOK-P05 — Dostawcy i AI
Adaptery dostawców po weryfikacji API/licencji; ISBN lub tytuł/autor; kandydaci z pochodzeniem pól, cache, timeout, limity. Alice LLM do normalizacji i propozycji bibliograficznych, bez wysyłania treści całej książki. Zawsze zatwierdzanie w kreatorze.
**Akceptacja:** testy z mockami dopasowania, konfliktu, limitów/awarii, cache; ręczne metadane zachowane.

### BOOK-P06 — Archiwa
Enumeracja ZIP/RAR/7z, lista wpisów i statusów, ponowny indeks po zmianie hasha archiwum; ręczne wypakowanie wybranych wpisów z podglądem ścieżek i raportem, następnie zwykły skan. Czytanie bezpośrednio z archiwum nie jest wymagane.
**Akceptacja:** testy poprawnych/uszkodzonych/zaszyfrowanych archiwów, traversal i limitów, brak nadpisania, brak automatycznego wypakowania, unieważnienie starych wpisów.

### BOOK-P07 — Wspólne narzędzia, eksport i odczyt
BOOK w duplikatach, backupach, kwarantannie, historii usunięć i dashboardzie; zachować logiczne metadane, notatki i postęp po utracie kopii. Eksport book.json/okładki z kontrolą kolizji. Odczyt/pobieranie przez istniejący Node i Media z właściwym MIME/Content-Disposition i obsługą offline.
**Akceptacja:** duplikaty lokalne/backupy między Node, kwarantanna i przywracanie, brak ostatniej kopii, kolizja eksportu, bezpieczeństwo odczytu.

### BOOK-P08 — PDF
Dedykowana podstrona czytnika; proponowane lokalnie dostarczone PDF.js (wersja/licencja do weryfikacji). Nawigacja, miniatury, spis treści gdy obecny, wyszukiwanie w otwartym dokumencie, zoom/dopasowanie, pełny ekran, wybór pliku i powrót. HTTP Range, błędy offline/uszkodzenia/hasła. Pozostałe formaty do pobrania bez konwersji.
**Akceptacja:** testy Range, MIME, identyfikatora, błędów i nawigacji; izolacja aktywnej treści.

### BOOK-P09 — EPUB i TXT
EPUB: izolowany renderer, spis treści, nawigacja, rozmiar tekstu, motyw, stabilna lokalizacja logiczna. TXT: bezpieczne wyświetlanie tekstu, kodowanie UTF-8/BOM i możliwość wyboru kodowania przy błędach, nawigacja i wyszukiwanie w otwartym pliku.
**Akceptacja:** zmiana rozmiaru okna i czcionki nie gubi pozycji EPUB, aktywna zawartość izolowana, polskie znaki i błędne kodowanie TXT.

### BOOK-P10 — Postęp
Postęp per publikacja/plik i wersja treści w PostgreSQL, zapis przy zmianie pozycji z ograniczeniem częstotliwości, wznowienie na innym urządzeniu, Kontynuuj czytanie, status ręczny. Obsłużyć nieaktualną pozycję i konflikt równoległych zapisów.
**Akceptacja:** wznowienie tej samej wersji, niezależny postęp różnych tomów, brak utraty przy offline i zmienionym pliku.

### BOOK-P11 — Adnotacje
CRUD zakładek, notatek, zaznaczeń i cytatów dla PDF/EPUB/TXT; przejście do miejsca, identyfikacja wersji pliku, zachowanie danych po zmianie formatu/treści, usunięcie tylko na decyzję użytkownika.
**Akceptacja:** testy zapisu, edycji, usunięcia, stabilności pozycji po zmianie widoku i oznaczenia nieaktualnych adnotacji.

### BOOK-P12 — Domknięcie
Testy jednostkowe zgodnie z Unit Test Gate, raporty GitLab w alice-ci-reports, dokumentacja techniczna w repozytoriach komponentów, instrukcja aktualizacji DEV i cofnięcia wersji bez utraty danych. Sprawdzić kompatybilność kolejności aktualizacji Media/Node/Web; nie wdrażać automatycznie na produkcji.
**Akceptacja:** wyniki testów powiązane z commitami, brak regresji istniejących bibliotek, udokumentowane ograniczenia. Testy integracyjne/odpornościowe i formalne potwierdzenie DEV dopiero zgodnie z osobną zgodą i obowiązującą polityką; brak dowodu nie oznacza gotowości produkcyjnej.

## 5. Śledzenie
Bieżąca kolejka: BOOK-P02a–e, P02c.2, P02d.2 (kod zapisany) → P02f (przygotowanie zakończone) → BOOK-P03 i dalsze etapy → końcowa diagnostyka i naprawa CI. Decyzja użytkownika z 13.12.2026: nie wstrzymywać kolejnych prac implementacyjnych z powodu błędów CI; rejestrować je i naprawić na końcu prac nad Książkami. Nie wyłączać testów, nie oznaczać niezweryfikowanego kodu jako zaliczonego, nie wdrażać na produkcję bez końcowej weryfikacji. Zabezpieczenia runtime BOOK pozostają do ukończenia P02. Kolejne etapy zgodnie z zależnościami. Aktualizować status po faktycznym wykonaniu i dowodach, nie po samym planie. Zadania wykonawcze docelowo w GitLab Issues zgodnie z [polityką CI/CD](../../CI_CD_POLICY.md); ten zapis w Infra jest bieżącym zadaniem dokumentacyjnym, nie utworzonym zgłoszeniem GitLab.

## 6. Status wykonania BOOK-P01 — 13.12.2026

- Media: [commit 24f58d1](https://github.com/serafin1367/alice-microservices-media/commit/24f58d12ecf4b1ea75225e79ce5629243dbfd610). Rejestracja i edycja źródła BOOK, istniejąca walidacja nakładania ścieżek, filtr BOOK w paginacji i duplikatach/backupach, addytywne tabele book_series, book_publication i book_publication_file. Istniejące kolumny VARCHAR przyjmują BOOK bez zmiany typu. Pozostałe tabele domenowe w P03 i później. Nie inicjalizowano danych demo. Test BookLibraryFoundationTest dodany.
- Node: [commit 9c44136](https://github.com/serafin1367/alice-node/commit/9c4413624e8b69914c7ba97b29695c86a4b009bc), [test eafa671](https://github.com/serafin1367/alice-node/commit/eafa671aa1a1018b0e2240ef25781487f35c7adb). Autoryzowany SCAN BOOK odrzucany z ERROR przed odczytem ścieżki lub cache.
- Web: [commit 707a3d7](https://github.com/serafin1367/alice-web/commit/707a3d78312b559ea7d707d9db4937824327b00e). Typ Książki w rzeczywistych Źródłach, etykiety, blokada skanu, testy źródłowe. Widok katalogu/kreatora nadal prototypowy.
- Zabezpieczenie przejściowe: ręczny skan BOOK zwraca HTTP 409, harmonogram dobowy i recovery pomijają BOOK, bramka walidacji nie autoryzuje BOOK. Starszy Node nie otrzyma zlecenia z aktualnego Media. P02 zastąpi blokadę kompatybilnym kontraktem po weryfikacji wersji/zdolności Node. Nie zmieniano klasifikacji skanera istniejących typów. Zmiana typu istniejącego źródła do/z BOOK jest celowo zablokowana (ochrona przed reklasyfikacją); utworzyć osobne, nienakładające się źródło.
- Dowody: zapis commitów na main, statyczna kontrola kodu i składni JS po pominięciu deklaracji modułów; testy Java i pełny zestaw JS nieuruchomione. Migracja PostgreSQL nie została wykonana na rzeczywistym środowisku. Nie wdrażano ani nie skanowano dysku. Sprawdzić GitLab CI, zgodnie z Unit Test Gate; dopiero potem BOOK-P02. Przy aktualizacji DEV najpierw Media, potem Node i Web. Nie uruchamiać GitHub Actions.

## 7. Bramka CI BOOK-P01 — weryfikacja 13.12.2026

Źródło: [alice-ci-reports/index.json](https://github.com/serafin1367/alice-ci-reports/blob/main/index.json), wygenerowany 2026-12-13 12:46:04 UTC (13:46 CET). Raporty dotyczą dokładnie commitów P01. Statusy:

| Komponent | SHA | Pipeline GitLab | Testy jednostkowe | Wynik |
| --- | --- | --- | --- | --- |
| Media | 24f58d12ecf4b1ea75225e79ce5629243dbfd610 | [1445](http://gitlab.mbb.net.pl/alice/microservices/media/-/pipelines/1445) | 250/253 zaliczonych, 3 nieudane | failed, verify [4320](http://gitlab.mbb.net.pl/alice/microservices/media/-/jobs/4320) |
| Web | 707a3d78312b559ea7d707d9db4937824327b00e | [1442](http://gitlab.mbb.net.pl/alice/alice-web/-/pipelines/1442) | 247/263 zaliczonych, 16 nieudanych | failed: [test 4307](http://gitlab.mbb.net.pl/alice/alice-web/-/jobs/4307), [navigation-unit 4309](http://gitlab.mbb.net.pl/alice/alice-web/-/jobs/4309), [navigation-browser 4312](http://gitlab.mbb.net.pl/alice/alice-web/-/jobs/4312) |
| Node | eafa671aa1a1018b0e2240ef25781487f35c7adb | [1443](http://gitlab.mbb.net.pl/alice/node/-/pipelines/1443) | 99/99 zaliczonych | failed: [bundle-ffmpeg 4318](http://gitlab.mbb.net.pl/alice/node/-/jobs/4318) |
| Infra | 43fcf99266fe1c1d376705d888a1371eb0d0f755 | [1444](http://gitlab.mbb.net.pl/alice/infra/-/pipelines/1444) | brak metryk (N/A) | success |

Wcześniejsze pipeline'y Web 1440, Media 1436 i Node 1432 (sprzed P01) także mają status failed. Nie dowodzi to identyczności przyczyn ani braku regresji P01. W opublikowanych raportach failures.json brak nazw nieudanych testów, stack trace i pełnych logów. Nie można przypisać błędów do konkretnych zmian na podstawie samych liczników. Nie uzyskano dostępu do prywatnych logów GitLab.

**Bieżące zadanie BOOK-P01-CI:** pozyskać raporty JUnit/Surefire i logi wskazanych jobów; rozdzielić awarie testów od infrastruktury i pakowania; naprawić potwierdzone przyczyny w odpowiednich repozytoriach, bez omijania testów. Ponownie zweryfikować raporty GitLab zgodne z nowymi commitami. BOOK-P02 pozostaje wstrzymany zgodnie z bramką opisaną w sekcji 6. Nie odblokowano SCAN BOOK, nie zmieniono kodu ani danych podczas weryfikacji. Nie wykonywać deploy produkcyjnego.


## 8. BOOK-P01-CI — poprawki potwierdzonych problemów (13.12.2026)

Raport CI wygenerowany 12:54:23 UTC nadal pokazuje pipeline'y 1442/1443/1445 jako failed. Wykonano niezależną analizę źródeł i usunięto dwie potwierdzone usterki oraz niespójność zapisu identyfikatorów nawigacji:

- Web: [ff4c81a](https://github.com/serafin1367/alice-web/commit/ff4c81a4c8d250b5079f77c45a994ee78270ec86). Izolowany kontekst build w .gitlab-ci.yml nie kopiował vite.tv-player.config.js wymaganego przez Dockerfile. Dodano ten plik oraz .dockerignore, zachowując test umask 077. Dodano test jednostkowy kompletności kontekstu. W shared/shell.js ujednolicono zapis identyfikatorów grupy file-management z resztą modułu; statyczne sprawdzenie istniejących asercji identyfikatorów nie przechodziło wcześniej ze względu na inny rodzaj cudzysłowów, teraz przechodzi. Nie zmieniono tras ani nie wyłączono testów. Nie potwierdzono jeszcze wyników całego CI.
- Node: [0ce10dc](https://github.com/serafin1367/alice-node/commit/0ce10dc0a35b0e2aa569454b74b038db6bc161aa). Weryfikacja API upstream: tag autobuild-2026-11-18-12-39 zwraca HTTP 404. Przypięto dostępne w momencie sprawdzenia [wydanie autobuild-2026-12-13-12-49](https://github.com/FFmpeg-Builds/FFmpeg-Builds/releases/tag/autobuild-2026-12-13-12-49), FFmpeg n8.1.4-18-g22b33bc196, statyczne warianty LGPL x86-64 Windows/Linux, SHA-256 z metadanych assetów. Zaktualizowano klucz cache i dokumentację. Nie pobierano binariów ani nie potwierdzono ich wykonania; CI nadal ma weryfikować pełne SHA-256 i pakowanie. Nie ma pewności, że 404 była jedyną przyczyną joba 4318.
- Media: brak szczegółowego raportu Surefire/job 4320; nie ustalono tożsamości 3 nieudanych testów. Nie dokonano spekulacyjnej zmiany kodu ani testów.
- Następne czynności: sprawdzić nowe raporty GitLab dla powyższych commitów, pozyskać szczegółowe wyniki Media i pozostałe błędy Web. BOOK-P02 i aktywacja skanowania nadal wstrzymane do weryfikacji bramki P01. Nie wdrażano środowisk.

## 9. BOOK-P01-CI — naprawy po otrzymaniu logów 13.12.2026

Szczegóły wykonania i następne wpisy dzienne: [changelog_2026_12_13.log](../../../changelog_2026_12_13.log).

- Media: [65ddb3e](https://github.com/serafin1367/alice-microservices-media/commit/65ddb3e1e572399099f7da0b317fd8c39eecbb69). Log joba 4320 wykazuje NPE w videoExists i dwa niedopasowane mocki przeciążenia JdbcTemplate.queryForObject. Poprawiono null safety, testy 404 i jawne dopasowanie pustych varargs bez zmiany zapytań SQL. Testy BOOK-P01 w dostarczonym logu: 5/5 PASS.
- Node: [27493aa](https://github.com/serafin1367/alice-node/commit/27493aa8bcbec06c804d6eef0a0e58a62eae8073). Log pipeline'u 1448 potwierdza poprawne zbudowanie obu paczek FFmpeg; pozostały błąd HTTP 301 przy publikacji. Job otrzymuje kanoniczny HTTPS API i odrzuca błędny schemat przed budowaniem. Zmienne GitLab wyższego priorytetu mogą wymagać korekty.
- Weryfikacja po zmianach wciąż oczekuje; P02 pozostaje zablokowany. Nie przeprowadzano wdrożenia.

## 10. BOOK-P01-CI — kontrola 15:19 CET, 13.12.2026

Raport z 14:16:35 UTC: Media [1452](http://gitlab.mbb.net.pl/alice/microservices/media/-/pipelines/1452) SUCCESS 254/254, Node [1451](http://gitlab.mbb.net.pl/alice/node/-/pipelines/1451) SUCCESS 99/99, Infra 1450 SUCCESS. Web [1449](http://gitlab.mbb.net.pl/alice/alice-web/-/pipelines/1449) FAILED 248/264. Wprowadzono [17e7616](https://github.com/serafin1367/alice-web/commit/17e7616603fa7220f9ae7ad5af32cd64e8909b17): aktualizacja testów nawigacji (21 modułów, w tym Diagnostyka), kompletności anime, zdarzenia ended i wersji zasobów. Zachowano funkcjonalne asercje i wszystkie joby. Wybrane asercje źródłowe przechodzą; pełne Node/Playwright i nowy GitLab pipeline niepotwierdzone. Szczegóły w dzienniku [changelog_2026_12_13.log](../../../changelog_2026_12_13.log). Bieżące zadanie: weryfikacja/naprawa Web; BOOK-P02 pozostaje wstrzymany.

## 11. Przygotowanie BOOK-P02 — 13.12.2026

Web [pipeline 1454](http://gitlab.mbb.net.pl/alice/alice-web/-/pipelines/1454) dla 17e7616 jest PENDING w raporcie z 14:25 UTC; wynik 1449 dotyczy starszej wersji. Dokończono kontrolę źródłową nawigacji (37/37 sprawdzonych przypadków pięciu zestawów, emulacja, nie pełne CI). Zapisano [audyt gotowości BOOK-P02](BOOKS_P02_READINESS.md) z rzeczywistymi punktami integracji, ryzykami i propozycją kontraktu wersjonowanego oraz kryteriami testowymi. Nie jest to rozpoczęcie implementacji P02 ani zniesienie bramki P01. Dziennik bieżący: [changelog](../../../changelog_2026_12_13.log).

## 12. BOOK-P01-CI — kontrola raportu 14:32 UTC

Web 1454 / 17e7616: 251/264, 13 błędów (spadek o 3); pozostałe joby failed: 4355 test i 4357 navigation-browser. Node i Media nadal SUCCESS. W [bc0389e](https://github.com/serafin1367/alice-web/commit/bc0389e5638ece1776e375f4ea09d00f040b7c84) zachowano filtr Tapety przy przejściu do centralnych duplikatów, poprawiono model DOM i kontrakt testów galerii oraz dodano reporter spec w hostowym jobie. [be78a75](https://github.com/serafin1367/alice-web/commit/be78a75bb8a00f6bd9193b3d1505eaeae72c8e4f) poprawia zakres asercji. Pięć przypadków galerii przechodzi w emulacji JS; pełne CI oczekuje. Nie zmieniono kontraktu skanowania ani nie aktywowano BOOK. Szczegóły: [changelog](../../../changelog_2026_12_13.log).

## 13. BOOK-P02a — kontrakt transportowy i zmiana kolejności prac (13.12.2026)

Decyzja użytkownika z 13.12.2026: nie wstrzymywać kolejnych prac implementacyjnych z powodu błędów CI; rejestrować je i naprawić na końcu prac nad Książkami. Nie wyłączać testów, nie oznaczać niezweryfikowanego kodu jako zaliczonego, nie wdrażać na produkcję bez końcowej weryfikacji. Zabezpieczenia runtime BOOK pozostają do ukończenia P02. Ten punkt zastępuje wcześniejszą decyzję o blokowaniu implementacji przez Web CI; poprzednie sekcje dokumentują historię.

- Node [41f2dd2](https://github.com/serafin1367/alice-node/commit/41f2dd28d9e0a41c594ae2047b0d4cb0e16fe14f), [fd87815](https://github.com/serafin1367/alice-node/commit/fd8781578ccbafbc36c6baa902e3ae0da384dadf): RPC MEDIA_CAPABILITIES, wersja bookScanProtocol=1, bookScanReady=false. BOOK START/CHECK i zdarzenia zawierają rodzaj i wersję; brak zgodnej autoryzacji lub legacy ALLOW nie upoważnia do dostępu. Dotychczasowa blokada skanowania pozostaje. Testy nowego kontraktu oraz dostosowanie danych testowych do jego jawnej autoryzacji.
- Media [4319ca3](https://github.com/serafin1367/alice-microservices-media/commit/4319ca3998b09e392114700db87577935cbe60e2): GET /libraries/{id}/book-scan-capability tylko dla BOOK; rozpoznanie statusu UNAVAILABLE / UNSUPPORTED / NOT_READY / READY i niezależne scanEnabled=false. Gate pobiera kind z DB; ingest odrzuca BOOK BATCH/DONE i pozostałe przedwczesne wyniki bez zmian dostępności plików. Ręczne/dobowe/wznawiane skany wciąż zablokowane. Weryfikacja Java i runtime oczekuje. Preflight przy dispatchu i aktywna autoryzacja zostaną dokończone w P02e, kiedy skaner i ingest będą gotowe.
- Web 1458 / be78a75 pending w raporcie 14:40:27 UTC; wcześniejszy Web 1454 miał 13 nieudanych testów. Media 1452 (254/254) i Node 1451 (99/99) dotyczą starszych commitów, nie potwierdzają P02a. Błędy pozostawiono do końcowego etapu.
- Następne: P02b — klasyfikacja formatów i plików towarzyszących. Status P02a: kod przygotowawczy zapisany, bez uruchamiania skanowania. Szczegóły w [dzienniku](../../../changelog_2026_12_13.log).

## 14. BOOK-P02b — klasyfikacja fizyczna plików (13.12.2026)

Node eda5f24dc060bfbb48f3d36366ade7582f2d04b3: dodano BookFileClassification oraz integrację w pętli MediaAgent, BOOK ma oddzielną ścieżkę klasyfikacji bez fallbacku MUSIC/VIDEO. BATCH przygotowane z mediaType=BOOK, bookFormat (rzeczywiste rozszerzenie wielkimi literami), bookRoleHint (PRIMARY/COVER/DESCRIPTION/ATTACHMENT/ARCHIVE). Dokumenty PDF EPUB TXT MOBI AZW AZW3 DJVU DJVU2 DOC DOCX RTF są kandydatami PRIMARY; HTML/HTM domyślnie ATTACHMENT; ZIP RAR 7z ARCHIVE; JPG JPEG PNG WEBP GIF BMP TIF TIFF ATTACHMENT lub COVER przy konwencjonalnych nazwach; book.json i opisowe nazwy dokumentów DESCRIPTION. Dotfiles, pozostałe JSON, skrypty, EXE, audio, video, DOCM, SVG wykluczone. Jest to decyzja techniczna zakresu początkowej allowlisty, nie zmiana K1–K14. Role są sugestiami, bez automatycznych relacji, publikacji, otwierania lub wypakowania plików. Zachowany istniejący mechanizm hash/cache.

Weryfikacja: skopiowano dokładne źródła BookFileClassification.java i MediaScanFileTypes.java, sprawdzono ich blob SHA-1 względem GitHub (f7ca8e308f03521dbdfeffb4c7a8938bc86dd5d9 i 301f21f642418f5f42da2ae1134adfe1a7e8078f), skompilowano javac 21 --release 17 i wykonano samodzielny harness: 69/69 kontroli PASS. Dodano test JUnit BookFileClassificationTest (6 metod); pełny Maven/CI i integracja MediaAgent nieuruchomione. Brak zmian Media/Web, migracji i wdrożeń. READY=false i bezwarunkowa blokada skanu pozostają.

Następny krok P02c: odczyt lokalnych metadanych PDF/EPUB/book.json i sugestii z nazw; dobór bezpiecznych parserów i limitów. Dane niezatwierdzone. P02d zapis do Media; P02e aktywacja. Raport CI 2026-12-13T14:48:03.939762+00:00: alice/infra: 1459 afd2b04 RUNNING; alice/Node: 1460 fd87815 PENDING; alice/alice-web: 1458 be78a75 FAILED 254/264; alice/microservices/Media: 1461 4319ca3 PENDING. Naprawy CI pozostają odłożone zgodnie z §13.

## 15. BOOK-P02c — lokalne metadane (13.12.2026)

Node [3e10edc](https://github.com/serafin1367/alice-node/commit/3e10edcd7d73349cdd559dd00b321e83107e1f89): BookLocalMetadata, zależność pdfbox 3.0.8, bookMetadata w BATCH, 6 metod testowych JUnit i dokumentacja komponentu. Odczyt PDF_INFO/PDF_XMP (odrębne źródła), EPUB_OPF (container.xml → OPF), BOOK_JSON (schemaVersion=1) oraz FILENAME dla PRIMARY. Pola: title, authors, description, publisher, language, isbn (walidacja checksum), publicationYear (bez utożsamiania daty utworzenia PDF z wydaniem); sidecar także subtitle/edition/volume/series. Nie przesyła treści książki, nie otwiera TXT i archiwów ZIP/RAR/7z, nie wykonuje skryptów, makr ani nie wypakowuje plików. Sugestie niezatwierdzone, konflikty źródeł zachowane. Statusy OK/NO_METADATA/NOT_PARSED/PARSE_ERROR/ENCRYPTED/LIMIT_EXCEEDED. Limity początkowe (decyzja techniczna): PDF/EPUB 64 MiB, JSON 64 KiB, XML 256 KiB, EPUB 4096 wpisów; zakaz DTD/XXE, zewnętrznych zasobów, traversal i powtórzonych nazw wpisów. Błąd parsera zachowuje dostępne sugestie i nie powinien zatrzymać SHA-256; istniejąca weryfikacja size/mtime obejmuje parsowanie. Nie wprowadzano automatycznego zatwierdzania ani zapisu źródła.

Weryfikacja: sprawdzono oficjalne wydanie PDFBox 3.0.8 (11.07.2026), licencję Apache-2.0 i advisory na https://pdfbox.apache.org/download.cgi oraz https://pdfbox.apache.org/security.html (poprawka dotycząca przykładu ExtractEmbeddedFiles; moduł examples nieużywany). Odczytano zapisane źródła i sprawdzono spójność kontraktu. Brak Maven i wymaganych JAR w lokalnym środowisku; nie uruchomiono kompilacji ani sześciu testów JUnit, nie potwierdzono poprawności runtime. WAŻNE: limit pliku i odczytu XML nie gwarantuje twardego limitu czasu/pamięci PDFBox ani ZIP central directory. Przed aktywacją P02e konieczna izolacja i ograniczenie zasobów parsowania, timeout oraz testy skrajnych/uszkodzonych danych; zapisać jako zadanie P02c.2 przed aktywacją. P02c podstawowy kod zapisany, pełna gotowość niepotwierdzona. READY=false, blokada skanu pozostaje. Brak zmian Media/Web, migracji i wdrożeń.

Raport CI 2026-12-13T14:56:51.829232+00:00: alice/infra: 1462 f11edd4 RUNNING; alice/Node: 1463 eda5f24 PENDING; alice/alice-web: 1458 be78a75 FAILED 254/264; alice/microservices/Media: 1461 4319ca3 SUCCESS 258/258. Nie naprawiano zaległych błędów. Następny krok P02d: addytywny zapis bookFormat/bookRoleHint/bookMetadata w Media, walidacja kontraktu, niepełny skan, ochrona relacji. P02c.2 jest warunkiem aktywacji; P02e nie może odblokować skanowania bez tej ochrony. Szczegóły w [dzienniku](../../../changelog_2026_12_13.log).

## 16. BOOK-P02d — zapis fizycznego indeksu i sugestii (13.12.2026)

Media [f182ab4](https://github.com/serafin1367/alice-microservices-media/commit/f182ab4d68d1b02b67692ed5fc5e3e629ae0a962): addytywna tabela book_file_scan_metadata (file_id PK/FK do media_file, SHA-256, format, role_hint, metadata JSONB, last_scan_id, updated_at), aktualna niezatwierdzona migawka lokalnych sugestii na fizyczny plik. Nie jest to historia wersji ani katalog publikacji. BookScanRecord waliduje wersję, całkowite liczniki, maksymalnie 100 posortowanych unikalnych ścieżek, nazwę, typ, format/rolę i obowiązkowy SHA-256; legalne dwie kropki w nazwie dozwolone. Niepoprawna partia fizyczna kończy job FAILED przed zapisami. Wadliwe metadane odseparowane, ograniczone pola i źródła, ISBN, rok, maks. 16 autorów; nie są podstawą zatwierdzenia. BookScanIngest zapisuje media_file z zachowaniem UUID tej samej ścieżki (UPSERT RETURNING id), migawkę w tej samej transakcji, liczniki i checkpoint bez cofania przy replay; zachowuje mechanizm ostrzeżeń o poprzednio usuniętej treści. ERROR/SOURCE_OFFLINE, niepełny lub wznowiony skan nie ukrywają istniejących plików. Pełny niewznawiany skan bez pominięć wymaga zgodności indexed==discovered, dopiero wtedy może oznaczyć brakujące rekordy BOOK jako unavailable. Nie usuwa rekordów ani nie zmienia zatwierdzonych publikacji. Legacy move SQL wyklucza BOOK i chroni nowe rekordy powiązane z book_publication_file.

Weryfikacja: ponownie pobrano zapisane źródła, potwierdzono warunek ENABLED=false, istniejącą blokadę MediaIngest, UPSERT RETURNING id i brak usuwania rekordów w nowym odbiorcy. Dodano 8 metod JUnit (walidacja, sanitacja, zapis, replay, pełny/niepełny skan). Nie uruchomiono Maven, JUnit, PostgreSQL ani integracji RabbitMQ; kompilacja, SQL i testy niepotwierdzone. Nie wdrażano ani nie skanowano danych. Brak zmian Node/Web.

Decyzje techniczne i ograniczenia: migawka ostatniego skanu zastępuje wcześniejszą niezatwierdzoną migawkę tego pliku; dane publikacji i ich relacje pozostają oddzielne. Automatyczna identyfikacja przeniesienia BOOK po SHA-256 pozostaje wyłączona, aby nie usunąć nowego rekordu z relacjami: stary rekord/UUID pozostaje, nowa ścieżka dostaje nowy UUID, a powiązania wymagają bezpiecznego uzgodnienia. Zadanie P02d.2: uzgodnienie ruchów/ochrona wszystkich FK i stanów, zgodność walidacji ścieżek Node/Media (w tym ukryte katalogi, znaki niedozwolone i skipped), kontrola błędów traversal przed aktywacją. P02c.2 izolacja parserów/timeout również obowiązkowa przed P02e. Nie odblokowano dispatch, gate, ingest ani Node. Zaległe CI naprawiane na końcu.

Raport CI 2026-12-13T15:00:55.522563+00:00: alice/infra: 1465 4715d39 PENDING; alice/Node: 1464 3e10edc RUNNING; alice/alice-web: 1458 be78a75 FAILED 254/264; alice/microservices/Media: 1461 4319ca3 SUCCESS 258/258. Następne: P02c.2, następnie P02d.2 i P02e. Zobacz [dziennik](../../../changelog_2026_12_13.log).

## 17. BOOK-P02c.2 — izolacja parserów (13.12.2026)

Node [5fcf68e](https://github.com/serafin1367/alice-node/commit/5fcf68e1b46ba134e4c7436ed3f610ff16d38388): BookMetadataProcess i BookMetadataWorker; MediaAgent deleguje PDF/EPUB/book.json do odrębnego JVM. Wewnętrzny tryb --book-metadata-worker przed SpringApplication.run, bez inicjalizacji Spring/RabbitMQ i rejestracji. Polecenie ProcessBuilder bez powłoki; obsługa java -jar dla Spring Boot JarLauncher oraz zwykłego classpath. Minimalne środowisko procesu, bez dziedziczenia typowych tokenów i opcji Java. Limity początkowe (decyzja techniczna): jeden parser na proces Node, deadline 10 s obejmujący start i odbiór wyniku, Xmx128m, Xms16m, direct memory 32m, metaspace 96m, Xss512k, ActiveProcessorCount=1, SerialGC, ExitOnOutOfMemoryError, stdout maks. 128 KiB, stderr odrzucony. Po timeout/awarii/OOM/nadmiarowym wyjściu zwraca status TIMEOUT/PARSE_ERROR/RESOURCE_LIMIT i zachowuje sugestię FILENAME; pozostałe formaty i zbyt duże pliki nie uruchamiają procesu. Wymuszone zakończenie, slot pozostaje zajęty do potwierdzenia zakończenia procesu. Bez zmiany istniejącego cache/hash i bez zapisów do oryginałów.

Weryfikacja: ponownie pobrano zapisane źródła, sprawdzono wpięcie BookMetadataProcess w MediaAgent, wczesną ścieżkę worker przed Spring, limity, fallback i READY=false. Dodano 6 metod testowych JUnit (atrapa procesu: timeout/kill, odpowiedź/limit/OOM, brak startu dla nieobsługiwanych/dużych plików, awaria startu, argumenty, manifest fat JAR). Nie uruchomiono Maven, JUnit ani rzeczywistego procesu z pakietu; kompilacja i działanie na Linux/Windows niepotwierdzone. Nie jest to sandbox systemowy: proces ma uprawnienia konta Node, limity JVM nie gwarantują maksymalnego RSS ani twardego limitu czasu CPU; deadline dotyczy oczekiwania na proces/odczyt, nie zapewnia przerwania zawieszonego systemowego ProcessBuilder.start. Przed aktywacją wymagana kontrola rzeczywistego uruchomienia pakietu i przerwania procesu, w szczególności na Windows; bez fałszywej deklaracji zaliczenia testów. P02c.2 kod zapisany, weryfikacja oczekuje. READY=false i bezwarunkowa blokada skanu pozostają. Brak zmian Media/Web i wdrożeń.

Raport CI 2026-12-13T15:05:15.484059+00:00: alice/infra: 1466 a6c3481 RUNNING; alice/Node: 1464 3e10edc FAILED [{"codes":["maven_home_permission_denied","docker_daemon_unavailable"],"http_status":null,"job_id":4401,"job_name":"test","primary_code":"maven_home_permission_denied"}]; alice/alice-web: 1458 be78a75 FAILED 254/264 [{"codes":["unclassified_failure"],"http_status":null,"job_id":4377,"job_name":"navigation-browser","primary_code":"unclassified_failure"},{"codes":["unclassified_failure"],"http_status":null,"job_id":4375,"job_name":"test","primary_code":"unclassified_failure"}]; alice/microservices/Media: 1467 f182ab4 SUCCESS 266/266. Media 1467 / f182ab4 SUCCESS 266/266 potwierdza testy jednostkowe P02d. Node 1464 / 3e10edc FAILED bez metryk testów; nie ustalono przyczyny. Zgodnie z decyzją użytkownika pozostawiono do naprawy końcowej. Następny krok P02d.2: spójna walidacja ścieżek Node/Media, rozróżnienie pominiętych plików i niepełnego traversal oraz bezpieczne uzgodnienie przeniesień bez utraty powiązań. Szczegóły w [dzienniku](../../../changelog_2026_12_13.log).

## 18. BOOK-P02d.2 — bezpieczne uzgodnienie plików (13.12.2026)

Node [bdd49cf](https://github.com/serafin1367/alice-node/commit/bdd49cfa5357634e1f1049c79ac3fa919fdb4592): BookScanPaths, osobny walkFileTree bez FOLLOW_LINKS, sortowanie po faktycznych segmentach relatywnej ścieżki, zgodne reguły z BookScanRecord (legalne dwie kropki w nazwie, zakaz segmentów . i .., dwukropka, backslash, znaków kontrolnych, ścieżek pustych i powyżej 4096 znaków). Dotfiles/dotkatalogi są świadomie poza zakresem. Błędy odczytu, dowiązania, nieregularne pliki, niedozwolone ścieżki i zmiana typu kandydata zwiększają skipped; błąd root kończy skan. Kontrola ścieżki realnej przed i po odczycie, brak czyszczenia cache przy niepełnym skanie. Inne rodzaje bibliotek bez zmian.
Media [4c869a6](https://github.com/serafin1367/alice-microservices-media/commit/4c869a6e8a897c5e2490ae34a301fe2025c702f9), [8ae4570](https://github.com/serafin1367/alice-microservices-media/commit/8ae4570ba2ba7dd373f45fde62a5b9e311f8c38e): BookMoveReconciler i addytywne created_in_scan w book_file_scan_metadata. Uzgodnienie wyłącznie po pełnym niewznawianym skanie bez pominięć, zgodnych licznikach, w tej samej bibliotece; stary dostępny dotychczas rekord nieodnaleziony w skanie, nowy rekord faktycznie utworzony przez bieżący skan, identyczny SHA-256, rozmiar i format, dokładnie dwie indeksowane tożsamości hasha (także uwzględniając niedostępne). Blokady obu rekordów, introspekcja FK przez pg_constraint, blokada nieznanej struktury klucza lub powiązań nowego UUID poza jego migawką skanu; dodatkowe sprawdzenie kwarantanny, oznaczeń, uploadów oraz historii usunięcia. Aktualizacja migawki na starym UUID, usunięcie tylko przejściowego nowego rekordu DB i aktualizacja ścieżki starego w jednej transakcji; kontrola liczby zmienionych wierszy. Żaden fizyczny plik nie jest usuwany, stare powiązania publikacji pozostają. Niejednoznaczne, międzybiblioteczne lub powiązane kopie pozostają odrębne do ręcznej weryfikacji.

Weryfikacja: ponownie pobrano zapisane źródła, sprawdzono wpięcie helperów, ENABLED=false i bezwarunkową blokadę Node. Dodano 3 metody JUnit Node i 4 Media, dostosowano nową migawkę i przeciążenie queryForList w testach do zmienionego kontraktu. Nie uruchomiono Maven/JUnit, rzeczywistej migracji PostgreSQL, transakcji, testu współbieżności lub skanu Windows/Linux. Dotychczasowy CI Media 1467 SUCCESS 266/266 dotyczy P02d przed zmianami. Decyzje techniczne: nie scalać przypadków niejednoznacznych; wykluczyć ukryte katalogi oraz nieznane klucze z automatycznej obsługi. Introspekcja chroni deklarowane FK, nie dowolne przyszłe powiązania bez FK; należy je audytować w kolejnych etapach. Skan nie jest atomową migawką systemu plików i hash cache size/mtime nie dowodzi identyczności po zewnętrznej zmianie o tych samych parametrach. Przed aktywacją wymagana weryfikacja rzeczywistej pracy izolowanego parsera oraz uzgodnienia SQL. Nie uruchamiano środowisk, bez zmian Web, bez odblokowania BOOK.

Raport CI 2026-12-13T15:09:05.622982+00:00: alice/infra: 1468 62f52cf RUNNING; alice/Node: 1469 5fcf68e PENDING; alice/alice-web: 1458 be78a75 FAILED 254/264 [{"codes":["unclassified_failure"],"http_status":null,"job_id":4377,"job_name":"navigation-browser","primary_code":"unclassified_failure"},{"codes":["unclassified_failure"],"http_status":null,"job_id":4375,"job_name":"test","primary_code":"unclassified_failure"}]; alice/microservices/Media: 1467 f182ab4 SUCCESS 266/266. Naprawy zaległych błędów odłożone zgodnie z §13. Następny krok P02e — spójna integracja manual/daily/recovery, autoryzacji START/CHECK, kontraktu wyników i UI. Konfiguracja domyślnie wyłączona; nie deklarować gotowości ani aktywować na środowisku bez weryfikacji P02c.2 i P02d.2. Dziennik: [changelog](../../../changelog_2026_12_13.log).

## 19. BOOK-P02e — integracja aktywacji (13.12.2026)

Media [c7d13bf](https://github.com/serafin1367/alice-microservices-media/commit/c7d13bf64c26b2fff49d231914eced117a672d17): alice.media.book-scan-enabled / ALICE_MEDIA_BOOK_SCAN_ENABLED domyślnie false w controller, daily scheduler, recovery, gate i ingest. Preflight RPC dla BOOK przed utworzeniem jobu lub zwiększeniem próby, wymagany właściwy Node i gotowość protokołu 1. Komendy BOOK jawnie zawierają attempt/version; START/CHECK wiążą autoryzację z rzeczywistym rodzajem biblioteki, jej root_path oraz próbą. Ingest wymaga jawnego aktualnego attempt i protokołu. Diagnostyka DISABLED bez RPC, pozostałe statusy zależne od Node. Zachowano dotychczasowe anulowanie i obsługę legacy innych mediów. [c86415c](https://github.com/serafin1367/alice-microservices-media/commit/c86415c4fdb7dcd83a79c86fd2387a7a847efb68): wykluczenie rekordów BOOK z legacy stale-file cleanup do etapu P07 (podgląd i usuwanie), aby zachować UUID i powiązania.
Node [a4a30b0](https://github.com/serafin1367/alice-node/commit/a4a30b00431da13a06e72baf83d928046652feea), [8ebd689](https://github.com/serafin1367/alice-node/commit/8ebd6890c3599ae09b45954d09af59d3a0522a2e): osobny opt-in book-scan-enabled, domyślnie false, konfiguracja przykładowa; readiness zależna od opt-in, zgodna wersja komendy i jawna próba, rootPath w żądaniu autoryzacji; dostęp do plików nadal blokowany jeśli flaga false. Nie zmieniono rzeczywistej konfiguracji hosta.
Web [78b9b17](https://github.com/serafin1367/alice-web/commit/78b9b175cf25bccc99f658013e2800a976b2a739): Źródła i Zarządzanie bibliotekami mają jawne sprawdzenie gotowości na żądanie (nie generuje seryjnych RPC przy otwieraniu widoku); przycisk domyślnie nieaktywny, wymagane READY, scanEnabled=true, compatible=true, nodeReady=true, wersja 1. Statusy po polsku, ponowna kontrola po zleceniu, anulowanie w historii zarządzania, brak legacy cleanup dla BOOK. Aktualizacja wersji app.js/importu kreatora i testu kontraktu zmienianego widoku.
Infra: przekazanie ALICE_MEDIA_BOOK_SCAN_ENABLED do Media w szablonach compose develop i production, domyślnie false; .env.example false. Nie zmieniano faktycznych plików .env ani nie wdrażano środowisk.

Weryfikacja: kontrola źródeł i składni JS po pominięciu importów/eksportów (app.js, metadata-wizard.js) poprawna. Dodano 4 metody testowe Media i 2 Node oraz dostosowano asercje istniejącego testu BOOK do nowego kontraktu, nie naprawiano zaległych błędów CI. Brak kompilacji Java, pełnego CI nowych commitów, rzeczywistej migracji, RabbitMQ, browser testu i testu spakowanego procesu parsera Windows/Linux. Nie aktywowano żadnej biblioteki ani nie skanowano danych. Flagi domyślnie false po obu stronach; sama deklaracja READY nie dowodzi poprawności parsera. P02e kod integracji zapisany, aktywacja runtime wstrzymana do weryfikacji.

Raport CI 2026-12-13T15:40:44.837826+00:00: alice/infra: 1471 bec979e SUCCESS; alice/Node: 1470 bdd49cf FAILED [{"codes":["maven_home_permission_denied","docker_daemon_unavailable"],"http_status":null,"job_id":4424,"job_name":"test","primary_code":"maven_home_permission_denied"}]; alice/alice-web: 1458 be78a75 FAILED 254/264 [{"codes":["unclassified_failure"],"http_status":null,"job_id":4377,"job_name":"navigation-browser","primary_code":"unclassified_failure"},{"codes":["unclassified_failure"],"http_status":null,"job_id":4375,"job_name":"test","primary_code":"unclassified_failure"}]; alice/microservices/Media: 1472 8ae4570 SUCCESS 270/270. Wynik Media 1472 270/270 dotyczy P02d.2. Błędy Node i Web pozostawione do końca zgodnie z §13.

Następny krok P02f: kontrola kontraktów i dokumentacja scenariusza akceptacyjnego w kontrolowanym katalogu DEV, sprawdzenie flag, protokołu, rollback, weryfikacja izolacji procesu i SQL move. Wykonanie integracji/DEV po końcowym zaliczeniu wymaganych testów i odrębnej zgodzie na test środowiskowy zgodnie z polityką; bez blokowania dalszego kodowania P03 ze względu na zaległe CI. Nie włączać flag do tego czasu.

## 20. BOOK-P02f — kontrola i przygotowanie akceptacji (13.12.2026)

P02f: kontrola statyczna 25/25 (Media 12, Node/Web/Infra 13), izolowana emulacja attachBookScanCapability 6/6 (disabled, ready, wrong version, offline, failure, missing fields). Generator scripts/create-book-fixtures.py tworzy wyłącznie nowy katalog, 10 plików syntetycznych, 8 oczekiwanych rekordów BOOK, manifest SHA-256/size/role; lokalnie potwierdzono 8/8 hashy i rozmiarów, CRC ZIP/EPUB i odmowę istniejącego katalogu. Lokalny testowany blob Git 288a6cd974d8bc1becbcaa08a81bbc902aabbfa3 (sprawdzić identyczność zapisu). Nowa procedura BOOKS_P02_ACCEPTANCE.md: izolowany DEV, 13 scenariuszy A01–A13, read-only SQL, dowody i rollback. Żaden przypadek end-to-end nie został wykonany. Nie uruchamiano Alice, migracji, Maven/Playwright, nie zmieniano runtime ani flag. CI 15:51:28 UTC: Media 1474 c86415c SUCCESS 274/274; Node 1475 8ebd689 FAILED (maven_home_permission_denied, docker_daemon_unavailable); Web 1477 78b9b17 RUNNING; Infra 1476 bccc44b RUNNING. Zaległe naprawy P12. P02f przygotowanie zapisane, akceptacja runtime oczekuje; następny P03 (model katalogu i API, następnie Web).

[Procedura akceptacyjna](BOOKS_P02_ACCEPTANCE.md). Nie deklarować ukończonej akceptacji P02 ani włączać skanera bez wymaganej weryfikacji i zgody na DEV. Następny P03a: addytywny model katalogu i API publikacji, autorów, serii, kategorii i kandydatów; bez danych demonstracyjnych.

## 21. BOOK-P03a — model katalogu i API (13.12.2026)

Media [284d2be](https://github.com/serafin1367/alice-microservices-media/commit/284d2be7b76d88f46ba3c8a32a8aa95a296aab33): addytywny model katalogu — book_author, book_publication_author (kolejność), book_category (hierarchia), book_publication_category (pochodzenie DIRECTORY/MANUAL), book_favorite (wspólny profil Media). Indeksy oraz ograniczenia; unikalność nazwy kategorii w obrębie rodzica, brak globalnej unikalności tytułu, ISBN lub autora. Bez seedów i zmian istniejących danych. BookCatalogController pod /api/media/books: GET /publications (q, libraryId, nodeId, categoryId, authorId, seriesId, format, status, favorite, available, offset, limit), GET /publications/{id} (bibliografia, seria, autorzy, kategorie, kopie/role, ścieżka, rozmiar, SHA-256, dostępność, ostatnia kontrola źródła, ID okładki), GET /authors, /categories, /series, GET /candidates i /candidates/{fileId}, PUT /publications/{id}/favorite. Paginacja 1–100, stabilna kolejność tytuł/UUID, literalne wyszukiwanie nazw/metadanych, bez pełnotekstowego indeksowania książek. Filtry fizyczne dotyczą tej samej kopii PRIMARY. available oznacza dostępność w indeksie, nie żywy pomiar; accessible_primary_count i cover_file_id wykluczają źródła z ostatnią kontrolą FALSE, ale nie dowodzą dostępności teraz (NULL = nieznane). Szczegóły zachowują niedostępne kopie. Sugestie kandydatów wyprowadzane dynamicznie z niepowiązanych plików PRIMARY i aktualnej migawki SHA-256, jeden plik = jeden kandydat PENDING; zwracane segmenty katalogu jako category_hints. Brak automatycznego grupowania/zatwierdzania, importu kategorii lub edycji publikacji przed P04. Ulubione idempotentne, bez zmiany wersji bibliografii.

Weryfikacja: ponowny odczyt commitu i 11/11 kontroli statycznych: 7 GET/1 PUT, zgodność SHA, wykluczenie powiązanych kandydatów, wspólny zakres filtrów, kopie niedostępne, tylko ulubione zapisują dane, paginacja, literalne wyszukiwanie, 5 tabel, brak seedów, 8 nowych metod JUnit. Nie uruchomiono Maven/JUnit, PostgreSQL, migracji ani runtime. Kontrole źródłowe nie potwierdzają kompilacji, semantyki SQL ani zachowania współbieżności. Nie naprawiano zaległych CI. Raport 2026-12-13T16:52:06.785175+00:00: alice/infra: 1478 0f46b2c SUCCESS; alice/Node: 1475 8ebd689 FAILED [{"codes":["maven_home_permission_denied","docker_daemon_unavailable"],"http_status":null,"job_id":4440,"job_name":"test","primary_code":"maven_home_permission_denied"}]; alice/alice-web: 1477 78b9b17 FAILED 254/264 [{"codes":["unclassified_failure"],"http_status":null,"job_id":4450,"job_name":"navigation-browser","primary_code":"unclassified_failure"},{"codes":["unclassified_failure"],"http_status":null,"job_id":4448,"job_name":"test","primary_code":"unclassified_failure"}]; alice/microservices/Media: 1474 c86415c SUCCESS 274/274. Brak zmian Node/Web i konfiguracji rzeczywistej; runtime BOOK nadal domyślnie false.

Następny krok: P03b: produkcyjna integracja menu, katalogu publikacji, autorów/kategorii/serii, ulubionych, widoku kandydatów i szczegółów w Alice Web z API. Puste stany i offline, bez danych demo i bez udawania gotowego czytnika/okładki z pliku. P04: operacje tworzenia/edycji publikacji, potwierdzanie zgodności formatów, import hierarchii i korekta kategorii/autorów/serii, wersjonowanie oraz walidacja cykli. P07/P08: bezpieczne pobieranie/okładka/czytanie.

## 22. BOOK-P03b — katalog i szczegóły w Web (13.12.2026)

Web [84f7da2](https://github.com/serafin1367/alice-web/commit/84f7da2f532a2d9e5e30490be006b5e0c9f3a04f): nowy books.js/books.css, sześć rzeczywistych widoków Media (Książki/Biblioteka, Autorzy, Kategorie, Serie wydawnicze, Ulubione, Kandydaci), integracja DOM, routingu i wspólnego sidebar shell.js. Prototyp pozostaje historycznym plikiem, ale menu i Kreator metadanych kierują do rzeczywistego API /books; żadnych fikcyjnych rekordów. Kafelki/lista, q, biblioteka/Node, format, dostępność indeksu, status metadanych, paginacja 30, filtrowanie autor/kategoria/seria przez paginowane słowniki. Ulubione PUT wspólnego profilu, nie zapisują bibliografii. Szczegóły publikacji: autorzy, ISBN, wydawca, rok, język, seria/tom/wydanie, kategorie, opis, powiązane pliki/role/format/ścieżki/rozmiary/SHA-256 i status ostatniej kontroli źródła, również offline. Kandydaci z aktualnych sugestii lokalnych, pochodzenie pól i category_hints. Okładka wyłącznie placeholder z informacją o powiązaniu; nie ma streamu, czytnika ani pobierania przed P07–P09. Puste i błędne stany, ponowienie zapytania, kontrola generacji i odłączenia widoku, renderowanie tekstowe bez innerHTML. [779c21a](https://github.com/serafin1367/alice-web/commit/779c21ae8f1a2d7ab10f3b1de9c8fbb39b885471): zachowanie filtrów publikacji przy powrocie ze szczegółów. [09270ef](https://github.com/serafin1367/alice-web/commit/09270efa24843cb671985ee838dc53f6e3d78d29): ogólny widok plików i wyszukiwarka przekierowują BOOK do katalogu zamiast odtwarzacza audio/wideo, wykluczenie BOOK z kolejki wyników, wspólne cache keys 20261213-book-p03b-2. Widok szczegółów wewnątrz SPA; opcjonalny link wejściowy ?view=books&book=UUID lub ?view=books-candidates&book=UUID. Nie dodano odrębnej obsługi browser history dla szczegółów.

Weryfikacja: ponownie pobrano aktualne źródła; składnia czterech plików JS po pominięciu importów/eksportów OK; cztery asercje źródłowe nowego tests/books-catalog.test.mjs PASS w izolowanym V8; piąta kontrola bookQuery (dokładnie skopiowana funkcja) PASS w lokalnym Node z natywnym URLSearchParams. Pierwsze uruchomienie w V8 nie miało URLSearchParams, nie był to błąd produktu. Nie wykonano kompletnego testu Node/Playwright ani przeglądarki, realnego API, migracji czy wdrożenia. Raport 2026-12-13T17:11:39.962494+00:00: alice/infra: 1479 8dec18c SUCCESS; alice/Node: 1475 8ebd689 FAILED [{"codes":["maven_home_permission_denied","docker_daemon_unavailable"],"http_status":null,"job_id":4440,"job_name":"test","primary_code":"maven_home_permission_denied"}]; alice/alice-web: 1477 78b9b17 FAILED 254/264 [{"codes":["unclassified_failure"],"http_status":null,"job_id":4450,"job_name":"navigation-browser","primary_code":"unclassified_failure"},{"codes":["unclassified_failure"],"http_status":null,"job_id":4448,"job_name":"test","primary_code":"unclassified_failure"}]; alice/microservices/Media: 1480 284d2be SUCCESS 282/282. Media 1480 dla P03a SUCCESS 282/282 w odczytanym raporcie 17:07:36 UTC. Zaległych błędów CI nie naprawiano. Flagi BOOK runtime pozostają false. P03a/b kod zapisany, pełna akceptacja katalogu oczekuje.

Następny krok: BOOK-P04a — zapis transakcyjny publikacji i zatwierdzanie lokalnych kandydatów (API, walidacja SHA i wersji, świadome tworzenie/powiązanie plików, autorzy, serie i hierarchia kategorii, bez automatycznego scalania). P04b — właściwy Kreator metadanych w Web, korekty, role, rozdzielanie i łączenie po potwierdzeniu. Dopiero później P05.
