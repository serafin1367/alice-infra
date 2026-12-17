# Alice Media 2.0 — wspólny katalog, Node i Alice Web

17.12.2026 · Kierunek zatwierdzony przez właściciela projektu. Model, kolejność i kryteria poniżej mają status **zaproponowane**. Dokument nie oznacza wdrożenia.

## Decyzja i pierwszy rezultat

**MEDIA2-01.** Alice Media zostaje w Javie i Spring Boot. PostgreSQL pozostaje źródłem danych katalogu. Przenosimy całego Alice Node do Pythona w istniejącym repozytorium. Alice Web dostaje wspólne komponenty i zachowuje widoki właściwe dla danego medium. Odkładamy pomysł przepisania usługi Media na FastAPI. Nie zmieniamy zasad [backlogu](BACKLOG.md), [rozwoju Media](DEVELOPMENT.md) ani [książek](BOOKS_SPEC.md).

**Pierwszy rezultat użytkowy** to jedna zakładka „Pliki i wersje” w szczegółach książki i utworu. Dla książki pokaże PDF, EPUB i okładkę. Dla utworu pokaże MP3, FLAC i teledysk. Każdy wiersz wskaże rolę, format, źródło, host, rozmiar i dostępność. Zaczynamy od odczytu istniejących danych. Pierwsze wydanie nie zapisuje powiązań, nie scala pozycji i nie przenosi plików.

Dlaczego te dwa przypadki? Książki mają kilka ról pliku, muzyka ma warianty i status dopasowania. Jeżeli jeden model i jeden komponent zachowają obie semantyki, będzie można rozszerzyć je na odcinki i pozostałe zasoby. Node nie musi ponownie skanować bibliotek, żeby pokazać już zapisane relacje.

## Podział odpowiedzialności

| Komponent | Odpowiedzialność | Granica |
|---|---|---|
| Media, Java | Katalog, relacje, uprawnienia użytkownika, rozpoznawanie, historia, zadania, wybór wersji i API | Dostęp do plików za pośrednictwem właściwego Node |
| Node, Python | Lokalna kontrola ścieżek, tożsamość pliku, odczyt, skan, SHA-256, ekstrakcja, renderowanie, operacje dyskowe | Bez bezpośredniego dostępu do tabel Media i bez samodzielnego zatwierdzania dopasowań |
| Node Manager | Rejestr hostów, heartbeat, możliwości, kierowanie poleceń ogólnych | Stan hosta nie przesądza o dostępności konkretnego pliku lub silnika mowy |
| Alice Web | Nawigacja, prezentacja, świadome decyzje użytkownika, zachowanie stanu widoku | Bez bezpośredniej komunikacji z RabbitMQ i bez konstruowania ścieżek do odczytu |
| RabbitMQ | Transport istniejących poleceń, odpowiedzi i zdarzeń | Nie zastępuje historii operacji w bazie |

## MEDIA2-02. Model katalogu

Rozdzielamy pozycję katalogową, fizyczny plik i rolę powiązania. Biblioteka określa źródło oraz reguły skanowania. Typ techniczny pliku jest niezależny od rodzaju biblioteki. Teledysk MP4 może należeć do utworu w bibliotece muzycznej.

| Pojęcie | Stan obecny | Proponowana ewolucja |
|---|---|---|
| Źródło | media_library | Zachować ID, Node, katalog i rodzaj. Utrzymać zakaz nakładania katalogów na tym samym Node |
| Plik | media_file | Zachować media_file.id używane jako file_id, powiązanie z biblioteką, ścieżkę, rozmiar, mtime, dostępność, SHA-256 i identyfikator ostatniego skanu |
| Pozycja | book_publication, music_track, anime_episode | Najpierw wspólna projekcja z kluczem (rodzaj, dotychczasowe ID). Docelowo media_item z trwałym ID i jednoznaczną mapą źródłową |
| Wariant lub załącznik | book_publication_file, music_track_media, anime_episode_file | Wspólna projekcja, później media_item_file z rolą, wariantem, statusem i preferencją. Zachować wielokrotne role |
| Plik jeszcze nierozpoznany | media_file bez zaakceptowanego przypisania | Widoczny jako kandydat. Nie tworzyć automatycznie nowego dzieła dla każdego pliku |
| Informacje dziedzinowe | Serie książek, odcinki, znaczniki intro i outro, tagi muzyczne | Zachować szczegółowe tabele i reguły. Wspólne pola wyodrębniać po potwierdzeniu semantyki |

