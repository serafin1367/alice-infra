# Dashboard — zabezpieczenie edycji i pobierania ikon (SEC-04)

11.12.2026. Uzgodnione założenie: jeden użytkownik, prywatna zaufana sieć, publiczny NGINX z HTTPS i Basic Auth; [docelowe tokeny API](../decisions/API_ACCESS_SECURITY.md) pozostają odłożone.

## Zmiany w kodzie
- [Dashboard](https://github.com/serafin1367/alice-microservice-dashboard/commit/dde2343fa30cbed1cc2be37814948aeda4f25f28)
- [Web](https://github.com/serafin1367/alice-web/commit/47d4e45e31a88607030d54a42749920f124b2604)

Edycja wymaga odrębnego hasła. Backend wydaje losowy token ważny 15 minut, przechowuje tylko jego skrót w RAM; nowa sesja unieważnia poprzednią. Pięć nieprawidłowych prób blokuje odblokowanie na minutę. Token w RAM przeglądarki, bez localStorage. Zakończenie edycji wysyła żądanie unieważnienia, upływ ważności i restart serwisu również blokują zapis. PUT, import i pobieranie ikony wymagają tokenu; odczyty i eksport pozostają dostępne. Stare API dowolnego URL usunięto. Nowy endpoint pobiera ikonę po ID zapisanego linku, zapisuje ją przy linku i zwraca konfigurację z nową rewizją. W razie zmiany URL najpierw zapisać link, potem ponownie otworzyć jego edycję i pobrać ikonę. Monitor nadal sprawdza zapisane URL-e; konfiguracja w RAM, wyniki dostępności w pamięci i availability.json. Ikony lokalne.

Przekierowania i źródła ikon ograniczone do origin zapisanego URL, z wyjątkiem standardowego HTTP→HTTPS na tym samym hoście. Cross-origin CDN oraz przekierowania na inny host/port mogą przestać działać; użytkownik może zapisać docelowy URL. Nie blokujemy prywatnych adresów ani nie rozwiązujemy w pełni DNS rebinding. Nie jest to pełna ochrona SSRF ani uwierzytelnianie odczytów.

## Konfiguracja
W prywatnym pliku .env odpowiedniego środowiska ustaw długie, unikalne hasło:
```dotenv
DASHBOARD_EDIT_PASSWORD=
```
Nie pozostawiaj pustej wartości, jeśli chcesz edytować. Bez hasła aplikacja pozostaje w trybie odczytu. Nie zapisuj sekretu w Git ani w .env.example. Korzystaj z HTTPS na zewnętrznym proxy, nie rejestruj treści żądań lub nagłówków zawierających hasło/token. Po pobraniu aktualnych repozytoriów i weryfikacji CI, w katalogu środowiska:
```bash
docker compose --env-file .env config -q
docker compose --env-file .env up -d --build --no-deps dashboard-service alice-web
```

## Odbiór
Sprawdzić odczyt przy braku hasła, odblokowanie prawidłowym hasłem, odrzucenie nieprawidłowego hasła, wygaśnięcie i zakończenie sesji, odrzucenie nieautoryzowanego PUT/importu/pobrania ikony, zapis nowego linku i ikony, zachowanie istniejących danych, monitoring i lokalne adresy, odrzucenie cross-origin. Testy backendu i skrypty CI zaktualizowano; brak potwierdzonego wykonania i wdrożenia. Nie oznaczać całego ryzyka sieciowego jako usuniętego.
