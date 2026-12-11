# Centralny rejestr ustaleń audytu — 11.12.2026

Priorytety P0 → P1 → P2 zatwierdzone przez użytkownika 11.12.2026. Kolejność grup zatwierdzona; szczegółowe kryteria akceptacji i terminy ustalane przy realizacji. Potwierdzony oznacza obserwację w kodzie, nie odtworzony incydent. Wszystkie pozycje są otwarte lub wymagają weryfikacji. Rejestr grupuje ustalenia, nie zastępuje szczegółowych raportów ani GitLab Issues. P0: bezpieczeństwo, P1: integralność danych i stabilność, P2: optymalizacje i braki zakresu. Nie utworzono zadań w GitLab.

| ID | Priorytet | Obszar | Status dowodu | Zadanie | Raport |
| --- | --- | --- | --- | --- | --- |
| SEC-01 | P0 | Weather | Kod zmieniony; odbiór otwarty | Usunięto literalny token, wstrzyknięcie przez WAQI_TOKEN, bezpieczne błędy; pozostały rotacja, konfiguracja DEV/PROD i testy | [WEATHER](audits/WEATHER_2026-12-11.md) |
| SEC-02 | P0 | Smart Home / API | Zakres zmieniony; przełącznik zaimplementowany, odbiór otwarty | Jednoosobowy system: opcjonalne autonomiczne sterowanie AI; pozostałe ograniczenia jako propozycje rozwoju. Ochrona dostępu sieciowego do API pozostaje osobnym ryzykiem | [SMARTHOME](audits/SMARTHOME_2026-12-11.md), [decyzja](decisions/SMARTHOME_AI_AUTONOMY.md) |
| SEC-03 | P0 | Health / Budget / pozostałe API | Architektura zatwierdzona; implementacja odłożona | Prywatna zaufana sieć, publiczny NGINX z HTTPS i Basic Auth, docelowo osobny token API dla mikroserwisu; minimalizacja zbędnego kontekstu i ochrona logów do przyszłej weryfikacji. Nie uznawać ryzyka za usunięte | [Decyzja R2](decisions/API_ACCESS_SECURITY.md), [HEALTH](audits/HEALTH_2026-12-11.md), [BUDGET](audits/BUDGET_2026-12-11.md) |
| SEC-04 | P0 | Dashboard | Kod zmieniony; odbiór otwarty | Sesja edycyjna 15 min, ikony wyłącznie dla zapisanych ID, kontrola origin przekierowań i ikon, zachowane RAM/cache i LAN. Ochrona DNS i wspólne tokeny API pozostają przyszłymi zadaniami | [Instrukcja](operations/DASHBOARD_EDIT_SECURITY.md), [SUPPLEMENT](audits/SUPPLEMENT_2026-12-11.md) |
| DATA-01 | P1 | Budget | Ryzyko | Deduplikacja bez utraty prawidłowych transakcji, atomowy import, test współbieżności | [BUDGET](audits/BUDGET_2026-12-11.md) |
| DATA-02 | P1 | Budget | Brak/ryzyko | Uzgadnianie sald i raport importu | [BUDGET](audits/BUDGET_2026-12-11.md) |
| DATA-03 | P1 | Health | Potwierdzony/ryzyko | Natywny CSV: deduplikacja i zgodna walidacja dry-run/zapis | [HEALTH](audits/HEALTH_2026-12-11.md) |
| DATA-04 | P1 | Health | Potwierdzony | Rozróżnienie nieznanej ilości błonnika od zera | [HEALTH](audits/HEALTH_2026-12-11.md) |
| WORK-01 | P1 | Work | Potwierdzony | Wspólna semantyka zakresu raportów czasu pracy Web/Desktop | [WORK](audits/WORK_2026-12-11.md) |
| WORK-02 | P1 | Work | Ryzyko | Paginacja Jira: kontrola postępu; idempotentny stop sesji | [WORK](audits/WORK_2026-12-11.md) |
| LLM-01 | P1 | LLM / Node | Ryzyko | Idempotencja potwierdzania komend, jednoznaczna zgoda | [LLM_SPEECH](audits/LLM_SPEECH_2026-12-11.md) |
| MEDIA-01 | P1 | Media | Potwierdzony | Usunąć premię lokalnych tytułów +0,25 sprzeczną z P4a | [MEDIA_NODE](audits/MEDIA_NODE_2026-12-11.md) |
| MEDIA-02 | P1 | Media / Node | Do weryfikacji | Wycofanie P8 w kodzie, rzeczywisty zapis hashy, historia usuwania, kompletność migracji wymagań | [MEDIA_NODE](audits/MEDIA_NODE_2026-12-11.md) |
| SHOP-01 | P1 | Shopping | Potwierdzony | Wyszukiwanie Web po stronie serwera zamiast pierwszych 30 produktów | [SHOPPING](audits/SHOPPING_2026-12-11.md) |
| SHOP-02 | P1 | Shopping | Potwierdzony | Desktop: dynamiczne kategorie i pełna dostępność katalogu | [SHOPPING](audits/SHOPPING_2026-12-11.md) |
| OBS-01 | P1 | Diagnostics / usługi | Potwierdzony | Rozdzielić liveness/readiness, interpretować odpowiedzi statusowe, test zależności per usługa | [SUPPLEMENT](audits/SUPPLEMENT_2026-12-11.md), [KNOWLEDGE](audits/KNOWLEDGE_2026-12-11.md), [BUDGET](audits/BUDGET_2026-12-11.md), [WORK](audits/WORK_2026-12-11.md), [WEATHER](audits/WEATHER_2026-12-11.md), [SMARTHOME](audits/SMARTHOME_2026-12-11.md), [SHOPPING](audits/SHOPPING_2026-12-11.md), [LLM_SPEECH](audits/LLM_SPEECH_2026-12-11.md) |
| OBS-02 | P1 | Weather | Ryzyko | Wiek danych, lastSuccess i częściowe awarie źródeł; izolacja zapisu prognoz | [WEATHER](audits/WEATHER_2026-12-11.md) |
| INFRA-01 | P1 | Infra | Do weryfikacji | Backup/restore, fizyczna topologia, Docker, aktualny CI i migracja GitLab Issues | [INFRA](audits/INFRA_2026-12-11.md) |
| MAIL-01 | P1 | Time / Mail | Do weryfikacji | OAuth callback, trasy usuwania wydarzeń, integracyjne testy Google i poczty | [TIME_MAIL](audits/TIME_MAIL_2026-12-11.md) |
| NEWS-01 | P2 | News | Do weryfikacji | Świeżość per źródło, konfiguracja tokenu i współbieżność RSS | [SUPPLEMENT](audits/SUPPLEMENT_2026-12-11.md) |
| SPEECH-01 | P2 | Speech | Do weryfikacji | Test rzeczywistego TTS i gotowości workera, zakres centralnego STT | [LLM_SPEECH](audits/LLM_SPEECH_2026-12-11.md) |
| HEALTH-01 | P2 | Health | Do weryfikacji | Odzyskiwanie przerwanych podsumowań AI | [HEALTH](audits/HEALTH_2026-12-11.md) |
| WORK-03 | P2 | Work | Optymalizacja | Rozważyć synchronizację przyrostową Jira z zachowaniem rekonsyliacji widoczności | [WORK](audits/WORK_2026-12-11.md) |
| HOME-01 | P2 | Smart Home / Dashboard | Ryzyko | Konflikty równoczesnej edycji, trwałość konfiguracji i backup | [SMARTHOME](audits/SMARTHOME_2026-12-11.md), [SUPPLEMENT](audits/SUPPLEMENT_2026-12-11.md) |
| WEB-01 | P2 | Web Calendar | Brak uzgodniony | Tworzenie wydarzeń całodniowych w samym kalendarzu — do późniejszego uzupełnienia | [TIME_MAIL](audits/TIME_MAIL_2026-12-11.md) |
| PLAT-01 | P2 | Web / Desktop | Decyzja zakresu | Zarządzanie katalogiem Shopping w Web, Media/News/Budget/Health/Smart Home w Desktop; indywidualnie ustalić zakres | [WEB_DESKTOP](audits/WEB_DESKTOP_2026-12-11.md), [SHOPPING](audits/SHOPPING_2026-12-11.md), [BUDGET](audits/BUDGET_2026-12-11.md), [HEALTH](audits/HEALTH_2026-12-11.md), [SMARTHOME](audits/SMARTHOME_2026-12-11.md) |
| KNOW-01 | P2 | Knowledge | Decyzja zakresu | Szablony innych formatów niż Markdown; testy i bezpieczeństwo ścieżek | [KNOWLEDGE](audits/KNOWLEDGE_2026-12-11.md) |
| EXT-01 | P2 | Browser Extension | Do weryfikacji | CI, prywatność kontekstu strony, autoryzacja LLM | [SUPPLEMENT](audits/SUPPLEMENT_2026-12-11.md) |
| MEDIA-03 | P2 | Media | Do weryfikacji | Statystyki, kompletność sezonów, audio/napisy, regresja kolejki playlist | [MEDIA_NODE](audits/MEDIA_NODE_2026-12-11.md), [WEB_DESKTOP](audits/WEB_DESKTOP_2026-12-11.md) |

