# Develop Stack

## Alice Speech — TTS przez RabbitMQ (2026-11-23)

W profilach Docker Compose dostępna jest opcjonalna usługa `speech-service`
(`COMPOSE_PROFILES=speech`). Zapewnia backend do testowego generowania MP3
przez FormsSpeechMicroservice na Windows. Alice Web korzysta z
`SPEECH_UPSTREAM` i `SPEECH_GATEWAY_TOKEN`; pusty token celowo blokuje
proxy kodem HTTP 503. Nowe woluminy `speech_data` są trwałe.

Dokładna konfiguracja, diagnostyka HTTP 503 i procedura wdrożenia:
[**Alice Speech — wdrożenie**](../../docs/SPEECH_DEPLOYMENT.md).



Ten katalog zawiera wspólny stack developerski. Pełna lista usług i portów: [topologia DEV i PROD](../../docs/service-topology.md). PostgreSQL 17 ma `max_connections=200`. Speech jest opcjonalny; MailHog i IoT Workshop są specyficzne dla DEV.

Srodowisko `develop` jest odseparowane od `production`:
- ma inne domyslne porty hosta,
- ma osobny wolumen danych,
- ma lokalny callback OAuth Google na `localhost`.

## Struktura

- `docker-compose.yml` - wspolny stack developerski
- `.env.example` - przykladowe zmienne srodowiskowe
- `postgres/init/01-init-databases.sh` - inicjalizacja baz i uzytkownikow
- `secrets/google-calendar/` - mount dla credentials i tokenow Google

## Przygotowanie

1. Skopiuj `.env.example` do `.env`.
2. Umiesc plik Google OAuth credentials w:
   - `secrets/google-calendar/credentials.json`
3. Upewnij sie, ze istnieje katalog:
   - `secrets/google-calendar/tokens`
4. Jesli domyslne porty developerskie sa zajete, zmien je w `.env`.

## Uruchomienie

```powershell
docker compose --env-file .env up -d --build
```

## Zatrzymanie

```powershell
docker compose --env-file .env down
```

## Wazne porty domyslne

- Postgres: `55432`
- RabbitMQ AMQP: `55672`
- RabbitMQ panel: `15673`
- Weather API: `19081`
- Time Coordinator API: `19082`
- Mail API: `19083`
- Work API: `19085`
- Shopping API: `19086`
- Shopping (API i PWA): `19086`
- MailHog SMTP: `11125`
- MailHog UI: `19025`

## OAuth w develop

Domyslny callback Google OAuth:

```text
http://localhost:19082/api/google/calendar/oauth/callback
```

Ten adres musi byc dodany do dozwolonych redirect URI w projekcie Google OAuth dla develop.

## Alice Web

Serwis `alice-web` udostępnia stronę startową oraz moduły Knowledge i Shopping pod http://localhost:19080/. Uruchomienie: `docker compose up -d --build --no-deps alice-web`. Wymaga działających backendów dla funkcji modułów, lecz samą stronę startową można uruchomić niezależnie. Domyślne powiązanie portu to `127.0.0.1`; ustawienia dostępu LAN i plan publikacji internetowej opisuje `../../../alice-web/README.md`.

## Alice Media – integracja developerska

Kod repozytorium `alice-microservices-media` powinien znajdowac sie w katalogu `microservices/media` obok innych mikroserwisow Alice. Sciezka budowania relatywna do `environments/develop/docker-compose.yml`: `../../../microservices/media`.

Konfiguracja współdzieli istniejące usługi `postgres` i `rabbitmq`; **nie uruchamiaj osobnego `docker-compose.yml` z repozytorium Media**, jeśli korzystasz z tego stacku. Ustaw `MEDIA_DB_PASSWORD` w prywatnym `.env` i zachowaj spójność z hasłem użytkownika PostgreSQL.

**Ważne przy istniejącym wolumenie PostgreSQL:** skrypty w `postgres/init` działają wyłącznie przy pierwszej inicjalizacji pustego katalogu danych. Dodanie `08-init-media-database.sh` NIE tworzy bazy w już uruchomionym PostgreSQL. Nie usuwaj wolumenu danych, aby wymusić inicjalizację! Zamiast tego, wykonaj poniższy skrypt w istniejącym kontenerze, po skonfigurowaniu `.env`:

```powershell
# W katalogu alice-infra/environments/develop
# Uruchomienie jawne: skrypt tworzy rolę i bazę, jeśli nie istnieją.
docker compose --env-file .env exec -T postgres bash /docker-entrypoint-initdb.d/08-init-media-database.sh
```

Następnie:

```powershell
docker compose --env-file .env config --quiet
docker compose --env-file .env up -d --build media-service alice-web
docker compose --env-file .env ps media-service alice-web
curl.exe http://127.0.0.1:19096/api/media/health
```

Frontend: `http://localhost:19080/media/`. API z Alice Web: `http://localhost:19080/api/media/health`. Lokalny port Media Service: `127.0.0.1:19096`.

**Uwaga bezpieczeństwa**: bieżące Media API nie ma kompletnej autoryzacji; środowisko nie nadaje się do publicznego wystawienia. Ruch RabbitMQ używany do transmisji danych plików wymaga osobnych testów wydajnościowych.

