# Alice Media — muzyka według katalogów

Data uzgodnienia: 2026-12-15. Status: implementacja zapisana na main; akceptacja DEV oraz CI niepotwierdzone.

## Funkcje
- Media → Muzyka → Katalogi, pomiędzy Playlistami a Albumami (także menu kontekstowe).
- Drzewo z indeksu Media Service, oddzielne biblioteki i Node, katalog główny, dowolna głębokość, liczniki z podkatalogami. Nie wyświetlamy katalogów bez dostępnych utworów w ich poddrzewie.
- Rozwijanie gałęzi i wybór katalogu nie rozpoczynają odtwarzania. W prawym panelu utwory; w DOM po 100, pełna lista do akcji.
- Opcja „Uwzględnij podkatalogi”, domyślnie tak. Odtwórz zastępuje kolejkę i wyłącza powtarzanie jednego utworu. Dodaj do kolejki dopisuje bez restartu bieżącego utworu; przy pustej kolejce rozpoczyna odtwarzanie zgodnie z istniejącym zachowaniem odtwarzacza.
- Utwórz playlistę: dialog z edytowalną nazwą (domyślnie nazwa folderu). Tworzy zwykłą, niezależną playlistę, bez kopiowania plików, w jednej transakcji, bez powtórzonych identyfikatorów. Nie synchronizuje jej z przyszłymi zmianami katalogu.
- Kolejność: ścieżka względna (case-insensitive, z deterministycznym rozstrzyganiem remisów), nie kolejność metadanych albumu.

## API
- GET /api/media/music/folders — bezpośrednie liczności folderów, grupowanie w obrębie library_id.
- GET /api/media/music/folders/tracks?libraryId=UUID&path=RELATIVE&recursive=true — pełny zbiór dostępnych utworów, dokładna granica ścieżki; pusty path oznacza katalog główny.
- POST /api/media/music/folders/playlist — JSON: libraryId, path, recursive, name. Odpowiedź: id, count. Pusty wynik powoduje wycofanie transakcji. Brak zmian schematu, brak ponownego skanowania.
- Tylko pliki MUSIC z bibliotek MUSIC, available=true. Dane indeksu, nie bezpośredni dostęp do dysku; dostępność zgodna z aktualnością indeksu.

## Weryfikacja
- Media: [d765069](https://github.com/serafin1367/alice-microservices-media/commit/d765069ed5cd3a99f4b7712b117b18fbeb7cb04a), dodane testy JUnit.
- Web: [8157469](https://github.com/serafin1367/alice-web/commit/8157469637346a0787a3a733962bd66c68f0876c), dodane testy Node; dwa sprawdzenia funkcji pomocniczych wykonane w izolowanym JS (drzewo, deduplikacja). URLSearchParams niedostępny w tym izolacie, test parametrów pozostaje do uruchomienia w Node.
- GitHub check-runs: 0 dla obu commitów w chwili zapisu. Nie uruchomiono pełnego Maven, Node test suite, przeglądarki, PostgreSQL ani GitLab CI. Nie wdrażano środowisk.

## Akceptacja DEV
1. Najpierw zaktualizować i zbudować Media Service, następnie Web; odświeżyć przeglądarkę i otworzyć ponownie odtwarzacz w tle.
2. Sprawdzić bibliotekę płaską, wielopoziomową, identycznie nazwane biblioteki na różnych Node oraz foldery o wspólnych prefiksach i znakach specjalnych.
3. Sprawdzić akcje przy włączonych/wyłączonych podkatalogach i nieprzerywanie aktualnego utworu przy nawigacji/dopisaniu, także w tle.
4. Utworzyć playlistę pod własną nazwą, zweryfikować liczbę i zawartość w Playlistach oraz brak zmian plików. Sprawdzić pustą nazwę, pusty katalog i błąd API.
5. Sprawdzić pełną kolejkę dla katalogu z ponad 100 utworami i regresję dotychczasowych widoków. Dopiero po akceptacji DEV wdrożyć produkcję.