### Reguły migracji powiązań

- Dla książek zachować każdy zestaw publication_id, file_id, role. PRIMARY, COVER, DESCRIPTION, ATTACHMENT i ARCHIVE muszą pozostać rozróżnialne. Wiele PRIMARY jest dopuszczalne.
- Dla muzyki zachować track_id, file_id, variant_type, match_status i is_preferred. SUGGESTED nie może stać się CONFIRMED ani MANUAL. Warianty koncertowe i teledyski pozostają rozróżnialne.
- Dla anime użyć logical_episode_id. Brak przypisania trafia do raportu. Zachować serie, sezony, zakresy odcinków, postęp i znaczniki właściwe dla danego montażu.
- Dla filmów i zdjęć najpierw ustalić granice pozycji na danych. Nie łączyć automatycznie na podstawie tytułu, nazwy pliku czy daty wykonania.
- SHA-256 rozpoznaje identyczne bajty. Kopie zachowują własne file_id. Na jednym Node to kandydaci na duplikaty, między Node to kopie zapasowe. Różne formaty można przypisać do jednej pozycji mimo różnych skrótów.
- Nie zmieniać automatycznie identyfikatorów w playlistach, sesjach odtwarzania i kwarantannie. Playlista może wskazywać konkretny wariant. Postęp w sekundach, numer strony PDF i pozycja EPUB wymagają różnych jednostek.
- Nie usuwać danych po niepełnym skanie. Rozróżnić brak źródła, plik niedostępny, kwarantannę i trwałe usunięcie. Zachować historię usunięć i wyjątki dla ponownie wykrytych plików.

## MEDIA2-03. Pierwsza zmiana w Javie i PostgreSQL

1. W repozytorium Media utworzyć testowe dane książki i utworu. Dodać przypadki dwóch plików PRIMARY, wspólnej okładki, propozycji teledysku, preferowanego FLAC, kopii na innym Node i pliku niedostępnego.
2. Przygotować w Javie dwa odczyty przez wspólny interfejs. Oba zwracają ten sam zestaw danych dla szczegółów pozycji. Na tym etapie wystarczą istniejące tabele i zapytania. Zbierać dane całego widoku bez osobnego wywołania do Node dla każdego wiersza.
3. Dodać odczyt HTTP obok istniejących endpointów. Web przekazuje rodzaj i ID pozycji. Wynik zawiera ID pliku, rolę, wariant, status dopasowania, preferencję, format, nazwę biblioteki, host, rozmiar, dostępność oraz dozwolone akcje. Brak pola właściwego tylko muzyce oznacza brak zastosowania. Po stronie Media sprawdzać uprawnienia także przy wykonaniu akcji.
4. Porównać zestawy powiązań w obu kierunkach, łącznie z rolami i stanami. Samo porównanie liczby rekordów nie wykrywa zamiany plików. Zmierzyć liczbę zapytań i czas odpowiedzi na kopii danych develop. Zachować wynik jako punkt odniesienia.
5. Udostępnić zakładkę pod przełącznikiem w Web. Wyłączenie przywraca poprzedni widok. Ten etap kończy się bez DDL, masowych aktualizacji i przebudowy indeksów plików.

**Kryterium odbioru** — dla obu rodzajów zasobów różnica zestawów jest pusta, wszystkie dotychczasowe ID pozostają poprawne, propozycje są wyraźnie oznaczone, a otwarcie widoku nie wywołuje skanu. Użytkownik może wrócić do listy bez utraty filtrów i odtwarzania.

### Kolejny etap zmiany schematu

Po sprawdzeniu projekcji dodać wersjonowaną migrację rozszerzającą schemat w repozytorium Media. Wprowadzić media_item, mapowanie dotychczasowych ID i media_item_file. Wymagać unikalności źródła migracji, kluczy obcych i zachowania wszystkich ról. Unikać kaskady usuwającej plik po usunięciu pozycji. Ustalić zakres preferencji przed dodaniem reguły unikalności.

