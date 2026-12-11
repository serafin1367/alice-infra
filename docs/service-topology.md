# Topologia usług AliceAI

> Audyt statyczny 11.12.2026, commit źródłowy 3d2834e4d0b83050db066a9c2caa73127f8354b2. Źródła: [DEV Compose](../environments/develop/docker-compose.yml), [PROD Compose](../environments/production/docker-compose.yml). To konfiguracja deklarowana, nie inwentaryzacja uruchomionych hostów.

## Model wdrożenia

Alice Web jest bramą HTTP do usług aplikacyjnych. Usługi Compose komunikują się wewnętrznie nazwami DNS usług; wspólne PostgreSQL 17 (max_connections=200) i RabbitMQ 3-management działają w obu konfiguracjach. Alice Node to agent zewnętrzny, nie kontener tego stacku. Node Manager i Media używają RabbitMQ. Speech wymaga profilu speech i zewnętrznych wykonawców zgodnie z [instrukcją](SPEECH_DEPLOYMENT.md).

DEV definiuje 21 usług Compose, PROD 19; obie liczby obejmują opcjonalny Speech oraz infrastrukturę, nie oznaczają liczby działających mikroserwisów. Tylko DEV deklaruje MailHog i IoT Workshop. Diagnostyka jest usługą podstawową obu konfiguracji, nie profilem.

## Publikowane porty

Poniżej wpisy portów z Compose (zmienne można nadpisać w lokalnym .env; brak publikacji nie oznacza braku dostępu w sieci Compose).

| Usługa | DEV | PROD |
| --- | --- | --- |
| alice-web | "${ALICE_WEB_BIND_IP:-127.0.0.1}:${ALICE_WEB_PUBLIC_PORT:-19080}:80" | "${ALICE_WEB_BIND_IP:-127.0.0.1}:${ALICE_WEB_PUBLIC_PORT:-8080}:80" |
| dashboard-service | brak publikacji w Compose | brak publikacji w Compose |
| postgres | "${POSTGRES_PORT:-55432}:5432" | "${POSTGRES_PORT:-5432}:5432" |
| diagnostics-service | brak publikacji w Compose | brak publikacji w Compose |
| speech-service | brak publikacji w Compose | brak publikacji w Compose |
| rabbitmq | "${RABBITMQ_AMQP_PORT:-55672}:5672"; "${RABBITMQ_MANAGEMENT_PORT:-15673}:15672" | "${RABBITMQ_AMQP_PORT:-5672}:5672"; "${RABBITMQ_MANAGEMENT_PORT:-15672}:15672" |
| node-manager-service | brak publikacji w Compose | brak publikacji w Compose |
| iot-workshop | "127.0.0.1:${IOT_WORKSHOP_PUBLIC_PORT:-19098}:8080" | — |
| media-service | "127.0.0.1:${MEDIA_PUBLIC_PORT:-19096}:8096" | brak publikacji w Compose |
| weather-service | "${WEATHER_PUBLIC_PORT:-19081}:8081" | "${WEATHER_PUBLIC_PORT:-8081}:8081" |
| news-service | "127.0.0.1:${NEWS_PUBLIC_PORT:-19090}:8080" | "127.0.0.1:${NEWS_PUBLIC_PORT:-19090}:8080" |
| time-coordinator-service | "${TIME_COORDINATOR_PUBLIC_PORT:-19082}:8082" | "${TIME_COORDINATOR_PUBLIC_PORT:-8082}:8082" |
| mailhog | "${MAILHOG_SMTP_PORT:-11125}:1025"; "${MAILHOG_UI_PORT:-19025}:8025" | — |
| mail-service | "${MAIL_PUBLIC_PORT:-19083}:8083" | "${MAIL_PUBLIC_PORT:-8083}:8083" |
| llm-service | "${LLM_PUBLIC_PORT:-8084}:8084" | "${LLM_PUBLIC_PORT:-8084}:8084" |
| work-service | "${WORK_PUBLIC_PORT:-19085}:8085" | "${WORK_PUBLIC_PORT:-8085}:8085" |
| shopping-service | "${SHOPPING_PUBLIC_PORT:-19086}:8086" | "${SHOPPING_PUBLIC_PORT:-8086}:8086" |
| knowledge-service | "${KNOWLEDGE_PUBLIC_PORT:-19087}:8087" | "${KNOWLEDGE_PUBLIC_PORT:-8087}:8087" |
| budget-service | "${BUDGET_PUBLIC_PORT:-19088}:8087" | "${BUDGET_PUBLIC_PORT:-8090}:8087" |
| health-service | "127.0.0.1:${HEALTH_PUBLIC_PORT:-19089}:8089" | "${HEALTH_PUBLIC_PORT:-8089}:8089" |
| smarthome-service | "127.0.0.1:${SMARTHOME_PUBLIC_PORT:-19091}:8091" | brak publikacji w Compose |

## Dane

- Wspólny PostgreSQL, osobne logiczne bazy usług: Weather, Time Coordinator, Mail, LLM, Work, Shopping, Knowledge, Budget, Health, News, Media. IoT Workshop w DEV.
- Media domyślnie używa bazy media w DEV i alice_media w PROD. News: alice_news w obu.
- Dashboard: dashboard_data; Speech: speech_data; Smart Home: smarthome_data. PostgreSQL i RabbitMQ mają własne wolumeny.
- DEV deklaruje dodatkowe wolumeny work_attachments i knowledge_projects; PROD używa m.in. bind mountów dla załączników Mail i Work. Szczegółowe ścieżki i politykę backupu należy weryfikować w Compose i skryptach wdrożenia.
- Skrypty inicjalizacji PostgreSQL uruchamiają się przy inicjalizacji pustego wolumenu, a nie automatycznie po każdej aktualizacji.

## Diagnostyka i otwarte kwestie

Lista DIAGNOSTICS_SERVICES deklaruje 18 endpointów DEV i 17 PROD, w tym opcjonalny Speech. Nie jest to wynik kontroli kondycji. [Diagnostyka](DIAGNOSTICS.md).

- DEV nie przekazuje jawnie HEALTH_UPSTREAM do Alice Web, PROD tak; należy sprawdzić wartość domyślną w Web przed uznaniem tego za usterkę.
- Część portów jest publikowana bez jawnego adresu loopback: zweryfikować firewall, binding i dostępność z sieci; nie zakładać publicznej ekspozycji.
- Fizyczne przypisanie usług do hostów/VM, rzeczywiste nadpisania .env, aktualne kontenery, stan backup/restore i bezpieczeństwo endpointów nie zostały zweryfikowane. Uzupełnić po odczycie środowisk, bez ujawniania sekretów.

## Aktualizacje

[DEV](../environments/develop/README.md) — update-all.ps1; [PROD](../environments/production/UPDATE.md) — update.sh. Synchronizacja GitHub–GitLab nie jest wdrożeniem.
