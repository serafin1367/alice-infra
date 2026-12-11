# Alice Weather — konfiguracja tokenu WAQI (SEC-01)

Status 11.12.2026: kod zmieniony, testy i wdrożenie niepotwierdzone. Szczegóły implementacji: [README Weather](https://github.com/serafin1367/alice-microservices-weather/blob/main/README.md). Poprzedni token pozostaje w historii Git; nie należy go używać ponownie.

## DEV i PROD

1. Uzyskaj nowy token u dostawcy WAQI i unieważnij poprzedni, jeśli dostawca to umożliwia. Nie przesyłaj klucza przez czat, logi ani Git.
2. Przed przebudową Weather dodaj nowy sekret `WAQI_TOKEN` do prywatnego `.env` w odpowiednim katalogu `environments/develop` albo `environments/production`. Oba pliki są ignorowane przez Git. Na Linux ogranicz uprawnienia pliku (np. chmod 600). Na Windows ogranicz ACL.
3. Po pobraniu aktualnych repozytoriów oraz potwierdzeniu GitLab CI, wykonaj poniższe polecenia z katalogu właściwego środowiska. W PROD stosuj obowiązującą procedurę synchronizacji GitHub–GitLab i kontroli wdrożenia.

```bash
docker compose --env-file .env config -q
docker compose --env-file .env up -d --build --no-deps weather-service
docker compose --env-file .env ps weather-service
docker compose --env-file .env exec -T weather-service sh -c 'if [ -n "$WAQI_TOKEN" ]; then echo WAQI_TOKEN_SET; else echo WAQI_TOKEN_MISSING; fi'
```

Nie uruchamiaj pełnego `docker compose config` w logowanym terminalu: może wyświetlić sekrety. Administrator Dockera ma dostęp do środowiska kontenera. Zmiana tokenu wymaga odtworzenia kontenera (sam restart nie przeładowuje środowiska).

## Kryteria odbioru

- Przy braku tokenu proces Weather uruchamia się, inne integracje pozostają dostępne; WAQI nie wykonuje żądań, endpoint jakości powietrza zwraca 503.
- Diagnostyka `GET /api/diagnostics/health` (port DEV domyślnie 19081, PROD 8081) ma pole `waqi`: CONFIGURED albo DISABLED. CONFIGURED nie potwierdza ważności tokenu.
- Przy poprawnym tokenie `GET /api/waqi/locations/default` zwraca dane dla skonfigurowanej lokalizacji. Nie wypisuj odpowiedzi zawierających informacje prywatne w publicznych logach.
- Przy błędzie transportu aplikacja nie propaguje URI żądania ani oryginalnego wyjątku HTTP. Nie włączaj śledzenia HTTP/wire, rejestrowania query stringów ani eksportu niezanonimizowanych tras przez APM/proxy.
- GitLab CI potwierdza nowe testy jednostkowe. Nie uruchamiać GitHub Actions.

Dopiero po rotacji, konfiguracji i weryfikacji odnotować SEC-01 jako ukończone. Nie przepisywać historii Git bez osobnego uzgodnienia.