Przed migracją wykonać kopię i próbę odtworzenia. Przenosić dane partiami z punktem wznowienia. Drugie uruchomienie nie może dodać duplikatów. Przez okres przejściowy dotychczasowe tabele pozostają źródłem zapisu. Aktualizować nowe powiązania w tej samej transakcji i uzgadniać zmiany powstałe podczas przenoszenia. Porównać stare i nowe odczyty, wykazać osierocone rekordy, sprawdzić statystyki, playlisty, ulubione i historię.

Przełączać odczyty osobno dla każdego rodzaju. Powrót przed przełączeniem zapisu polega na wyborze starego odczytu. Przed zmianą właściciela zapisu wymagana jest sprawdzona synchronizacja wsteczna albo procedura odtworzenia z uwzględnieniem nowych zmian. Usuwanie starych struktur stanowi odrębne zadanie po zakończeniu okresu zgodności.

## MEDIA2-04. Wspólne mechanizmy

| Mechanizm | Wspólna część | Co pozostaje specyficzne |
|---|---|---|
| Skanowanie | Przebieg zadania, autoryzacja, wznowienie, partie, wykrycie zmian, postęp | Klasyfikatory, reguły BOOK v1, metadane źródłowe |
| Metadane | Kandydat, źródło, wartość pola, ręczna korekta, potwierdzenie i historia | ISBN i wydanie, MBID i utwór, AniList i sezon, EXIF |
| Obrazy | Ograniczenia, pamięć podręczna, rozmiar, unieważnienie po zmianie źródła | Okładka z tagów, strona PDF, zdjęcie, kadr wideo |
| Odczyt | Weryfikacja dozwolonego katalogu, zakres bajtów, wykrycie zmiany pliku | BOOK_CONTENT wymaga dodatkowych danych identyfikacyjnych, READ zachowuje własny kontrakt |
| Operacje na plikach | ID operacji, rejestr stanu, ponowienia, audyt | Uprawnienia i skutki zapisu tagów, przesłania, przeniesienia, odtworzenia i usunięcia |

Potwierdzonych pól nie zastępuje ponowne rozpoznanie. Ocenę podobieństwa oddzielić od potwierdzenia użytkownika. Nie używać cache SHA-256 jako jedynego dowodu przed usunięciem. Zachować decyzję użytkownika przy operacjach trwałych oraz kontrolę kopii przy przenoszeniu między wolumenami.

Nie zmieniać od razu nazw komunikatów. W Pythonie wspólne funkcje obsługują dotychczasowe nazwy przez adaptery. W Javie wspólna obsługa cyklu skanu może stopniowo zastąpić powtarzające się fragmenty MediaIngest i BookScanIngest. Zachować specyficzne walidatory. Kontrakty sprawdzać na tych samych przykładach JSON w obu językach, w tym dla anulowania, starej próby, błędnej ścieżki, zmiany pliku i ponownego dostarczenia. Zmianę transportu dużych plików oceniać osobno po pomiarach odtwarzania.

## NODE2-01. Cały agent Python

Rdzeń ma uruchamiać się bez bibliotek multimediów, FFmpeg i OCR. Rozdzielić konfigurację hosta, transport, rejestr poleceń, zasady dostępu i moduły wykonawcze. Włączanie Media nie nadaje uprawnień Git ani dostępu do ogólnego systemu plików. Każdy moduł zgłasza tylko dostępne funkcje. Zatrzymanie lub restart workera nie może zatrzymywać heartbeat.

