# Audyt statyczny Knowledge — 11.12.2026

Rewizje sprawdzone: Knowledge b0d784a1ddeadc12c80dab406615a961f759bf93, Web 1894c6593409add267ee7ff30bd9d9f7144502f1.

- Projekty, drzewo plików, katalogi, notatki, upload, archiwum ZIP, przenoszenie/usuwanie, tagi i wersje dokumentów: endpointy istnieją w KnowledgeProjectController.
- Szablony: KnowledgeProjectService tworzy katalog szablony dla nowych i istniejących projektów. Web app.js ma menu Nowy z szablonu, odczyt pliku i utworzenie notatki po rozwinięciu metadanych. Obsługiwane są tylko pliki Markdown; nie potwierdzono zatwierdzonego zakresu pozostałych formatów. Metadane czasu pochodzą z przeglądarki, nie serwera.
- LLM: KnowledgeChatController wywołuje profil KNOWLEDGE; przygotowanie propozycji nie jest zapisem, użytkownik stosuje propozycję odrębnym endpointem. Nie potwierdzono atomowości wszystkich wieloplikowych operacji ani pełnej kontroli dostępu.
- Trwałość: PostgreSQL i pliki projektów poza bazą. PROD Compose deklaruje bind mount do /app/storage/projects; DEV wolumen knowledge_projects. Backup musi obejmować oba rodzaje danych; wykonania restore nie potwierdzono.
- Diagnostyka: GET /api/diagnostics/health zwraca stałe status OK, nie sprawdza DB, dysku ani LLM. Nie utożsamiać dostępności HTTP z gotowością funkcjonalną.

Dokumentacja lokalna uzupełniona: [Knowledge README](https://github.com/serafin1367/alice-microservices-knowledge/blob/main/README.md) (commit d6a9a77467164458defe8efb8027da8ab96d0121), [Web — szablony](https://github.com/serafin1367/alice-web/blob/main/docs/knowledge-templates.md) (commit b4c77bb1dc0a8243948cd5e068b8037559b0ab0a). 

Otwarte: ewentualne szablony innych formatów (decyzja zakresu), test tworzenia z szablonu, bezpieczeństwo ścieżek i autoryzacji, wiarygodny readiness i backup/restore. Nie wykonano testów, wdrożeń ani zmian kodu.
