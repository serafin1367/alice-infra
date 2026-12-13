# Alice Media — Książki (prototyp, 2026-12-13)

Status: **prototyp zaakceptowany 13.12.2026**. Aktualne zatwierdzone decyzje K1–K14, bieżące zadanie i plan wykonawczy: [BOOKS_SPEC.md](BOOKS_SPEC.md). Poniższe warianty zachowano historycznie; w razie rozbieżności obowiązuje nowa specyfikacja, w szczególności brak konwersji, OCR i globalnego wyszukiwania treści. Prototyp nie jest implementacją backendu.

## Dostęp
Alice Web: Media → Książki (prototyp), lub Narzędzia → Kreator metadanych → Książki.
Bezpośrednio: /media/books-prototype.html (kreator: ?view=wizard).
Dane demonstracyjne oparte na przykładowych nazwach z inwentaryzacji; nie są rzeczywistą bazą, hashami ani potwierdzonymi metadanymi. Stan jest ulotny. Nie ma połączenia z API, Node ani dyskiem.

## Decyzja architektoniczna do zatwierdzenia
Rozszerzyć istniejący alice-microservices-media, nie tworzyć nowego mikroserwisu. Proponowane kind=BOOK i media_type=BOOK dla głównych plików publikacji. Zachować istniejące media_library, media_file, indeks SHA-256, RabbitMQ SCAN i walidację źródeł. Sprawdzić wszystkie listy dozwolonych typów oraz ograniczenia schematu i skanera Node przed wdrożeniem.

Rozróżnić publikację/konkretne wydanie i plik fizyczny. Proponowane tabele book_publication i book_publication_file (powiązanie z media_file.id; role PRIMARY, COVER, DESCRIPTION, ATTACHMENT; osobno numer tomu). Model wymaga uzgodnienia z istniejącym schematem. Metadane tytułu, autorów, języka, ISBN, roku, wydawcy, kategorii i statusu czytania nie powinny być nadpisywane przez zwykły skan. Okładki mogą być indeksowane jako pliki towarzyszące, bez automatycznego traktowania ich jako książek.

## Etapy po akceptacji prototypu
1. Rozszerzenie schematu i walidacji BOOK w Media, filtrowanie i paginacja, zachowanie zgodności z pozostałymi typami.
2. Node: skan PDF/EPUB/MOBI/AZW/AZW3/DJVU/DJVU2/DOC/DOCX/RTF i archiwów ZIP/RAR/7z jako kandydatów; powiązane grafiki, opisy i inne załączniki rozpoznawać ostrożnie. Nie uruchamiać plików EXE, makr ani aktywnej zawartości HTML. Archiwa najpierw indeksować jako pliki, bez automatycznego rozpakowania. Użyć istniejącej kontroli allowed-paths/media.roots, walidacji ścieżek i mechanizmu SHA-256/cache (size/mtime).
3. Katalog publikacji: powiązania wielu formatów i plików bez fizycznego przenoszenia. Kandydatów grupować na podstawie metadanych, tytułu, autora i ISBN, ale nie scalać automatycznie różnych wydań ani tomów.
4. Kreator metadanych: kolejka nierozpoznanych, sugestie z nazw i bezpiecznego odczytu metadanych, zatwierdzenie ręczne. Ewentualni dostawcy ISBN i OCR pozostają dalszym etapem. Nie zapisywać tagów do oryginalnego pliku bez oddzielnej zgody.
5. Wspólne narzędzia: duplikaty SHA-256 na tym samym Node, kopie na innych Node jako backupy, kwarantanna i historia operacji. Różne formaty tego samego tytułu nie oznaczają duplikatu. Nie usuwać ani nie scalać automatycznie. Sprawdzić wpływ kwarantanny i przywracania na powiązania publikacji.
6. Czytnik/pobieranie: przez autoryzowany mechanizm Media/Node z odpowiednim Content-Type i bezpiecznym renderowaniem dokumentów. Najpierw PDF/EPUB, pozostałe formaty do decyzji.

## Akceptacja i regresja
- Istniejące MUSIC/VIDEO/ANIME/PHOTO/WALLPAPER zachowują działanie.
- Nie rejestrować nakładających się katalogów na tym samym Node; nie traktować demonstracyjnych ścieżek jako konfiguracji produkcyjnej.
- Skan niezmienionego pliku wykorzystuje cache SHA-256; zmieniony plik otrzymuje aktualny hash. Nie oznaczać plików offline jako utraconych po niepełnym skanie.
- Kreator zachowuje ręczne metadane; różne formaty, wydania i backupy są rozróżniane.
- Testy jednostkowe zgodnie z polityką Infra, następnie uzgodniona weryfikacja DEV. Brak wdrożenia produkcyjnego na etapie prototypu.


## P0.1 — Szczegóły publikacji i czytnik PDF (2026-12-13)
Prototyp Alice Web udostępnia osobne widoki z adresowalnymi parametrami URL:
- `/media/books-prototype.html?view=library&book=1` — szczegóły publikacji.
- `/media/books-prototype.html?view=library&book=1&read=0` — czytnik pierwszego przykładowego pliku PDF.

Widok szczegółów zawiera okładkę, tytuł, autora, kategorię, język, ISBN, wydawcę, rok, opis, status czytania, ulubione i tabelę powiązanych plików. Użytkownik może ręcznie zmienić opis i wybrać lokalną okładkę JPG/PNG/WEBP (do 10 MB). Brak okładki wyświetla zastępczą grafikę. Wszystkie zmiany pozostają w pamięci strony; opisy przykładowe są oznaczone jako poglądowe. Nawigacja wstecz/dalej działa przez History API.

Czytnik osadza natywny podgląd PDF przeglądarki. Umożliwia wybranie lokalnego PDF (bez wysyłania), otwarcie w nowej karcie i pełny ekran, gdy przeglądarka go obsługuje. Wygenerowany PDF ma trzy strony demonstracyjne i nie stanowi treści wybranej książki. Pozostałe formaty są oznaczone jako nieobsługiwane w prototypie. Brak podłączenia do Node i zapisu pozycji czytania. Zweryfikowano składnię JavaScript, strukturę odnośników xref, długości strumieni i liczbę stron wygenerowanego PDF; test przeglądarkowy w DEV pozostaje do wykonania.

### Projekt docelowego czytnika (do zatwierdzenia)
- PDF: rozważyć lokalnie dostarczony PDF.js, z paskiem narzędzi, miniaturami, spisem treści, wyszukiwaniem, powiększeniem, dopasowaniem strony i pełnym ekranem. Zweryfikować zgodność z HTTP Range, właściwym typem MIME, autoryzacją i obsługą odłączonego Node.
- EPUB: osobny renderer z izolacją aktywnej zawartości publikacji; regulacja kroju i wielkości tekstu oraz pozycja logiczna (np. CFI).
- TXT: bezpieczne wyświetlanie tekstu, bez interpretacji HTML. DJVU, MOBI, AZW i dokumenty Office: początkowo pobieranie; konwersja tylko po decyzji, bez modyfikacji oryginału.
- Postęp, zakładki i ostatnio czytane: zapisywać według identyfikatora publikacji i konkretnego pliku; dla PDF numer strony oraz opcjonalne ustawienia widoku, dla EPUB lokalizację logiczną. Zmiana zawartości pliku wymaga walidacji zapisanej pozycji.
- Rzeczywista okładka/opis: z zatwierdzonych metadanych i plików powiązanych przez Media; nie pobierać treści publikacji z niezweryfikowanych źródeł. Nie używać fikcyjnych hashy, rozmiarów ani statusów dostępności.