| Obszar | Stan w przeglądanej wersji | Zadanie i kryterium odbioru |
|---|---|---|
| Konfiguracja, rejestracja i telemetria | Python ma rdzeń i obsługę RabbitMQ | Porównać ustawienia i zmienne środowiskowe, ONLINE, heartbeat, OFFLINE, ponowienie po zerwaniu połączenia i konflikt ID |
| PING, SYSTEM_INFO | Kod Python istnieje | Zachować odpowiedzi Node Managera, metryki hosta, dysków, wersję środowiska i wykrywanie głosów Windows |
| READ_FILE, LIST_DIRECTORY, FIND_FILES | Kod Python istnieje | Porównać limity, UTF-8, odmowy, brak uprawnień, dowiązania i długotrwałe operacje na obu systemach |
| SPEECH_CONFIGURE | W Javie jest wykonawca, w Pythonie jest odczyt konfiguracji | Przenieść walidację, zapis ustawień silników do odrębnego pliku i odświeżenie bez restartu. Sprawdzić błędny zapis i odtworzenie po restarcie |
| GIT_STATUS, GIT_DIFF_SUMMARY | Wykonawcy Java poza rdzeniem Python | Zachować listę dozwolonych repozytoriów, format wyniku i brak zmian po odczycie. Testować na repozytorium tymczasowym |
| GIT_CREATE_COMMIT | Java obsługuje listę plików i wariant bez listy | Osobny etap zapisu. Brak listy w Javie oznacza git add -A. Sprawdzić też wcześniej przygotowane zmiany, zgodę na zakres, ponowienie po utracie odpowiedzi i brak push. Nie rozszerzać uprawnień przez domyślne włączenie |
| Obsługa poleceń | Wspólna koperta z ID i terminem ważności | Odrzucać inne ID hosta i przeterminowane zlecenia. Dla zapisu przechować wynik po ID operacji i obsłużyć ponowienie bez drugiego skutku |
| Instalacja i eksploatacja | Uruchamianie Pythona z parametrami | Sprawdzić start jako usługa na Windows i Linuksie, logi bez sekretów, diagnostykę, aktualizację, kontrolowane zatrzymanie i powrót do poprzedniego agenta |

Wykrycie głosu albo zapis konfiguracji silnika nie potwierdza gotowości STT/TTS. Przed przełączeniem zestawić konsumentów kolejek Speech, narzędzi i pozostałych integracji z rzeczywistymi procesami. Zachować osobne workery tam, gdzie odpowiadają za wykonanie zadań. Lista NodeCommand nie obejmuje wszystkich listenerów RabbitMQ.

### NODE2-02. Kolejność dla modułu Media

1. Oddzielić wspólne mechanizmy obsługi plików i RPC od nazw związanych z BOOK. Zachować obecne przełączniki i testy. Przenieść wspólne zachowanie raz, a reguły rozróżniać według rodzaju żądania.
2. Zweryfikować z usługą Java skan, wznowienie, metadane, indeks SHA-256, odczyt zakresów, okładki i miniatury. Osobno sprawdzić Windows i Linux oraz brak dostępu do katalogów poza konfiguracją.
3. Dokończyć VIDEO_TRACKS, VIDEO_SUBTITLE_VTT i cykl AUDIO_AAC. Sprawdzić przewijanie, zmianę języka, anulowanie, usunięcie plików tymczasowych i odtwarzanie na TV.
4. Przenieść WRITE_MUSIC_TAGS, ANIME_EXPORT i przesyłanie plików. Po zmianie zawartości unieważniać indeks i pochodne obrazy. Zweryfikować odmowę zapisu, konflikt wersji i odzyskanie kopii.
5. Oddzielnie przetestować kwarantannę, odtworzenie i trwałe usunięcie na kopiach, również między wolumenami. Przerwanie kopiowania nie może usunąć oryginału.
6. Zestawić wszystkie kolejki Java z mapą wykonawców Python i ich klientami. Dopiero po sprawdzeniu zgodności przenieść ID hosta. Wyłączyć starego konsumenta przed włączeniem nowego. W razie wycofania najpierw zatrzymać Pythona, sprawdzić niedokończone operacje, następnie przywrócić Javę.

## WEB2-01. Jak zmieni się Alice Web

Pierwsza wersja zmienia szczegóły dwóch typów pozycji. Menu, odnośniki, odtwarzacz i dotychczasowe listy pozostają dostępne. Docelowo większość wspólnych ekranów Media otrzyma jednakowy układ i obsługę działań. To nie wymaga wymiany całej aplikacji ani zmiany technologii frontendu.

