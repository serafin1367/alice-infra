#!/usr/bin/env bash
# Pull production repositories from GitHub, rebuild and recreate only affected application services.
set -Eeuo pipefail
umask 077

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
WORKSPACE_DIR="$(cd -- "$SCRIPT_DIR/../../.." && pwd -P)"
PROJECT="${COMPOSE_PROJECT_NAME:-production}"
BRANCH="${DEPLOY_BRANCH:-main}"
STATE_DIR="$WORKSPACE_DIR/.alice-production-update/$PROJECT"
PULL_ONLY=0
export GIT_SSH_COMMAND="${GIT_SSH_COMMAND:-ssh -i $HOME/.ssh/alice-production -o IdentitiesOnly=yes -o BatchMode=yes}"
export GIT_TERMINAL_PROMPT=0
source "$SCRIPT_DIR/repository-functions.sh"

log() { printf '[%s] %s\n' "$(date '+%F %T')" "$*"; }
fail() { log "BLAD: $*" >&2; exit 1; }
compose() {
  docker compose --project-name "$PROJECT" --project-directory "$SCRIPT_DIR" \
    --env-file "$SCRIPT_DIR/.env" -f "$SCRIPT_DIR/docker-compose.yml" "$@"
}

# Explicit GitHub sources; existing origin and tracking configuration stay unchanged.
declare -A URLS=(
  [infra]="git@github.com:serafin1367/alice-infra.git"
  [alice-web]="git@github.com:serafin1367/alice-web.git"
  [microservices/llm]="git@github.com:serafin1367/alice-microservices-llm.git"
  [microservices/mail]="git@github.com:serafin1367/alice-microservices-mail.git"
  [microservices/time_coordinator]="git@github.com:serafin1367/alice-microservices-time_coordinator.git"
  [microservices/weather]="git@github.com:serafin1367/alice-microservices-weather.git"
  [microservices/work]="git@github.com:serafin1367/alice-microservices-work.git"
  [microservices/shopping]="git@github.com:serafin1367/alice-microservices-shopping.git"
  [microservices/knowledge]="git@github.com:serafin1367/alice-microservices-knowledge.git"
  [microservices/dashboard]="git@github.com:serafin1367/alice-microservice-dashboard.git"
  [microservices/health]="git@github.com:serafin1367/alice-microservices-health.git"
  [microservices/budget]="git@github.com:serafin1367/alice-microservice-budget.git"
  [microservices/smarthome]="git@github.com:serafin1367/alice-microservices-smarthome.git"
  [microservices/media]="git@github.com:serafin1367/alice-microservices-media.git"
  [microservices/news]="git@github.com:serafin1367/alice-news-service.git"
  [microservices/speech]="git@github.com:serafin1367/alice-speech-service.git"
  [microservices/diagnostics]="git@github.com:serafin1367/alice-diagnostics-service.git"
  [microservices/node-manager]="git@github.com:serafin1367/alice-microservices-node-manager.git"
  [alice-node]="git@github.com:serafin1367/alice-node.git"
  [alice-desktop]="git@github.com:serafin1367/alice-desktop.git"
  [alice-browser-extension]="git@github.com:serafin1367/alice-browser-extension.git"
  [iot-workshop]="git@github.com:serafin1367/iot-workshop.git"
  [microservices/iot-workshop]="git@github.com:serafin1367/iot-workshop.git"
  [microservices/forms-speech]="git@github.com:serafin1367/FormsSpeechMicroservice.git"
)
# Explicit allowlist: stateful infrastructure is never rebuilt or recreated here.
declare -A SERVICES=(
  [alice-web]=alice-web
  [microservices/llm]=llm-service
  [microservices/mail]=mail-service
  [microservices/time_coordinator]=time-coordinator-service
  [microservices/weather]=weather-service
  [microservices/work]=work-service
  [microservices/shopping]=shopping-service
  [microservices/knowledge]=knowledge-service
  [microservices/dashboard]=dashboard-service
  [microservices/health]=health-service
  [microservices/budget]=budget-service
  [microservices/smarthome]=smarthome-service
  [microservices/media]=media-service
  [microservices/news]=news-service
  [microservices/speech]=speech-service
  [microservices/diagnostics]=diagnostics-service
  [microservices/node-manager]=node-manager-service
)
REPOSITORIES=(infra microservices/llm microservices/mail microservices/time_coordinator
  microservices/weather microservices/work microservices/shopping microservices/knowledge
  microservices/dashboard microservices/health microservices/budget microservices/smarthome
  microservices/media microservices/news microservices/diagnostics microservices/node-manager alice-web)
