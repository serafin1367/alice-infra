# Audyt statyczny LLM i Speech — 11.12.2026

Rewizje: LLM 5eceb719000d14149b4e47d236857caf526ecae3, Speech 5b406a5991e560cbfab83683d24cbbaafeff5713. Zakres: wybrane kontrolery i serwisy, kod Web Assistant i dokumentacja; nie pełny audyt bezpieczeństwa.

| Obszar | Ustalenie |
| --- | --- |
| Profil głównej Alice | AssistantController: bootstrap, rozmowy, wiadomości, streaming, kontekst, eksport; weryfikacja powiązania rozmowy z profilem PRIMARY_ASSISTANT. |
| Historia i kontekst | LlmConversationService: trwałe wiadomości, gałęzie, streszczenie kontekstu, szacowanie tokenów; nie jest to dowód pełnej pamięci długoterminowej preferencji i epizodów między rozmowami. |
| Delegacja | PrimaryAssistantOrchestrator i AssistantDelegationService: ograniczona delegacja, kontrola dozwolonych celów, synteza wyników i blokada powtarzania identycznej delegacji. Nie potwierdzono wszystkich docelowych kontraktów z wizji. |
| Flow | Istnieją mechanizmy harmonogramów i propozycji komend; odrębnego, kompletnego silnika Flow nie potwierdzono w sprawdzonym zakresie. |
| Uprawnienia Node | NodeCommandProposalService: polityki, stan PENDING_CONFIRMATION, potwierdzanie/odrzucanie; nie dowodzi pełnej autoryzacji użytkownika. |
| Speech | gateway.js: TTS przez RabbitMQ, wybór aktywnego workera, API zadań/historii, token serwisowy. job-store.js: trwałe MP3, kontrola rozmiaru i SHA-256, retencja, przerwane zadania po restarcie FAILED. |
| STT | Brak potwierdzenia centralnego STT/Whisper w Speech; istniejący lokalny Vosk w Desktop to odrębna ścieżka. |
| Diagnostyka | Speech /health opiera się na połączeniu gateway z RabbitMQ, a nie na zdolności workera do syntezy. Raport użytkownika wskazuje dostępne LLM i Speech, lecz nie potwierdza generowania MP3, STT ani jakości odpowiedzi. |

## Ryzyka do odrębnego sprawdzenia

- NodeCommandProposalService.confirm odczytuje stan PENDING_CONFIRMATION, wysyła komendę i dopiero później aktualizuje stan warunkowo. Możliwe podwójne wysłanie przy równoczesnych potwierdzeniach, o ile nie chroni przed tym inna warstwa. Wymagany test współbieżności i sprawdzenie transakcji/idempotencji; nie potwierdzono wystąpienia błędu w runtime.
- Potwierdzenie krótkim „tak” odnosi się do ostatniej oczekującej propozycji w rozmowie; zweryfikować jednoznaczność zgody przy kilku propozycjach.
- Token Speech i nagłówki gateway nie zastępują indywidualnego uwierzytelnienia użytkownika. Ochrona HTTP LLM i egzekwowanie uprawnień przy delegacji pozostają do pełnego audytu.
- Pamięć długoterminowa, uczenie, cele, trwała delegacja/Flow i nocne zadania pozostają wymaganiami do osobnego potwierdzenia, nie oznaczać jako gotowe na podstawie historii rozmów lub obecności schedulera.

## Źródła

- [AssistantController](https://github.com/serafin1367/alice-microservices-llm/blob/5eceb719000d14149b4e47d236857caf526ecae3/src/main/java/alice/llm/controller/AssistantController.java)
- [PrimaryAssistantOrchestrator](https://github.com/serafin1367/alice-microservices-llm/blob/5eceb719000d14149b4e47d236857caf526ecae3/src/main/java/alice/llm/service/PrimaryAssistantOrchestrator.java)
- [NodeCommandProposalService](https://github.com/serafin1367/alice-microservices-llm/blob/5eceb719000d14149b4e47d236857caf526ecae3/src/main/java/alice/llm/service/NodeCommandProposalService.java)
- [Speech gateway](https://github.com/serafin1367/alice-speech-service/blob/5b406a5991e560cbfab83683d24cbbaafeff5713/src/gateway.js), [job-store](https://github.com/serafin1367/alice-speech-service/blob/5b406a5991e560cbfab83683d24cbbaafeff5713/src/job-store.js)
- [Wizja Assistant](../product/assistant/VISION.md), [wdrożenie Speech](../SPEECH_DEPLOYMENT.md).

Nie wykonano testów, wdrożenia ani zmian kodu. Dodatkowe kontrole PostgreSQL i RabbitMQ pominięte na wcześniejszą decyzję użytkownika.

Decyzja użytkownika 11.12.2026: Alice Flow i pamięć trwała pozostają w roadmapie, poza kryteriami bieżącego odbioru.