## Poza bieżącym odbiorem

Alice Flow i pamięć trwała pozostają w roadmapie. P8 Media wycofane, nie przywracać organizatora; sprawdzić stan rollbacku. Web/Desktop docelowo podobne, zakres funkcji ustalany indywidualnie. Dodatkowe testy RabbitMQ i PostgreSQL pominięto decyzją użytkownika, nie oznaczać jako wykonanych.

## Zatwierdzona kolejność prac

Najpierw P0 i ryzyka utraty danych, potem poprawki raportowania i komend, następnie monitoring i regresje UI. Przed implementacją ustalić kryteria akceptacji i testy; nie dokonywać zmian produkcyjnych w ramach audytu.

## Postęp SEC-01 — 11.12.2026

Kod Weather: [41aa7d8](https://github.com/serafin1367/alice-microservices-weather/commit/41aa7d8d6dc9eb36c443b6749095819d2594e2d7). Konfiguracja Compose DEV/PROD i pliki przykładowe w Infra. Dodano testy jednostkowe, nie uruchomiono ich w audycie. Zadanie pozostaje otwarte do rotacji poprzedniego tokenu, wprowadzenia nowego sekretu w obu środowiskach i potwierdzenia CI oraz działania WAQI. [Instrukcja](operations/WAQI_TOKEN.md).

## Decyzja SEC-03 — 11.12.2026

Użytkownik zatwierdził docelowy standard dostępu do API i odłożył jego wdrożenie. Priorytet bezpieczeństwa pozostaje P0, ale zadanie nie blokuje przejścia do kolejnych pozycji bieżącego audytu. Nie zmieniano kodu, portów, sekretów ani NGINX. Nie potwierdzono rzeczywistej ochrony zewnętrznej instalacji. Szczegóły: [API_ACCESS_SECURITY](decisions/API_ACCESS_SECURITY.md).

## Postęp SEC-04 — 11.12.2026

Zmiany Dashboard i Web zapisano na main. Dodano konfigurację DEV/PROD. Brak hasła oznacza tryb odczytu. Nie uruchomiono wdrożenia ani nie potwierdzono CI. Szczegóły i kryteria odbioru: [DASHBOARD_EDIT_SECURITY](operations/DASHBOARD_EDIT_SECURITY.md).
