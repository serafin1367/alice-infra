# Diagnostyka Alice Web — MVP (2026-11-27)

Widok: `/diagnostics/`. Aktualne Compose DEV i PROD budują `diagnostics-service` z `../../../microservices/diagnostics` (repozytorium [alice-diagnostics-service](https://github.com/serafin1367/alice-diagnostics-service)). Usługa nie wymaga profilu `diagnostics`. Z katalogu środowiska: `docker compose up -d --build diagnostics-service alice-web`. Speech nadal wymaga własnego profilu `speech`.

Endpoint `GET /api/diagnostics/status` zwraca status HTTP wybranych usług, połączenie TCP z PostgreSQL i stan RabbitMQ przez Management API. Interfejs odpytuje go co 30 sekund bez przeładowania. Nie pokazuje tokenów ani haseł.

**Ograniczenia:** status PostgreSQL oznacza wyłącznie otwarte połączenie TCP, nie test zapytania SQL. Metryki pamięci są widoczne z przestrzeni kontenera, nie są pełnym pomiarem hosta Proxmox. Dostęp do Docker API jest domyślnie wyłączony, ponieważ podmontowanie `docker.sock`, nawet tylko do odczytu, może dać uprawnienia administracyjne do hosta. Lista kontenerów będzie niedostępna, dopóki nie powstanie bezpieczny pośrednik z ograniczonymi uprawnieniami. Niektóre usługi nie mają potwierdzonego endpointu `/health` i mogą być oznaczone jako niedostępne mimo działania; należy zweryfikować kontrakty. W obu Compose diagnostyka jest usługą podstawową; faktyczne uruchomienie w PROD nie zostało sprawdzone.

**Bezpieczeństwo:** endpoint zawiera dane operacyjne; przed udostępnieniem Alice Web poza zaufaną sieć należy dodać autoryzację do `/api/diagnostics/status`. Nie uruchamiaj go publicznie bez kontroli dostępu.

Zmiany zapisane w repozytoriach, ale nie potwierdzono uruchomienia, testów CI ani wdrożenia na serwerze.

## Aktualizacja konfiguracji — 11.12.2026

DEV deklaruje 18 endpointów HTTP, PROD 17 (bez IoT Workshop). W obu listach jest opcjonalny Speech, dlatego jego brak może wymagać odrębnej interpretacji statusu. Aktualny kontrakt API i pozostałe mechanizmy monitoringu należy weryfikować w repozytorium diagnostyki. [Topologia](service-topology.md). Opis MVP pozostaje historyczny tam, gdzie nie potwierdzono aktualnej implementacji.
