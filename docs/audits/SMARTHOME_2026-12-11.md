# Audyt statyczny Smart Home — 11.12.2026

Rewizje: Smart Home 248e4b0012fa33a7b4351e5441790c63566713cb, Web 86c6baadfd899604b44e09e210f991b6235ff4d7, Desktop 7df7102cf6c7e8e57fa2c7980b2aaa3d4613c9f7.

## Potwierdzone w kodzie
- Node.js jako brama REST do Home Assistant, token Bearer wychodzący, filtrowanie encji i wybranych poufnych atrybutów, odczyt stanów i historii (zakres 1–48 h).
- Lista dozwolonych domen i usług, pole potwierdzenia wybranych operacji, aktywacja scen; nie zastępują autoryzacji użytkownika.
- Konfiguracja modelu 3D: budynek, urządzenia, meble, ustawienia. Walidacja i zapis JSON poprzez plik tymczasowy i rename. Home Assistant pozostaje źródłem stanów i historii.
- Web: dashboard, encje, model 3D, edytory i wykres historii czujników. W sprawdzonym drzewie Desktop nie znaleziono osobnego modułu Smart Home; zakres do indywidualnego ustalenia.
- /api/smarthome/status rzeczywiście odpytuje HA, zwraca configured/connected. /health i /api/diagnostics/health podają jedynie stan procesu i konfiguracji, nie łączność HA.

## Ryzyka i zalecenia
1. **P0 — autoryzacja sterowania:** w sprawdzonym routerze brak indywidualnego uwierzytelniania i kontroli uprawnień klienta. NGINX przekazuje /api/smarthome/ do serwisu. Pole confirmed jest dostarczane przez klienta, więc samo nie stanowi dowodu świadomej zgody. Należy zweryfikować całą granicę dostępu i egzekwować uprawnienia po stronie serwera. Nie potwierdzono publicznej ekspozycji ani incydentu.
2. **Zakres akcji:** lista dopuszcza uruchamianie scen i skryptów, których skutki zależą od konfiguracji HA. Weryfikacja nazwy domeny i usługi nie wystarcza do oceny bezpieczeństwa całej operacji; wymagane ograniczenia do konkretnych encji i walidacja danych usług. Nie odczytywano rzeczywistych konfiguracji HA ani nie wykonywano akcji.
3. **Gotowość:** monitorowanie samego HTTP 200 z /status również niewystarczające, bo może zawierać connected:false. Diagnostyka centralna powinna interpretować pola odpowiedzi i odróżniać awarię HA od awarii procesu.
4. **Trwałość konfiguracji:** zapis przez rename chroni przed częścią błędów zapisu, nie gwarantuje kontroli konfliktów równoczesnej edycji ani backupu. Wymagany test równoległych zmian i odtworzenia danych 3D.
5. **Prywatność:** filtrowanie nazw wybranych atrybutów nie stanowi pełnego mechanizmu ochrony danych o domu. Sprawdzić zakres udostępniania historii i stanów encji oraz retencję logów.

Źródła: [server.js](https://github.com/serafin1367/alice-microservices-smarthome/blob/248e4b0012fa33a7b4351e5441790c63566713cb/server.js), [README](https://github.com/serafin1367/alice-microservices-smarthome/blob/248e4b0012fa33a7b4351e5441790c63566713cb/README.md), [Web model 3D](https://github.com/serafin1367/alice-web/tree/86c6baadfd899604b44e09e210f991b6235ff4d7/public/smarthome/model-3d).

Audyt statyczny. Bez połączenia z rzeczywistym HA, sterowania urządzeniami, zmian automatyzacji, testów i wdrożenia.
