# Selektywna aktualizacja produkcji

Z katalogu `environments/production`:

```bash
./update.sh
```

Skrypt aktualizuje repozytoria z ich skonfigurowanego `origin` (GitLab lub GitHub), wyłącznie przez fast-forward na `main` (albo `DEPLOY_BRANCH`). Klonuje brakujące wymagane repozytoria, a dodatkowe istniejące checkouty bezpośrednio w katalogu workspace i `microservices/` także aktualizuje. Speech jest klonowany, gdy włączono jego profil, albo aktualizowany, gdy checkout już istnieje. Zmiana repozytorium bez odpowiadającej usługi Compose nie powoduje restartu.

Buduje tylko obrazy zmienionych usług aplikacyjnych, następnie odtwarza odpowiadające im kontenery z `--no-deps` i sprawdza ich stan przez `--wait`. PostgreSQL i RabbitMQ muszą już działać; skrypt ich nie odtwarza ani nie usuwa wolumenów. Dla Speech przed odtworzeniem wykonuje backup istniejącego woluminu do `ALICE_SPEECH_BACKUP_DIR` (domyślnie `/var/backups/alice/speech`). Wymagane są Bash, Git, flock, Docker Compose V2 oraz dostęp do repozytoriów.

```bash
./update.sh --pull-only
```

Pobiera kod bez uruchamiania Dockera. W obu trybach oczekujące wdrożenia zapisywane są w `.alice-production-update/<projekt>/` w katalogu workspace; kolejny start ponawia nieudane lub odłożone wdrożenie. Skrypt nie rozpoznaje wcześniejszych ręcznych pulli sprzed jego pierwszego uruchomienia. Repozytoria z lokalnymi zmianami śledzonymi przez Git, inną gałęzią lub rozbieżną historią nie są nadpisywane. Błąd aktualizacji któregokolwiek repozytorium blokuje etap Docker. Nie uruchamiaj jednocześnie innych skryptów wdrożeniowych.

Jeśli zmieniono produkcyjny Compose lub skrypty inicjalizacji baz w infra, selektywne wdrożenie zostaje wstrzymane. Przejrzyj zmiany, wykonaj backup i odpowiednie pełne wdrożenie według README. Dopiero po pomyślnej weryfikacji usuń znacznik `infra-manual.pending` w katalogu stanu. Skrypt nie synchronizuje GitHub → GitLab; jeśli origin wskazuje GitLab, najpierw wykonaj istniejącą synchronizację.

Testy bez Dockera i bez dostępu do produkcji:

```bash
python3 -m unittest discover -s tests -p 'test_production_update.py'
```