## Skrypty przebudowy

Z katalogu `environments/develop` (PowerShell):

```powershell
./rebuild-media.ps1  # przebudowuje alice-web i media-service, bez uruchamiania zaleznosci
./rebuild-all.ps1    # przebudowuje wszystkie obrazy ze zbiorczej listy, w tym media-service
```

`rebuild-media.ps1` uzywa `--no-deps`, wiec PostgreSQL i RabbitMQ musza juz dzialac, a baza `media` musi istniec. Skrypt nie usuwa wolumenow ani baz danych. Logi sa wyswietlane po odtworzeniu kontenerow; `Ctrl+C` konczy sledzenie logow.

## Alice News – DEV

Nowy mikroserwis `news-service` działa we wspólnym Docker Compose, z oddzielną bazą
`alice_news` w istniejącym PostgreSQL. Port API: **127.0.0.1:19090**.
Dostęp do `/actuator/health/readiness` jest sprawdzany przez healthcheck obrazu.

Pobierz kod poleceniem `./pull-all.ps1` — brakujący moduł jest klonowany
do `microservices/news`. Do samodzielnego wdrożenia w DEV użyj
`./rebuild-news.ps1`; skrypt tworzy bazę bez usuwania danych i nie
restartuje innych mikroserwisów poza zależnościami potrzebnymi na starcie.

**Ważne:** jeśli masz już prywatny plik `.env`, dopisz do niego zmienne
`NEWS_*` z aktualnego `.env.example` zamiast nadpisywać cały plik.
Automatyczne RSS i LLM pozostają domyślnie wyłączone.

Kompletne instrukcje (inicjalizacja istniejącego wolumenu, test API,
włączanie RSS, diagnostyka): [NEWS.md](NEWS.md).

## Selektywna aktualizacja DEV

Z katalogu `environments/develop`, przy działającym Docker i przygotowanym `.env`:

```powershell
.\update-all.ps1 -PlanOnly
.\update-all.ps1
```

`-PlanOnly` aktualizuje repozytoria i pokazuje plan, ale nie buduje ani nie odtwarza kontenerów; nie jest trybem bez zmian w Git. Skrypt pobiera kod z GitHub, chroni lokalne zmiany i odtwarza tylko usługi wymagające aktualizacji według zapisanego stanu źródeł/konfiguracji/obrazów. Przy pierwszym uruchomieniu bez stanu może przebudować wszystkie budowalne usługi. `-AssumeCurrentDeployed` to świadome przyjęcie aktualnych checkoutów i działających kontenerów jako stanu bazowego; nie łączyć z `-PlanOnly` przy pierwszym uruchomieniu. `-ForceRebuild` wymusza przebudowę budowalnych usług. Istniejące skrypty pull/rebuild pozostają dostępne. Nie wymuszać ponownej inicjalizacji baz przez usuwanie wolumenów.

## Alice Library (opt-in, bez wyłączania Media)

Library ma osobny PostgreSQL, użytkownika, RabbitMQ/vhost i nazwane wolumeny. Standardowy plik Compose i produkcja pozostają niezmienione. Włącz wyłącznie na develop, po zakończeniu pełnej kompilacji i testów mikroserwisu.

1. W lokalnym `.env` ustaw niezależne, niepuste `LIBRARY_DB_PASSWORD` i `LIBRARY_RABBITMQ_PASSWORD`. Google Books jest opcjonalny; klucz podaj wyłącznie w lokalnym `.env` (nie w Git).
2. Z katalogu develop: `.\update-all.ps1 -Library -PlanOnly` pobiera repozytoria, w tym Library do `microservices/library`, i wyświetla plan (nie przebudowuje kontenerów).
3. Po sprawdzeniu planu: `.\update-all.ps1 -Library` uruchamia przyrostową aktualizację z dodatkowym plikiem Compose. Alternatywnie po pobraniu kodu: `docker compose -f docker-compose.yml -f docker-compose.library.yml up -d --build library-service alice-web`.
4. Sprawdź `http://127.0.0.1:19095/actuator/health/readiness` i otwórz w Alice Web `/library/`. Menu jest widoczne tylko z włączonym override. Używaj flagi `-Library` przy następnych aktualizacjach develop, inaczej standardowy Compose nie zachowa włączonego menu.
5. Python Node należy uruchomić osobno według instrukcji Node. Do zdalnego Node można świadomie wystawić porty Library HTTP/AMQP na konkretnym zaufanym adresie LAN przez `ALICE_LIBRARY_BIND_IP`; domyślnie oba są wyłącznie na loopback. Weryfikuj firewall i nie wystawiaj interfejsów do Internetu. Przed włączeniem producer/listener wykonaj testy end-to-end.
6. Zatrzymanie Library: `docker compose -f docker-compose.yml -f docker-compose.library.yml stop library-service library-db library-rabbitmq`; potem standardowy Compose `docker compose -f docker-compose.yml up -d alice-web`. Nie używaj `down -v` ani nie zatrzymuj Media. Dane Library zostają.

Nie dodano niestwierdzonego projektu GitLab do globalnego rejestru synchronizacji. Skrypt develop zna adres GitHub przy `-Library`; lustrzane repozytorium GitLab można skonfigurować po potwierdzeniu jego istnienia.
