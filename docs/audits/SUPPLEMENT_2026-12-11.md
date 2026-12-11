# Audyt uzupełniający — 11.12.2026

Zakres: wybrane kontrakty Dashboard, Browser Extension, Diagnostics i backend News, uzupełniające wcześniejsze raporty. Rewizje: Dashboard b7c454c2ca7b47c107801fec917810dde3c835a8, Extension c9db749f4fb7bd25b7a231b0cd220d04ed236e7e, Diagnostics 071f5747f779ad99c962fa25b753838362ef1c1d, News 2a9a4c28d3e1abca9249347fa73267241ef9a5f7.

## Dashboard
- server.js: wersjonowany zapis JSON, kolejka zapisu w pojedynczym procesie, konflikt 409, import/eksport konfiguracji i ikon, monitoring dostępności. Zapis ikon poprzedza zapis stanu, nie potwierdzono pełnej atomowości importu zasobów.
- network.js: żądania HTTP/HTTPS z limitami czasu, rozmiaru i przekierowań; brak potwierdzonej polityki ograniczającej docelowe adresy sieciowe. Ponieważ dashboard celowo obsługuje usługi lokalne, ustalić listę dozwolonych sieci i hostów oraz kontrolę uprawnień, zamiast bezwarunkowego zakazu adresów prywatnych. Ryzyko SSRF przy dostępie nieuprawnionym; nie potwierdzono wykorzystania.
- Nie potwierdzono rozdzielenia konfiguracji per użytkownik ani pełnej autoryzacji API.

## Browser Extension
- Manifest v3, uprawnienia activeTab/scripting/storage, opcjonalny dostęp do hostów. popup.js wymaga HTTPS dla zdalnego serwera, używa konwersacji i strumienia LLM; content.js pobiera tytuł, URL i zaznaczony tekst.
- Odpowiedzi są renderowane przez textContent. Wysyłka kontekstu do LLM wymaga sprawdzenia zakresu zgody, prywatności adresów i zaznaczonego tekstu, autoryzacji i retencji rozmów.
- Brak pliku .gitlab-ci.yml w sprawdzonym drzewie; nie potwierdza to braku pipeline w GitLab (możliwa konfiguracja centralna). Wynik CI niezweryfikowany.

## Diagnostics
- server.js: statusy HTTP z limitem 2,5 s, TCP PostgreSQL, RabbitMQ Management API, stan Node, opcjonalny Docker socket, raport schemaVersion 3.
- Sprawdzenie usług korzysta tylko z r.ok; nie interpretuje pól gotowości. Kolejki z unacked>0 bez ready mogą być healthy; wiek wiadomości nie jest sprawdzany. Brak alertu dla niedostępnego Docker socket, co może być zamierzone przy wyłączonej integracji. Brak odrębnego statusu wyłączone/nieznane i ograniczone metryki hosta.
- Raport użytkownika 11.12.2026 10:57 CET potwierdza dostępność 17/17 usług i 3/3 Node w chwili pomiaru, nie sprawność wszystkich operacji. Dodatkowe kontrole RabbitMQ i PostgreSQL pominięto decyzją użytkownika. Nie zweryfikowano autoryzacji eksportu diagnostycznego ani ekspozycji.

## News
- RssImportService: blokada procesu, import cykliczny, raport błędów częściowych; RssHttpClient: warunkowe HTTP, ograniczenia przekierowań i rozmiaru, kontrola SSRF; ArticleEnrichmentService: blokada lokalna i deklarowane atomowe pobieranie zadań z repozytorium.
- NewsRetentionService: fizyczne usuwanie domyślnie wyłączone, zapisane artykuły chronione; NewsStatusController odpytuje DB. Admin źródeł wymaga tokenu. Nie potwierdzono jego rzeczywistego ustawienia na PROD, działania RSS/LLM ani pełnej autoryzacji.
- Blokada RSS jest lokalna dla procesu; przy wielu instancjach wymaga weryfikacji deduplikacji i współbieżności. MAX(last_fetched_at) nie potwierdza świeżości wszystkich źródeł.

Nie wykonano testów, żądań do produkcji ani zmian kodu. Dokumentacja techniczna pozostaje lokalna.
