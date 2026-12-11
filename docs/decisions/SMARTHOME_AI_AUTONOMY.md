# Decyzja produktowa — autonomia Alice Smart Home (11.12.2026)

## Uzgodniony zakres
AliceAI ma jednego użytkownika. Na tym etapie nie budujemy systemu wieloużytkownikowego ani rozbudowanych ról. Użytkownik zezwolił na możliwość autonomicznego sterowania AI z jednym globalnym przełącznikiem wyłączenia. Nie dokładamy nowych ograniczeń częstotliwości ani rozbudowanych polityk urządzeń.

## Implementacja
- Przełącznik na dashboardzie Alice Web: Autonomiczne sterowanie AI.
- Domyślnie wyłączony (decyzja implementacyjna zachowująca dotychczasowe zachowanie). Trwały zapis po stronie Smart Home, niezależny od konfiguracji 3D. Brak lub błąd odczytu pliku oznacza wyłączenie.
- Włączony: LLM może samodzielnie wykonać zwykłą operację w ramach aktualnie obsługiwanego zadania przez wewnętrzny endpoint /api/smarthome/ai-actions. Backend kontroluje stan przełącznika przed wysłaniem polecenia. Nie dodano cyklicznego ani działającego w tle agenta; trwałe automatyzacje należą do przyszłego Alice Flow.
- Wyłączony: autonomiczne akcje są blokowane, natomiast ręczne sterowanie i istniejące propozycje na bezpośrednią prośbę użytkownika z jego potwierdzeniem pozostają dostępne. Odczyty stanów i istniejące automatyzacje Home Assistant działają niezależnie.
- Zachowujemy istniejące wymaganie potwierdzenia dla operacji oznaczonych wcześniej jako wrażliwe, bez rozszerzania listy. Wyłączenie autonomii nie cofa ani nie anuluje operacji już wysłanych do HA.
- Nie jest to uwierzytelnianie. Dostęp do sieci i API, w tym modyfikacja przełącznika, wymaga odrębnej ochrony infrastrukturalnej. NGINX nie udostępnia dedykowanego endpointu autonomicznych akcji; LLM korzysta z komunikacji wewnętrznej.

## Propozycje przyszłego rozwoju — bez implementacji na tym etapie
1. Zapobieganie zapętleniu i wielokrotnemu wykonywaniu tego samego polecenia.
2. Limity częstotliwości i cooldown autonomicznych operacji.
3. Rozszerzone rozróżnianie źródła operacji (użytkownik, AI, automatyzacja), trwała historia i audyt.
4. Sprawdzanie aktualnego stanu encji przed operacją i pomijanie zbędnych zmian.
5. Polityki poszczególnych encji, scen, skryptów i dodatkowe mechanizmy zatwierdzania, jeśli pojawi się potrzeba.
6. Autonomiczne zadania planowane w Alice Flow, niezależnie od bieżącej rozmowy.

## Rewizje i odbiór
- [Smart Home](https://github.com/serafin1367/alice-microservices-smarthome/commit/42c7fe63b062092a9efa6f4bb113e99d678ada70)
- [LLM](https://github.com/serafin1367/alice-microservices-llm/commit/3949ef5fd216f2250c89ba29cc0e680793d9850b)
- [Web](https://github.com/serafin1367/alice-web/commit/61bc39655aedfdcd085f1aed70a0bab282bb318e)

Testy backendu i LLM dodano do kodu. Nie potwierdzono uruchomienia testów, wdrożenia ani sterowania rzeczywistymi urządzeniami. Kryterium odbioru: domyślne wyłączenie, zapis po restarcie, blokada autonomicznych wywołań po wyłączeniu, poprawne działanie ręcznych i zatwierdzonych poleceń, działanie zwykłych akcji AI po włączeniu. Nie oznaczać całego pierwotnego ryzyka autoryzacji jako usuniętego.
