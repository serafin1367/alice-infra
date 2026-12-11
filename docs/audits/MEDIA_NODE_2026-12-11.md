# Audyt statyczny Media / Node / Node Manager — 11.12.2026

Zakres: wybrane kontrakty i implementacja; nie pełny audyt funkcjonalny. Rewizje: Media 4d5a3c037777ca08fa191072bc9ecea94b4d1348, Node 675a4f8ae7f7e0eed015831210deb1f56fb864c4, Node Manager 01e74926655183678deed2b93fa01508a92e6eb9.

| Wymaganie | Dowód statyczny | Ocena |
| --- | --- | --- |
| Duplikaty na jednym Node | MediaController: GET /files/duplicates, GROUP BY l.node_id,f.sha256 | Zgodne w kodzie |
| Backupy między Node | MediaController: GET /files/backups, COUNT(DISTINCT l.node_id)>1 | Zgodne w kodzie |
| Bezpieczny zamiennik przy kwarantannie duplikatu | MediaQuarantineController: dostępny plik o tym samym SHA-256 na tym samym Node; brak warunku wspólnego odcinka w sprawdzonym zapytaniu | Zgodne statycznie |
| Kwarantanna między wolumenami | MediaQuarantineAgent: porównanie FileStore, plik tymczasowy, kopiowanie, kontrola, usunięcie źródła | Implementacja istnieje |
| Historia trwałego usuwania | MediaQuarantineController: media_deleted_file_history, operacje restore/delete | Implementacja istnieje; zachowanie skanera do odrębnej weryfikacji |
| Zakaz nakładających się bibliotek | MediaController / MediaLibraryRootPaths: kontrola nakładania ścieżek na tym samym Node | Implementacja istnieje |
| Indeks SHA-256 | Node MediaHashIndex: .alice-media-hashes.json w katalogu głównym, klucz ścieżki, rozmiar, mtime, SHA-256; MediaAgent odczytuje indeks i zapisuje po przebiegu pętli skanowania | Implementacja istnieje; rzeczywisty zapis na dysku niepotwierdzony |
| Równa dostępność tytułów rekomendowanych | AnimeRecommendationService, wiersze 211 i 260: premia +0.25 dla lokalnych tytułów | Rozbieżność z decyzją P4a; usunąć premię w osobnej poprawce, sprawdzić pozostałe czynniki rankingu |
| Status Node | Node Manager server.js: obsługa heartbeat, /health, /api/nodes, blokowanie komend offline | Implementacja istnieje |

## Źródła

- [MediaController](https://github.com/serafin1367/alice-microservices-media/blob/4d5a3c037777ca08fa191072bc9ecea94b4d1348/src/main/java/alice/media/MediaController.java)
- [MediaQuarantineController](https://github.com/serafin1367/alice-microservices-media/blob/4d5a3c037777ca08fa191072bc9ecea94b4d1348/src/main/java/alice/media/MediaQuarantineController.java)
- [AnimeRecommendationService](https://github.com/serafin1367/alice-microservices-media/blob/4d5a3c037777ca08fa191072bc9ecea94b4d1348/src/main/java/alice/media/AnimeRecommendationService.java)
- [MediaHashIndex](https://github.com/serafin1367/alice-node/blob/675a4f8ae7f7e0eed015831210deb1f56fb864c4/src/main/java/alice/node/media/MediaHashIndex.java)
- [MediaAgent](https://github.com/serafin1367/alice-node/blob/675a4f8ae7f7e0eed015831210deb1f56fb864c4/src/main/java/alice/node/media/MediaAgent.java)
- [MediaQuarantineAgent](https://github.com/serafin1367/alice-node/blob/675a4f8ae7f7e0eed015831210deb1f56fb864c4/src/main/java/alice/node/media/MediaQuarantineAgent.java)
- [Node Manager server.js](https://github.com/serafin1367/alice-microservices-node-manager/blob/01e74926655183678deed2b93fa01508a92e6eb9/server.js)

Dostarczony raport diagnostyczny z 11.12.2026 10:57 CET: 17/17 monitorowanych usług dostępnych, 3/3 Node online, bez alertów. Nie identyfikuje jednoznacznie środowiska. Dodatkowe kontrole RabbitMQ i PostgreSQL pominięto decyzją użytkownika; nie deklarować wykonania pominiętych testów. Docker i fizyczna topologia pozostają niezweryfikowane.

Do dalszej kontroli: P8 rollback, kompletność anime, statystyki odtwarzania, języki audio i napisów, kolejka playlist, bieżące CI, aktualność lokalnych kontraktów API. Nie wykonywano testów ani wdrożenia. Nie zmieniano kodu.
