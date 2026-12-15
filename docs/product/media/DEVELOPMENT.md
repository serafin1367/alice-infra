# Alice Media — wymagania rozwojowe P1–P12

> Centralny rejestr wymagań i decyzji, 2026-12-11. Identyfikatory odnoszą się do listy pomysłów z 03–04.12, nie do P1–P4 pierwotnego [backlogu](BACKLOG.md). Wymagania nie są potwierdzeniem wdrożenia. Szczegóły historyczne, API, migracje i commity: [dokumentacja techniczna Media](https://github.com/serafin1367/alice-microservices-media/blob/main/docs/ALICE_MEDIA_DEVELOPMENT_IDEAS.md).

## Bieżące zadanie — 13.12.2026

**Książki (BOOK)** — zatwierdzone K1–K14, BOOK-P01, P02a–e wraz z P02c.2 i P02d.2 zapisane; P02f przygotowanie zakończone; P03a model/API zapisane; P03b katalog Web zapisany; P04a API zapisane; P04b Kreator zapisany; P04c.1 backend zapisany; P04c.2 Web zapisany; następny P04c.3, runtime wyłączony, CI do końcowej weryfikacji. [Specyfikacja i plan implementacji](BOOKS_SPEC.md). Identyfikatory BOOK-Pxx są niezależne od poniższych historycznych P1–P12.

| ID | Stan decyzji / realizacji |
| --- | --- |
| P1 | Zatwierdzone; kod etapów 1–4 odnotowany, testy niepotwierdzone |
| P2 | Zatwierdzone; kod pierwszego etapu odnotowany, do weryfikacji |
| P3 | Odłożone (podobieństwo treści, nie duplikaty SHA-256) |
| P4 | Odrzucone |
| P4a | Zatwierdzone; kod pierwszej wersji odnotowany, do weryfikacji |
| P5 | Zatwierdzone; kod etapów 1–2 odnotowany, do weryfikacji |
| P6 | Zatwierdzone; kod odnotowany, do weryfikacji |
| P7 | Odłożone w tej roadmapie; stan istniejących funkcji do audytu |
| P8 | Wycofane; stan cofnięcia kodu do weryfikacji |
| P9 | Pominięte; pozostawić istniejący mechanizm |
| P10–P12 | Odłożone |

### P1. Rejestr niechcianych plików

Weryfikacja SHA-256 podczas skanowania i porównywanie z historią trwałych usunięć. Ostrzeganie o ponownym pojawieniu się pliku, możliwość ignorowania lub przeniesienia do kwarantanny. Wykorzystać tabelę `media_deleted_file_history` oraz istniejący mechanizm kwarantanny. Politykę automatycznych operacji uzgodnić przed implementacją.

### P2. Centrum zarządzania bibliotekami

Wspólny dashboard zawierający liczbę plików, zajętą przestrzeń dyskową, duplikaty, brakujące metadane, niedostępne źródła, pliki w kwarantannie i historię skanowania. Umożliwić przejście od podsumowania do odpowiedniego widoku szczegółowego.

- Lokalizacja: Media → Narzędzia → Zarządzanie bibliotekami.

- Cztery główne liczniki: liczba plików, zajęta przestrzeń, duplikaty i kwarantanna.

- Zestawienie bibliotek: liczba plików, rozmiar, duplikaty, kompletność (jeżeli dotyczy), brakujące metadane, dostępność źródeł i ostatnie skanowanie.

- Sekcja „Problemy wymagające uwagi”: niekompletne serie anime, duplikaty, brakujące metadane, ponownie wykryte usunięte pliki (integracja z P1) i niedostępne źródła.

- Klikalne liczniki i pozycje problemów prowadzą do odpowiednich list z ustawionymi filtrami.

- Filtrowanie według hosta, źródła i biblioteki, stan dostępności Alice Node, historia i postęp aktywnych skanowań, ręczne uruchamianie skanowania oraz automatyczne odświeżanie statystyk.

### P3. Inteligentne wykrywanie duplikatów

Rozpoznawanie nie tylko plików identycznych bajtowo, ale także tych samych zdjęć w różnych rozdzielczościach, utworów w MP3 i FLAC oraz różnych wersji odcinków anime. Rozróżniać identyczność SHA-256 i podobieństwo treści; podobieństwo nie jest podstawą do automatycznego usuwania plików.

### P4. Inteligentne playlisty

Automatycznie generowane playlisty według gatunku, wykonawcy, roku wydania, liczby odtworzeń, oceny lub daty ostatniego odsłuchania. Kryteria dotyczące historii odtwarzania zależą od P5.

### P4a. Spersonalizowane rekomendacje anime

- Uzgodnione z użytkownikiem: stosować jedną skalę osobistych ocen anime od 1 do 5, bez osobnego serduszka lub listy ulubionych. Ocena jest głównym jawnym sygnałem preferencji; historia i postęp oglądania pozostają dodatkowymi sygnałami. Brak oceny nie oznacza oceny negatywnej.

- Uzgodnione z użytkownikiem: rekomendacje mają być osobną podstroną Alice Web w module Media → Anime → Rekomendacje. Menu Anime rozwinąć na co najmniej dwie pozycje: „Biblioteka” (dotychczasowy widok katalogu anime) oraz „Rekomendacje” (spersonalizowane propozycje). Na stronie rekomendacji pokazywać uzasadnienie każdej propozycji, dostępność w bibliotece i przejście do szczegółów lub odtwarzania. Oddzielić kontynuacje od nowych rekomendacji; unikać proponowania obejrzanych odcinków jako nowych.

- Uzgodnione z użytkownikiem: rekomendacje obejmują również anime spoza biblioteki. Każda rekomendacja musi wyraźnie wskazywać dostępność: „W bibliotece” albo „Brak w bibliotece”. Tytuły spoza biblioteki nie mogą sugerować możliwości lokalnego odtwarzania. Jeżeli nie można wiarygodnie ustalić dostępności, oznaczyć ją jako nieustaloną zamiast błędnie deklarować brak.

- Uzgodnione z użytkownikiem: algorytm uwzględnia gatunki anime (np. fantasy, horror) i na podstawie osobistych ocen oraz historii oglądania wyznacza profil preferencji gatunkowych. Rekomendować częściej tytuły z preferowanych gatunków, ograniczać rekomendacje gatunków ocenianych negatywnie; uwzględniać wszystkie gatunki przypisane do tytułu.

- Uzgodnione z użytkownikiem: nie wprowadzać ręcznego wykluczania gatunków; preferencje gatunkowe mają wynikać automatycznie z ocen i historii oglądania.

- Uzgodnione z użytkownikiem: kolejne nieobejrzane sezony i bezpośrednie kontynuacje anime ocenionych przez użytkownika na 4 lub 5 w skali 1–5 mają zawsze wyższy priorytet rekomendacji niż zupełnie nowe serie, niezależnie od dostępności w bibliotece. Zachować oznaczenia dostępności.

- Uzgodnione z użytkownikiem: nie dodawać przycisku „Nie interesuje mnie” ani ręcznego ukrywania konkretnych rekomendacji; ranking opierać na uzgodnionych sygnałach preferencji.

- Uzgodnione z użytkownikiem: lista „Chcę obejrzeć” jest pomysłem na przyszłe rozszerzenie P4a, odłożonym poza bieżący zakres realizacji (2026-12-03). Koncepcja: zapisywanie interesujących anime na później, także spoza biblioteki, aktualizacja oznaczenia dostępności po dodaniu do biblioteki. Po obejrzeniu serii proponowane oznaczenie jako obejrzana lub usunięcie z aktywnej listy; szczegóły do ustalenia przy powrocie do pomysłu. Nie implementować w pierwszej wersji P4a.

- Uzgodnione z użytkownikiem: w pierwszej wersji P4a informować o pojawieniu się nowych sezonów i bezpośrednich kontynuacji anime ocenionych na 4 lub 5. Wykorzystać istniejący centralny system powiadomień Alice Time Coordinator (`alice-microservices-time_coordinator`) oraz jego istniejący interfejs w Alice Web; nie tworzyć oddzielnego systemu powiadomień w Media ani nowego interfejsu powiadomień. Alice Media wykrywa nowe kontynuacje na podstawie aktualizowanych metadanych i publikuje zdarzenia przez istniejący kontrakt RabbitMQ Time Coordinator (domyślnie exchange `notifications.exchange`, routing key `notifications.created`). Przed implementacją zweryfikować aktualny kontrakt komunikatu, konfigurację obu środowisk oraz sposób adresowania powiadomień do właściwego użytkownika. Powiadomienia obejmują również tytuły spoza biblioteki.

### P5. Statystyki odtwarzania

Najczęściej słuchane utwory i wykonawcy, czas słuchania muzyki, historia odtwarzania oraz liczba obejrzanych odcinków i filmów.

- Uzgodnione z użytkownikiem (2026-12-03): uproszczone statystyki muzyki, bez trwałego rejestrowania każdego odsłuchania jako osobnego zdarzenia z datą, godziną i przebiegiem sesji. Preferować liczniki zbiorcze per utwór. Dla każdego utworu przechowywać zbiorczą liczbę odtworzeń, liczbę pominięć, łączny rzeczywisty czas słuchania oraz datę ostatniego odtworzenia. Uzgodniony próg zaliczenia odtworzenia: co najmniej 50% długości utworu faktycznie odsłuchane w ramach jednego odtworzenia. Nie zaliczać samego przewinięcia ani czasu pauzy. Licznik odtworzeń zwiększać najwyżej raz na dane odtworzenie. Uzgodniona definicja pominięcia: ręczne przełączenie utworu przed faktycznym odsłuchaniem 50% jego długości zwiększa licznik pominięć. Samo zatrzymanie odtwarzacza lub pauza nie są pominięciem; przełączenie po osiągnięciu progu 50% również nie zwiększa tego licznika. 

- Uzgodnione z użytkownikiem (2026-12-03): dla anime i filmów uwzględniać liczbę obejrzanych odcinków, ukończonych serii i filmów, rzeczywisty czas oglądania oraz ponowne obejrzenia, w tym liczbę ponownych ukończeń całego anime. Wykorzystać istniejące dane o stanie obejrzenia i postępie wideo; przed implementacją sprawdzić aktualny model i kod Media/Web, nie tworzyć równoległego mechanizmu statusu obejrzenia i nie zerować istniejących danych. Rozróżniać liczbę unikalnych obejrzanych pozycji od liczby ukończonych odtworzeń; nie zaliczać ponownie samego wznowienia, odświeżenia ani powtórnego zapisu statusu. Propozycja do doprecyzowania: nowe pełne przejście wszystkich wymaganych odcinków serii zalicza jedno ponowne obejrzenie; zachować zgodność z istniejącą definicją ukończenia wideo. Historycznych liczników ponownych obejrzeń ani czasu oglądania nie wyprowadzać z samego statusu obejrzenia, jeśli nie ma potrzebnych danych.

- Uzgodnione z użytkownikiem (2026-12-03): statystyki wyłącznie globalne, obejmujące cały dostępny okres gromadzenia danych, bez podziału miesięcznego i rocznego oraz bez filtrów okresowych. Nie tworzyć dodatkowych agregatów okresowych na potrzeby P5. Zachować ustalone liczniki zbiorcze i datę ostatniego odtworzenia.

- Uzgodnione z użytkownikiem (2026-12-03): jedna wspólna podstrona „Statystyki” w menu Alice Web → Media → Statystyki, z sekcjami muzyki, anime i filmów, podsumowaniami aktywności oraz rankingami opartymi na ustalonych licznikach globalnych. Nie tworzyć osobnych podstron statystyk w poszczególnych modułach. Układ szczegółowy dopracować podczas projektowania technicznego.

### P6. Kompletność anime

Oddzielny widok niekompletnych serii, dokładna lista brakujących odcinków, wykrywanie powielonej numeracji i odcinków nieprawidłowo sklasyfikowanych. Wykorzystać istniejące oznaczenia kompletności oraz funkcję dodawania odcinków opisaną w [ANIME_UPLOAD.md](https://github.com/serafin1367/alice-microservices-media/blob/main/docs/ANIME_UPLOAD.md). Uwzględniać serie nadal emitowane i nieznaną liczbę odcinków.

- Uzgodnione z użytkownikiem: osobna podstrona Alice Web → Media → Anime → Kompletność, prezentująca niekompletne serie, brakujące odcinki i sezony, powieloną numerację oraz błędnie sklasyfikowane odcinki. Zapewnić przejście do istniejącej funkcji dodawania odcinków. Rozróżniać serie zakończone i emitowane; dla emitowanych uwzględniać wyłącznie odcinki już wydane, o ile można to potwierdzić. Przy nieznanej liczbie odcinków nie deklarować kompletności bez wiarygodnych danych. Wykorzystać istniejące mechanizmy katalogu i metadanych zamiast tworzyć drugi niezależny mechanizm. Szczegółowe kryteria akceptacji ustalić podczas projektowania technicznego.

### P7. Ocena jakości fotografii

Automatyczne wykrywanie rozmazanych, prześwietlonych, niedoświetlonych i bardzo małych zdjęć. Wykorzystać Alice Node do wykonywania analizy. Wyniki powinny służyć do przeglądu i decyzji użytkownika, nie do samoczynnego trwałego usuwania.

### P8. Organizator plików

> **Wycofane.** Poniższe ustalenia są historyczne i nie stanowią zgody na realizację organizatora. Niezależna zasada osobnych sezonów i katalogów pozostaje obowiązująca.

Automatyczne proponowanie nazw plików i struktury katalogów na podstawie metadanych. Podgląd zmian przed wykonaniem operacji na Alice Node.

- Uzgodnione z użytkownikiem (2026-12-03): każdy sezon anime stanowi osobną pozycję katalogową (oddzielne anime) i ma osobny katalog fizyczny. Organizator nie może scalać sezonów ani przenosić ich do wspólnego katalogu serii. Zachować istniejące powiązania między sezonami oraz tożsamość pozycji katalogowych. Szczegóły nazewnictwa katalogów i odcinków pozostają do uzgodnienia.

- Uzgodnione z użytkownikiem (2026-12-03): organizator proponuje zarówno nową nazwę katalogu danego anime/sezonu, jak i nowe nazwy poszczególnych plików odcinków, na podstawie przypisanych metadanych i numeracji. Celem jest ujednolicenie niespójnych lub nieczytelnych nazw. Użytkownik przegląda proponowane zmiany (nazwa obecna i docelowa) i zatwierdza je przed wykonaniem; bez zatwierdzenia nie zmieniać plików ani katalogów. Zachować odrębność sezonów. Zalecenia techniczne do weryfikacji: brak nadpisywania istniejących plików, kontrola kolizji nazw i aktualizacja ścieżek w bazie po potwierdzeniu operacji przez Alice Node bez utraty powiązań i postępu oglądania. Przy niepewnych metadanych nie zgadywać numeracji.

- Uzgodnione z użytkownikiem (2026-12-03): organizator anime uruchamiany wyłącznie ręcznie dla wybranej pozycji anime/sezonu, z poziomu jej szczegółów. Nie wyszukiwać automatycznie niespójnych nazw w całej bibliotece ani nie wykonywać zmian w tle. Proponować zmiany wyłącznie dla wybranej pozycji i wykonywać je po zatwierdzeniu użytkownika.

- Uzgodnione z użytkownikiem (2026-12-03): w podglądzie zmian przy każdej proponowanej nazwie katalogu lub pliku umieścić akcję „Zmień”. Otwiera ona okno dialogowe z aktualną nazwą, sugerowaną nazwą oraz edytowalnym polem tekstowym domyślnie wypełnionym sugerowaną nazwą. Użytkownik może wpisać własną nazwę. Zatwierdzenie dialogu aktualizuje jedynie propozycję w podglądzie; anulowanie pozostawia poprzednią propozycję. Fizyczna zmiana następuje dopiero po końcowym zatwierdzeniu wybranych operacji. Walidować nazwy zgodnie z systemem plików docelowego Node, blokować kolizje i niedozwolone ścieżki, zachować rozszerzenie pliku odcinka. Są to zabezpieczenia techniczne do weryfikacji przy implementacji.

- Uzgodnione z użytkownikiem (2026-12-04): domyślny standard nazewnictwa P8 to wariant A — pełna nazwa anime (danego sezonu) oraz numer odcinka, np. `Sword Art Online II - E01.mkv`. Numer odcinka z co najmniej dwiema cyframi (bez obcinania dłuższych numerów), bez dodatkowego oznaczenia sezonu `Sxx`; zachować oryginalne rozszerzenie pliku. Obsługę odcinków specjalnych określa uzgodnienie P8.4 poniżej. Zachować możliwość ręcznej edycji propozycji przed wykonaniem. Decyzja cząstkowa dotycząca standardu nazewnictwa P8.

- Uzgodnione z użytkownikiem (2026-12-04): źródłem nazwy katalogu i plików odcinków jest aktualna nazwa wyświetlana w katalogu Alice Media dla wybranego anime/sezonu, niezależnie od źródła metadanych, z uwzględnieniem ręcznie zmienionej nazwy. Nie wymuszać języka tytułu. Dostosować niedozwolone znaki do systemu plików docelowego Node i zachować możliwość ręcznej edycji propozycji. Zmiana tytułu w metadanych nie powoduje automatycznej zmiany nazw fizycznych: obowiązuje ręczne uruchomienie organizatora i zatwierdzenie operacji.

- Uzgodnione z użytkownikiem (2026-12-04): P8.3, wariant B — domyślnie nie dodawać roku produkcji do nazwy katalogu anime. Proponować aktualny tytuł wyświetlany w katalogu Alice Media, np. `Sword Art Online II/`, z plikami `Sword Art Online II - E01.mkv`. W razie kolizji z istniejącym katalogiem blokować operację do czasu ręcznej korekty; nie dodawać samoczynnie roku ani nie nadpisywać istniejących danych. Użytkownik nadal może ręcznie zmienić sugerowaną nazwę. Nie usuwać roku, jeżeli jest integralną częścią aktualnego tytułu.

- Uzgodnione z użytkownikiem (2026-12-04): P8.4, wariant A — rozróżniać typy materiałów w sugerowanych nazwach plików: standardowy odcinek `Anime - E01.mkv`, odcinek specjalny `Anime - SP01.mkv`, OVA `Anime - OVA01.mkv`, ONA `Anime - ONA01.mkv`, film `Anime.mkv`, materiał dodatkowy `Anime - EXTRA01.mkv`, odcinek o numerze ułamkowym `Anime - E05.5.mkv`. `Anime` oznacza aktualny tytuł wyświetlany w katalogu, a rozszerzenie jest przykładowe i musi pozostać zgodne z oryginałem. Typ i numerację ustalać na podstawie wiarygodnych metadanych; nie zgadywać przy niejednoznacznej klasyfikacji. W takim przypadku pozostawić dotychczasową nazwę jako propozycję i umożliwić ręczną edycję przed zatwierdzeniem. Przed implementacją sprawdzić, czy istniejący model danych pozwala rozróżniać typ całej pozycji katalogowej od typu konkretnego pliku i odcinka; brak wiarygodnego rozróżnienia nie może prowadzić do błędnych zmian nazw. Decyzja cząstkowa w ramach uzgodnień P8.

- Uzgodnione z użytkownikiem (2026-12-04): P8.5, wariant A — wraz ze zmianą nazwy pliku wideo zmieniać nazwy jednoznacznie powiązanych z nim zewnętrznych napisów (SRT, ASS, SSA) i ścieżek audio, zachowując ich oryginalne rozszerzenia, oznaczenia językowe i pozostałe identyfikatory ścieżek (np. `anime_01.pl.ass` → `Anime - E01.pl.ass`). Okładki, dokumenty TXT/NFO i pozostałe pliki pozostawić bez zmiany nazw. Przy niejednoznacznym powiązaniu pozostawić dotychczasową nazwę pliku towarzyszącego. Uwzględnić wszystkie proponowane operacje w podglądzie przed zatwierdzeniem, sprawdzać kolizje także dla plików towarzyszących i nie nadpisywać istniejących danych. Przed implementacją zweryfikować istniejące mechanizmy rozpoznawania zewnętrznych ścieżek i napisów. Decyzja cząstkowa w ramach uzgodnień P8.

- Uzgodnione z użytkownikiem (2026-12-04): P8.6, wariant C — bez osobnej trwałej historii operacji zmiany nazw i bez funkcji cofania zmian dostępnej dla użytkownika. Nie tworzyć osobnej tabeli historii w PostgreSQL ani widoku historii; korzystać ze standardowych logów usług i Node, rejestrując stare i nowe ścieżki, wynik oraz błędy operacji. Zachować podgląd, zatwierdzenie, kontrolę kolizji i zakaz nadpisywania danych. Brak funkcji cofania przez użytkownika nie wyklucza technicznych mechanizmów bezpiecznego wykonania, obsługi częściowych błędów oraz zachowania spójności indeksu z systemem plików; zasady określa P8.7 poniżej. Decyzja cząstkowa w ramach uzgodnień P8.

- Uzgodnione z użytkownikiem (2026-12-04): P8.7, wariant C — w przypadku błędu pojedynczego pliku pominąć problematyczną operację i kontynuować pozostałe niezależne operacje, jeśli są bezpieczne. Nie wycofywać automatycznie poprawnie wykonanych zmian. Aktualizować ścieżki w bazie po potwierdzeniu fizycznej zmiany przez Alice Node, zachowując identyfikatory, SHA-256 niezmienionej treści, metadane, postęp oglądania i znaczniki odtwarzania. Zależne zmiany nazw plików towarzyszących wykonywać tak, aby nie utracić powiązania z wideo; w razie błędu wstrzymać operacje zależne lub zastosować techniczne zabezpieczenie spójności. W razie błędu zmiany katalogu, utraty połączenia z Node lub niepewnego wyniku operacji nie kontynuować zmian zależnych od niepotwierdzonego stanu; przed ponowieniem zweryfikować faktyczne ścieżki. Przewidzieć odzyskanie spójności indeksu po częściowym błędzie lub utracie odpowiedzi, bez nadpisywania danych. Po zakończeniu wyświetlić raport wykonanych, pominiętych i nieudanych operacji wraz z przyczynami; bez osobnej historii dla użytkownika (P8.6), ze standardowymi logami. Umożliwić ponowne ręczne uruchomienie organizatora dla pozostałych zmian. Szczegóły techniczne i testy ustalić podczas projektowania. Decyzja cząstkowa w ramach uzgodnień P8.

### P9. Automatyczne skanowanie

**Pominięte.** Zachować dotychczasowe skanowanie co 24 godziny, skanowanie ręczne, anulowanie i wznawianie przerwanych skanów. Nie dodawać indywidualnych harmonogramów ani ustawień częstotliwości i godziny rozpoczęcia.

### P10. Rekomendacje Alice LLM

**Odłożone.** Rekomendacje na podstawie biblioteki, metadanych i preferencji. Wrócić po P4a i P5, wyłącznie po ponownej decyzji użytkownika; nie powielać istniejących mechanizmów.

### P11. Kontrola integralności plików

**Odłożone.** Zachować istniejący SHA-256; nie wdrażać dodatkowej okresowej kontroli, harmonogramu ani statusów plików. Powrót wymaga decyzji użytkownika.

### P12. Filmy i seriale

**Odłożone.** Po ponownej decyzji użytkownika zweryfikować istniejące filmy i wykorzystać rozwiązania Anime zamiast ich powielania.

Rozbudowa katalogu filmów i wprowadzenie obsługi seriali z sezonami, odcinkami, metadanymi oraz kontrolą kompletności. Szczegółowy zakres do ustalenia.

## Doprecyzowanie P4a

Tytuły lokalne i zewnętrzne traktować jednakowo w rankingu, dostępność tylko informacyjnie; obejrzanych nie proponować jako nowych (nieobejrzane kontynuacje pozostają). Weryfikacja zgodności kodu osobnym zadaniem.

## Historia decyzji i kolejności

04.12.2026 uzgodniono kolejność P1 → P2 → P6 → P5 → P8 → P4a. Późniejsza decyzja wycofuje P8; nie jest to już element aktywnej kolejki. Pozostałe statusy określa tabela na początku dokumentu; kolejność historyczna nie jest nowym harmonogramem.

Makiety i propozycje nawigacji z poprzedniej wersji są historyczne, nie opisują aktualnego UI. Szczegóły techniczne i pełny historyczny zapis pozostają dostępne z dokumentacji lokalnej Media.


### Bieżące zadanie BOOK (13.12.2026)
P02a–e i zabezpieczenia zapisane; P02f przygotowanie zakończone, P03a model/API zapisane; P03b katalog Web zapisany; P04a API zapisane; P04b Kreator zapisany; P04c.1 backend zapisany; P04c.2 Web zapisany; następny P04c.3 (aktywacja domyślnie wyłączona). Decyzja użytkownika z 13.12.2026: nie wstrzymywać kolejnych prac implementacyjnych z powodu błędów CI; rejestrować je i naprawić na końcu prac nad Książkami. Nie wyłączać testów, nie oznaczać niezweryfikowanego kodu jako zaliczonego, nie wdrażać na produkcję bez końcowej weryfikacji. Zabezpieczenia runtime BOOK pozostają do ukończenia P02. Zobacz [BOOKS_SPEC](BOOKS_SPEC.md) i [audyt P02](BOOKS_P02_READINESS.md).


## Muzyka — katalogi (15.12.2026)

Uzgodniony i zapisany na main widok katalogów muzycznych oraz tworzenia playlist z folderów. Akceptacja DEV i CI niepotwierdzone. [Specyfikacja, commity i kryteria akceptacji](MUSIC_FOLDERS.md).
