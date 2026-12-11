# Audyt statyczny Alice Web / Desktop — 11.12.2026

Zakres: wybrane integracje Media i News, odtwarzanie, różnice zakresu interfejsów; nie pełny audyt UI. Rewizje: Web d1c9d7421575a0641188f728463707a2599e0538, Desktop 7df7102cf6c7e8e57fa2c7980b2aaa3d4613c9f7, News 2a9a4c28d3e1abca9249347fa73267241ef9a5f7.

| Obszar | Wynik przeglądu kodu |
| --- | --- |
| Playlisty Web | public/media/app.js: „Odtwórz całą” pobiera /playlists/{id}/items i przekazuje wszystkie zwrócone pozycje do playQueue z resetRepeat=true. |
| Nawigacja odtwarzaczy | app.js i public/shared/background-player.js: osobna nawigacja odcinków anime, kolejka muzyczna, synchronizacja BroadcastChannel. |
| Duplikaty i backupy | app.js: oddzielne widoki, zgodna semantyka SHA-256, backupy bez operacji usuwania. |
| Kwarantanna | public/media/quarantine/app.js: fetch, wybór wielu pozycji z bieżącej strony, przywracanie/usuwanie, potwierdzenie trwałego usunięcia. |
| News: oznaczenie przeczytanego | public/news/experience.js changeState: PATCH /api/news/articles/{id}/state; dla isRead aktualizacja lokalna bez loadArticles. app.js zachowuje kartę w widoku nieprzeczytanych do następnego jawnego odświeżenia, aby zachować aktywny lektor. |
| News: kontrakt | nginx/default.conf.template dopuszcza PATCH dla tej trasy; NewsReadingController w backendzie obsługuje PATCH. |
| TTS News | Web ma oddzielne moduły narracji przeglądarkowej i FormsSpeech; zmiana widoku zatrzymuje obie narracje. |
| Desktop | Osobna aplikacja pywebview/Python/JS; menu i config/services.json zawierają m.in. pogodę, kalendarz, pocztę, kontakty, pracę, zakupy, LLM. W sprawdzonym menu i konfiguracji brak osobnych modułów Media i News. Użytkownik potwierdził docelowo podobną funkcjonalność obu interfejsów, ale zakres ustala osobno dla każdej funkcji; nie klasyfikować automatycznie jako usterki. [Decyzja](../decisions/WEB_DESKTOP_SCOPE.md). |

## Dokumentacja i ryzyka

- Web: skorygowano nieaktualny opis Media jako szkieletu i brakującej trasy NGINX w [lokalnej dokumentacji](https://github.com/serafin1367/alice-web/blob/main/docs/MEDIA-INTEGRATION.md), commit 1894c6593409add267ee7ff30bd9d9f7144502f1.
- NGINX News: komentarz w kodzie wskazuje brak indywidualnego uwierzytelnienia użytkowników LAN; zabezpieczenie tras administracyjnych przez token po stronie serwera i niestandardowy nagłówek nie zastępuje autoryzacji użytkownika. Nie zmieniano modelu bezpieczeństwa.
- Nie sprawdzono jeszcze pełnych integracji kalendarza, poczty, kontaktów, Knowledge ani wszystkich testów przeglądarkowych. Brak testów uruchomieniowych, CI i potwierdzenia produkcyjnego w tym audycie.
- Kolejny etap: LLM i Speech oraz pozostałe moduły. Decyzja o ewentualnym rozszerzeniu Desktop na Media/News pozostaje otwarta.

Źródła: [Web app.js](https://github.com/serafin1367/alice-web/blob/d1c9d7421575a0641188f728463707a2599e0538/public/media/app.js), [News experience.js](https://github.com/serafin1367/alice-web/blob/d1c9d7421575a0641188f728463707a2599e0538/public/news/experience.js), [Desktop menu.js](https://github.com/serafin1367/alice-desktop/blob/7df7102cf6c7e8e57fa2c7980b2aaa3d4613c9f7/web/js/menu.js).

Nie zmieniano kodu funkcjonalnego ani środowisk.