declare -A SEEN=()
updated=0 unchanged=0 cloned=0 failed=0 deployed=0
infra_changed=0

mark_pending() {
  local service="$1"
  [[ -z "$service" ]] || touch -- "$STATE_DIR/$service.pending"
}

update_repo() {
  local rel="$1" dest="$WORKSPACE_DIR/$1" service="${SERVICES[$1]:-}"
  local before after remote dirty actual url
  url="${URLS[$rel]:-}"
  if [[ -z "$url" ]]; then log "Pominieto: brak jawnego mapowania GitHub dla $rel"; return 0; fi
  log "=== $rel ==="
  if [[ -L "$dest" ]]; then log "Pominieto: dowiazanie symboliczne"; return 1; fi
  if [[ ! -e "$dest/.git" ]]; then
    if [[ -z "${URLS[$rel]:-}" ]]; then
      log "Brak znanego adresu klonowania: $rel"; return 1
    fi
    # Persist deployment intent before changing the checkout.
    mark_pending "$service" || return 1
    ensure_repository "$dest" "${URLS[$rel]}" "$BRANCH" || return 1
    cloned=$((cloned+1)); return 0
  fi
  actual="$(git -C "$dest" rev-parse --show-toplevel)" || return 1
  [[ "$(cd -- "$dest" && pwd -P)" == "$(cd -- "$actual" && pwd -P)" ]] || return 1
  dirty="$(git -C "$dest" status --porcelain --untracked-files=no)" || return 1
  if [[ -n "$dirty" ]]; then log "Pominieto: lokalne zmiany sledzone przez Git"; return 1; fi
  if [[ "$(git -C "$dest" branch --show-current)" != "$BRANCH" ]]; then
    log "Pominieto: repozytorium nie jest na galezi $BRANCH"; return 1
  fi
  before="$(git -C "$dest" rev-parse HEAD)" || return 1
  git -C "$dest" fetch --no-tags "$url" "$BRANCH" || return 1
  remote="$(git -C "$dest" rev-parse FETCH_HEAD)" || return 1
  if [[ "$before" == "$remote" ]]; then
    unchanged=$((unchanged+1)); log "Bez zmian"; return 0
  fi
  if ! git -C "$dest" merge-base --is-ancestor "$before" "$remote"; then
    log "Pominieto: lokalna galaz jest rozbiezna lub wyprzedza GitHub"; return 1
  fi
  mark_pending "$service" || return 1
  if [[ "$rel" == infra ]]; then
    if ! git -C "$dest" diff --quiet "$before" "$remote" -- environments/production/docker-compose.yml environments/production/postgres/init; then
      touch -- "$STATE_DIR/infra-manual.pending" || return 1
    fi
  fi
  git -C "$dest" merge --ff-only --no-overwrite-ignore "$remote" || return 1
  after="$(git -C "$dest" rev-parse HEAD)" || return 1
  [[ "$after" == "$remote" ]] || return 1
  updated=$((updated+1))
  log "Zaktualizowano: ${before:0:12} -> ${after:0:12}"
  return 0
}

