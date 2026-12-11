# Docelowy standard bezpieczeństwa dostępu do AliceAI — R2 / SEC-03

Data: 11.12.2026. Status: **zatwierdzona architektura docelowa; implementacja odłożona decyzją użytkownika, bez terminu**. Nie stanowi potwierdzenia aktualnej konfiguracji ani bezpieczeństwa produkcji.

## Założenia
- AliceAI jest systemem jednoosobowym, a prywatna sieć lokalna jest zaufana zgodnie z deklaracją właściciela.
- Dostęp lokalny bez dodatkowego logowania użytkownika. Dostęp z Internetu wyłącznie przez wskazaną domenę i NGINX z HTTPS oraz HTTP Basic Authentication (istniejące zabezpieczenie według właściciela).
- Przed przyszłym wdrożeniem zweryfikować konfigurację zewnętrznego NGINX, TLS, zapory, przekierowania portów i IPv6, aby nie można było ominąć bramy z Internetu.
- Bez systemu wielu użytkowników, RBAC, Keycloak, OAuth2/JWT jako nowego mechanizmu logowania do AliceAI i bez osobnej usługi tożsamości. Nie dotyczy istniejących integracji OAuth z dostawcami zewnętrznymi.

## Docelowe techniczne uwierzytelnianie API
- Osobny losowy sekret dla każdego docelowego mikroserwisu, oddzielny dla DEV i PROD. Nie jeden wspólny sekret dla całego systemu ani osobny sekret dla każdej pary usług.
- Nagłówek HTTP: `X-Alice-API-Token`. Brak lub nieprawidłowy token: HTTP 401. Poprawny token: standardowa obsługa żądania. Minimalne wewnętrzne healthchecki mogą być wyjątkiem; nie udostępniać danych domenowych bez tokenu.
- Przykładowe nazwy zmiennych: `ALICE_HEALTH_API_TOKEN`, `ALICE_BUDGET_API_TOKEN`, `ALICE_LLM_API_TOKEN`, `ALICE_MEDIA_API_TOKEN`, `ALICE_SMARTHOME_API_TOKEN`, `ALICE_KNOWLEDGE_API_TOKEN`, `ALICE_MAIL_API_TOKEN`, `ALICE_WORK_API_TOKEN`. Lista nie jest kompletna.
- Sekrety tylko w prywatnej konfiguracji środowiska lub klienta, nigdy w Git, JavaScript przeglądarki, URL ani logach. Generator ma zachowywać istniejące wartości, a przykładowe pliki konfiguracyjne zawierać wyłącznie puste pola. Rotacja ręczna na żądanie, bez automatycznej rotacji w tym etapie.
- Alice Web: NGINX wstrzykuje właściwy token po stronie serwera i nie ufa nagłówkowi przesłanemu przez przeglądarkę. Token nie trafia do klienta Web.
- Alice Desktop i Alice Node: lokalna chroniona konfiguracja tylko potrzebnych usług. Mikroserwisy: tokeny usług docelowych w konfiguracji środowiska. Nie zakładać, że wszystkie istniejące integracje korzystają z HTTP.
- Alice LLM zachowuje dostęp do udostępnionych narzędzi; nie wprowadzamy ograniczeń funkcjonalnych AI. Minimalizacja zbędnego kontekstu oraz ochrona logów pozostają przyszłymi zadaniami weryfikacyjnymi.
- Tokeny techniczne nie zastępują ochrony sieciowej ani zgody użytkownika na autonomiczne działania. Nie zmieniać istniejącego przełącznika Smart Home.

## Plan przyszłej realizacji
1. Inwentaryzacja wszystkich klientów, tras HTTP, istniejących tokenów, wyjątków diagnostycznych oraz zależności między komponentami.
2. Wspólny kontrakt weryfikacji tokenów, generator sekretów DEV/PROD i procedura ręcznej wymiany.
3. Dostosowanie Compose i NGINX, bez ujawniania sekretów.
4. Stopniowa migracja mikroserwisów oraz klientów Web, Desktop, Node i LLM; zachowanie działających integracji w czasie migracji i usunięcie przejściowych obejść po jej zakończeniu.
5. Weryfikacja poprawnych i błędnych żądań, healthchecków, komunikacji klientów, logów i braku bezpośredniego dostępu z Internetu; dokumentacja odbioru.

Nie utworzono tokenów, nie zmieniono konfiguracji ani kodu. Priorytet R2/SEC-03 pozostaje P0 jako klasyfikacja ryzyka; termin realizacji odłożony. Powrót do implementacji po osobnej decyzji użytkownika. [Roadmapa](../ROADMAP.md), [rejestr audytu](../AUDIT_REGISTER_2026-12-11.md).
