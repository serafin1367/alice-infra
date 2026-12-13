# Alice Media — Książki (prototyp, 2026-12-13)

Status: prototyp interfejsu; wymagania techniczne poniżej są propozycją do zatwierdzenia, nie implementacją backendu.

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