backup_speech() {
  local volume="${PROJECT}_speech_data" dir="${ALICE_SPEECH_BACKUP_DIR:-/var/backups/alice/speech}"
  local archive timestamp volumes
  volumes="$(docker volume ls --format '{{.Name}}')" || return 1
  if ! grep -Fxq "$volume" <<< "$volumes"; then
    log "Brak istniejacego woluminu Speech"; return 0
  fi
  mkdir -p -m 700 -- "$dir" || return 1
  dir="$(cd -- "$dir" && pwd -P)" || return 1
  timestamp="$(date -u '+%Y%m%dT%H%M%SZ')"
  archive="speech_data-$PROJECT-$timestamp-$$.tar.gz"
  log "Backup Speech: $dir/$archive"
  docker run --rm --network none --read-only -v "$volume:/source:ro" \
    -v "$dir:/backup" -e "BACKUP_ARCHIVE=$archive" alpine:3.21 \
    sh -ec 'tar -C /source -czf "/backup/$BACKUP_ARCHIVE" .' || return 1
  [[ -s "$dir/$archive" ]] && chmod 600 "$dir/$archive"
}

main() {
  case "${1:-}" in
    "") ;;
    --pull-only) PULL_ONLY=1 ;;
    -h|--help) echo "Uzycie: bash update-github.sh [--pull-only]"; return 0 ;;
    *) fail "Nieznany argument: $1" ;;
  esac
  (( $# <= 1 )) || fail "Za duzo argumentow"
  [[ "$PROJECT" =~ ^[a-z0-9][a-z0-9_-]*$ ]] || fail "Nieprawidlowa nazwa projektu"
  git check-ref-format --branch "$BRANCH" >/dev/null || fail "Nieprawidlowa galaz"
  for cmd in git flock; do command -v "$cmd" >/dev/null || fail "Brak $cmd"; done
  mkdir -p -m 700 -- "$STATE_DIR"
  exec 9>"$STATE_DIR/update.lock"
  flock -n 9 || fail "Inna aktualizacja jest w toku"

  # Speech remains opt-in for cloning. An existing checkout is always updated.
  local profiles="${COMPOSE_PROFILES:-}" rel dir service enabled running
  if [[ -f "$SCRIPT_DIR/.env" ]]; then
    profiles="$profiles,$(sed -n 's/^COMPOSE_PROFILES=//p' "$SCRIPT_DIR/.env" | tr -d '[:space:]\"' | tr -d "'")"
  fi
  if [[ ",$profiles," == *,speech,* || ",$profiles," == *,\*,* || -e "$WORKSPACE_DIR/microservices/speech/.git" ]]; then
    REPOSITORIES+=(microservices/speech)
  fi
  # Include other existing Alice checkouts at workspace root and microservices/
  # (e.g. desktop, Node, IoT Workshop); they have no automatic container action.
  for rel in "${REPOSITORIES[@]}"; do SEEN["$rel"]=1; done
  for dir in "$WORKSPACE_DIR"/* "$WORKSPACE_DIR"/microservices/*; do
    [[ -d "$dir" && -e "$dir/.git" && ! -L "$dir" ]] || continue
    rel="${dir#"$WORKSPACE_DIR/"}"
    [[ -z "${SEEN[$rel]:-}" ]] || continue
    SEEN["$rel"]=1; REPOSITORIES+=("$rel")
  done

  for rel in "${REPOSITORIES[@]}"; do
    if ! update_repo "$rel"; then
      failed=$((failed+1)); log "BLAD aktualizacji: $rel"
    fi
  done
  log "Git: zaktualizowane=$updated, sklonowane=$cloned, bez zmian=$unchanged, bledy=$failed"
  (( failed == 0 )) || fail "Nie wdrazam czesciowo zaktualizowanego zestawu. Ponow po usunieciu bledow."
  if [[ -f "$STATE_DIR/infra-manual.pending" ]]; then
    log "UWAGA: zmieniono Compose lub inicjalizacje baz; wymagany przeglad infrastruktury."
    log "Po recznym pelnym wdrozeniu usun znacznik $STATE_DIR/infra-manual.pending."
    (( PULL_ONLY == 1 )) || fail "Wstrzymano selektywne wdrozenie do przegladu zmian infrastruktury."
  fi
  if (( PULL_ONLY == 1 )); then log "Tylko Git; oczekujace wdrozenia pozostaja zapisane."; return 0; fi

  local -a pending=() targets=()
  # Keep web last; application backends are rolled out first.
  for rel in "${REPOSITORIES[@]}"; do
    service="${SERVICES[$rel]:-}"
    [[ -n "$service" && "$service" != alice-web && -f "$STATE_DIR/$service.pending" ]] && pending+=("$service")
  done
  [[ ! -f "$STATE_DIR/alice-web.pending" ]] || pending+=(alice-web)
  if (( ${#pending[@]} == 0 )); then log "Brak zmian wymagajacych przebudowy."; return 0; fi
  command -v docker >/dev/null || fail "Brak Docker"
  [[ -f "$SCRIPT_DIR/.env" ]] || fail "Brak produkcyjnego .env"
  docker info >/dev/null || fail "Docker niedostepny"
  compose config -q || fail "Niepoprawna konfiguracja Compose"
  enabled="$(compose config --services)" || fail "Nie mozna odczytac uslug"
  for service in "${pending[@]}"; do
    if grep -Fxq "$service" <<< "$enabled"; then targets+=("$service")
    elif [[ "$service" == speech-service ]]; then log "Speech wylaczony; zachowuje oczekujaca aktualizacje"
    else fail "Brak uslugi $service w aktualnym Compose"; fi
  done
  if (( ${#targets[@]} == 0 )); then log "Brak aktywnych uslug do aktualizacji."; return 0; fi
  running="$(compose ps --status running --services)" || fail "Nie mozna sprawdzic infrastruktury"
  for service in postgres rabbitmq; do
    grep -Fxq "$service" <<< "$running" || fail "$service nie dziala; nie uruchamiam infrastruktury automatycznie"
  done
  log "Budowanie: ${targets[*]}"
  # Build each component with its own checkout identity.
  local revision version build_time
  for service in "${targets[@]}"; do
    for rel in "${!SERVICES[@]}"; do
      [[ "${SERVICES[$rel]}" != "$service" ]] || break
    done
    [[ "${SERVICES[$rel]}" == "$service" ]] || fail "Brak repozytorium dla $service"
    dir="$WORKSPACE_DIR/$rel"
    [[ -z "$(git -C "$dir" status --porcelain --untracked-files=no)" ]] || fail "Lokalne zmiany: $rel"
    revision="$(git -C "$dir" rev-parse HEAD)" || fail "Brak SHA: $rel"
    build_time="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    version="$(git -C "$dir" describe --tags --exact-match HEAD 2>/dev/null || true)"
    if [[ -z "$version" && -f "$dir/package.json" ]]; then
      version="$(sed -nE 's/^[[:space:]]*"version"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/p' "$dir/package.json" | head -n 1)"
    fi
    if [[ -z "$version" && -f "$dir/pom.xml" ]]; then
      version="$(awk '/<parent>/{parent=1} /<\/parent>/{parent=0;next} !parent && /<version>[^<]+<\/version>/{sub(/^.*<version>/,"");sub(/<\/version>.*$/,"");print;exit}' "$dir/pom.xml")"
      [[ "$version" != *'${'* ]] || version=""
    fi
    version="${version:-unknown}"
    compose build --build-arg "ALICE_GIT_COMMIT=$revision" --build-arg "ALICE_BUILD_TIME=$build_time" --build-arg "ALICE_VERSION=$version" "$service" || fail "Budowanie nieudane: $service"
  done
  for service in "${targets[@]}"; do
    if [[ "$service" == speech-service ]]; then backup_speech || fail "Backup Speech nieudany"; fi
    log "Odtwarzanie: $service"
    compose up -d --no-deps --no-build --force-recreate --wait --wait-timeout 180 "$service" ||
      fail "Nieudane wdrozenie $service; znacznik pozostaje do ponowienia."
    rm -- "$STATE_DIR/$service.pending"
    deployed=$((deployed+1))
  done
  log "Zakonczono: odtworzone kontenery=$deployed"
  compose ps "${targets[@]}"
}

main "$@"