| Obszar | Wspólne zachowanie | Elementy zachowane |
|---|---|---|
| Biblioteka i wyszukiwanie | Wybór źródła, filtry dostępności i typu, sortowanie, lista lub siatka, zapamiętanie stanu | Drzewo katalogów muzyki, galerie, serie książek i sezony anime |
| Szczegóły pozycji | Nagłówek, grafika, główna akcja, informacje, pliki i wersje, metadane, historia | Czytnik książek, lista odcinków, ścieżki audio i napisy, EXIF |
| Rozpoznawanie | Porównanie obecnej i proponowanej wartości, źródło, zatwierdzenie pola, wycofanie | Właściwe dla rodzaju pola i zewnętrzni dostawcy |
| Zarządzanie plikami | Wspólne zaznaczanie, wynik dla każdego wiersza, odświeżenie zmienionych pozycji | Rozdzielenie duplikatów, backupów, kwarantanny i historii trwałych usunięć |
| Źródła i zadania | Stan hosta, możliwości, postęp, błąd, wznowienie | Jedna definicja źródła i właściwe opcje skanera |
| Hosty poza Media | „Pamięć procesu”, nazwa środowiska i wersja, widoczność dostępnych komend | Pola JVM tylko dla Javy, rozróżnienie konfiguracji mowy i działającego workera |

**Test widoku.** Podczas odtwarzania muzyki otworzyć szczegóły książki, zmienić filtr, przejść do plików i wrócić. Muzyka nadal gra, stan listy i przewijanie są zachowane. Niedostępny wariant pozostaje widoczny z uzasadnieniem. Powtórzenie operacji nie dodaje drugi raz tego samego pliku do playlisty.

## Kolejność prac i odpowiedzialność

| Kolejność | Repozytorium | Dostarczany rezultat |
|---|---|---|
| 1 | alice-microservices-media | MEDIA2-03, dane testowe i porównanie dwóch odczytów, bez zmian schematu |
| 2 | alice-web | WEB2-01, pilotaż zakładki w książkach i muzyce z możliwością wyłączenia |
| Równolegle od początku | alice-node i alice-microservices-node-manager | NODE2-01, macierz poleceń i testów, następnie SPEECH_CONFIGURE oraz odczyt Git |
| 3 | alice-microservices-media | MEDIA2-02, rozszerzenie schematu, próbna migracja, raport rozbieżności i próba wycofania |
| 4 | Media, Node, Web | MEDIA2-04 i NODE2-02, kolejne funkcje i typy mediów z niezależnym odbiorem |
| 5 | alice-infra i repozytoria komponentów | Wdrożenie na develop, testy integracyjne, pilotaż jednego hosta, dopiero potem decyzja o wyłączeniu Java Node |

Przed wdrożeniem ustalić na danych, czy preferowany wariant jest wspólny dla wszystkich urządzeń, czy zależy od klienta. Do tego czasu zachować obecne is_preferred. Podobnie zachować dotychczasową semantykę playlist i jednostek postępu. Projekt nie wprowadza nowych rodzajów bibliotek bez osobnej decyzji.

## Podstawa przeglądu

Przegląd statyczny obejmuje schema.sql, klasy MediaIngest i MediaController, NodeCommand i wykonawców Git oraz Speech, Python node_core i adaptery Media, menu Web oraz opis integracji Node Managera. Stan kodu nie potwierdza stanu wdrożenia. Szczegóły endpointów, migracje SQL, testy i konfigurację utrzymujemy lokalnie zgodnie ze [standardem dokumentacji](../../standards/DOCUMENTATION.md).

- [alice-microservices-media · aed2b4bf](https://github.com/serafin1367/alice-microservices-media/tree/aed2b4bf4d45fe42ef0c16e0d3f26bd0414f0e62)
- [alice-node · 4845c499](https://github.com/serafin1367/alice-node/tree/4845c49977b9dfda7a9f409ff151fe90dfc4537e)
- [alice-web · 009785f3](https://github.com/serafin1367/alice-web/tree/009785f361b238f6608bc95e05403903fbc8229b)
- [alice-microservices-node-manager · fa9496b9](https://github.com/serafin1367/alice-microservices-node-manager/tree/fa9496b98d05e4b09387c0c09c609715dae4e7a3)

Powiązane dokumenty obejmują [specyfikację BOOK](BOOKS_SPEC.md), [audyt Media i Node](../../audits/MEDIA_NODE_2026-12-11.md) i [zakres Web oraz Desktop](../../decisions/WEB_DESKTOP_SCOPE.md).
