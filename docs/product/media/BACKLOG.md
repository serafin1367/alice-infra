# Alice Media — uzgodniony backlog (2026-11-02)

Status: wymagania zaakceptowane w rozmowie; nie oznacza implementacji. Zakres: jeden użytkownik; multimedia na lokalnych dyskach Alice Node, w tym okresowo odłączanych archiwach. Brak wymogu natywnego SMB/NFS.

## Bieżące zadanie — 13.12.2026

**Alice Media — Książki (BOOK)** — prototyp i decyzje K1–K14 zatwierdzone przez użytkownika. BOOK-P01, P02a–e i dodatkowe zabezpieczenia zapisane; P02f przygotowanie akceptacji zakończone; P03a model i API zapisane; P03b katalog i szczegóły zapisane; P04a zapis i zatwierdzanie API zapisane; P04b Kreator Web zapisany; P04c.1 backend zapisany; **bieżące BOOK-P04c.2** (Web transferu/split i kategorii), dalej P04c.3 pełne scalenie; runtime BOOK wyłączony, akceptacja oczekuje. Naprawy CI odłożone na końcową weryfikację zgodnie z decyzją użytkownika. [Zatwierdzona specyfikacja i szczegółowy plan](BOOKS_SPEC.md). Pozostałe historyczne zadania zachowują swoje statusy.

## Priorytety i zależności
- **P1 (najbliższe prace):** spójne indeksowanie SHA-256, źródła offline, skan co 24 h, pełna paginacja muzyki, kolejka i losowanie całej biblioteki.
- **P2:** ścieżki audio i napisy w MKV/MP4, lokalne SRT/ASS/SSA, preferencje językowe.
- **P3 (niski):** filtrowanie i sortowanie biblioteki muzycznej.
- **P4:** inteligentne playlisty odrzucone 2026-12-03; rekomendacje anime P4a są odrębnym wymaganiem.
- **Przyszłość, priorytet nieustalony:** transkodowanie na żywo do oglądania poza domem i automatyczny dubbing anime. Nie wdrażać teraz.
- **Poza zakresem:** szczegółowa historia każdego odsłuchania (zbiorcze statystyki zatwierdzono później w P5), automatyczne usuwanie/scalanie duplikatów, wykluczanie podfolderów, monitorowanie podłączenia dysku w czasie rzeczywistym, pobieranie napisów z internetu.

## Wspólne kryteria akceptacji
1. Pełny SHA-256 całego pliku, strumieniowo, liczony na Node dla nowych/zmienionych plików; bez ukończonego hasha indeksowanie danego pliku nie kończy się sukcesem. Dla niezmienionych plików ponownie wykorzystać hash (rozmiar/mtime jako wstępna kontrola).
2. Identyczne SHA-256 na tym samym Node oznaczają duplikat; kopie na różnych Node klasyfikujemy jako backupy. Zachowujemy osobne rekordy i pliki; bez automatycznego kasowania/scalania.
3. Zmiana nazwy/przeniesienie pliku ma zachować identyfikator i zatwierdzone metadane, o ile korelacja jest jednoznaczna; nie zgadywać przy wielu identycznych kopiach.
4. Po zapisie tagów ID3 do MP3 ponownie policzyć SHA-256 oraz uaktualnić rozmiar i mtime; nie utrzymywać nieaktualnego hasha po błędzie. Zabezpieczyć wyścig między skanem a zapisem ID3.
5. Odłączenie całego dysku oznacza źródło offline, nie usunięcie plików; rekordy i metadane pozostają. Powrót dostępności wykrywa następny skan dobowy albo skan ręczny.
6. Skan wszystkich obsługiwanych plików w wybranym katalogu i podkatalogach; bez reguł wykluczeń. Unikać nakładających się skanów, rejestrować błędy.
7. Muzyka: 100 utworów na stronę, numerowane strony, liczba wyników, nawigacja; kolejka i shuffle obejmują pełną bibliotekę, nie tylko załadowaną stronę. UI śledzi aktualny utwór, kliknięcie Play uruchamia go od razu. Odświeżenie przywraca kolejkę, pozycję, tryby i stronę (autoplay zależy od przeglądarki).
8. Anime/wideo: wybór ścieżki audio i napisów; polski dźwięk preferowany, w przeciwnym razie domyślny/originalny z polskimi napisami, gdy dostępne; możliwe wyłączenie napisów. Zachować formatowanie ASS tam, gdzie technicznie możliwe.
9. Testy jednostkowe i przypadki brzegowe: odłączony dysk, duplikaty na jednym Node i backupy między Node, niejednoznaczne przeniesienia, zmiana ID3, granice stron, losowanie całej kolejki.

## Kolejność
1. Migracja schematu + kontrakt indeksowania i hashy Node/Media.
2. Obsługa offline i codziennych skanów.
3. API paginacji/kolejki i UI muzyki.
4. Ścieżki audio i napisy.


## Uzupełnienia i decyzje nadrzędne (grudzień 2026)

- Wspólny widok duplikatów dla wszystkich mediów; backupy odrębnie, porównanie po SHA-256 między bibliotekami i hostami. Ręczna kwarantanna, masowe przywracanie i trwałe usuwanie wyłącznie na decyzję użytkownika; możliwość przeniesienia między wolumenami. Bez pełnego przeładowania widoku po pojedynczej operacji.
- Trwały indeks hashy w katalogu głównym biblioteki; ponowne obliczanie dla zmienionych plików. Zakaz nakładających się katalogów bibliotek.
- Każdy sezon anime to osobna pozycja i osobny katalog; zasada pozostaje mimo wycofania organizatora P8.
- Rekomendacje P4a: równe traktowanie tytułów lokalnych i zewnętrznych; nie polecać obejrzanych jako nowych, zachować nieobejrzane kontynuacje. Rozbieżność rankingu z kodem do weryfikacji, nie zmiana kodu w ramach dokumentacji.
- Szczegółowe wymagania i statusy rozwoju: [DEVELOPMENT.md](DEVELOPMENT.md). Status implementacji wymaga dowodu; wcześniejsze raporty nie potwierdzają produkcji.

## Źródła i dokumentacja lokalna

- [Alice Web](https://github.com/serafin1367/alice-web/blob/main/docs/ALICE_MEDIA_BACKLOG.md)
- [Alice Media](https://github.com/serafin1367/alice-microservices-media/blob/main/docs/ALICE_MEDIA_BACKLOG.md)
- [Alice Node Manager](https://github.com/serafin1367/alice-microservices-node-manager/blob/main/docs/ALICE_MEDIA_BACKLOG.md)
- [Alice Node](https://github.com/serafin1367/alice-node)

Pierwotne kopie z 02.11.2026 zachowane w historii Git. Zapis ogólnosystemowy dotyczący Assistant i rozwoju nocnego znajduje się w [PROJECT_OVERVIEW](../../PROJECT_OVERVIEW.md).
