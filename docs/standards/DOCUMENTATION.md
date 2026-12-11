# Standard dokumentacji AliceAI

> Obowiązuje od 2026-12-11. Właściciel: Alice Infra. Decyzja użytkownika: dokumentacja projektowa centralnie, szczegóły implementacji lokalnie.

## Źródła prawdy

| Zakres | Miejsce |
| --- | --- |
| Wizja, wymagania produktowe, kryteria akceptacji, decyzje (także odrzucone/wycofane), roadmapa i architektura między usługami | alice-infra/docs |
| API, schemat danych i migracje, kod, konfiguracja komponentu, jego testy, diagnostyka i changelog | repozytorium komponentu |
| Wspólne środowiska, wdrożenia, backup i standardy | alice-infra |
| Wyniki CI | alice-ci-reports; wykonanie CI wyłącznie GitLab |
| Zadania wykonawcze | GitLab Issues zgodnie z [polityką CI/CD](../CI_CD_POLICY.md) |

Jedno wymaganie — jedno źródło prawdy. Dokument lokalny odsyła do centralnego wymagania; nie utrzymuje jego kopii. Każde README komponentu zawiera na początku link do [pełnej dokumentacji AliceAI](../README.md) (w zewnętrznym repozytorium stosować bezwzględny URL https://github.com/serafin1367/alice-infra/tree/main/docs).

## Zasady aktualizacji

- Nowe lub zmienione wymaganie zapisujemy w Infra z datą, decyzją i kryteriami akceptacji. Zmiana zastępująca poprzednią zachowuje historię i wskazuje, co uchylono.
- Zmiana API, danych lub implementacji aktualizuje adekwatną dokumentację w repozytorium kodu. Zmiany przekrojowe aktualizują także dokument centralny.
- Statusy: zaproponowane, zatwierdzone, w realizacji, zaimplementowane (kod), przetestowane (dowód testu), wdrożone (dowód środowiska), odłożone, odrzucone, wycofane. Brak dowodu oznaczać jako niezweryfikowane. CI success nie oznacza gotowości produkcyjnej.
- Identyfikatory wymagań muszą mieć jednoznaczny zakres; historyczne identyfikatory Media nie są globalne.
- Nie usuwać unikatowych szczegółów przy migracji; zachować historyczne odnośniki i informacje techniczne. Stare ścieżki mogą pozostać jako przekierowania Markdown.
- Nie wersjonować sekretów. Nie uruchamiać GitHub Actions. Nie modyfikować środowisk w ramach porządkowania dokumentacji.

## Minimalny README komponentu

Nazwa i rola, link do Infra, uruchomienie i konfiguracja, zależności, odnośniki do API/modelu/testów, diagnostyka. Szczegółowe dokumenty tylko tam, gdzie uzasadnia to zakres komponentu.

## Docelowa organizacja Infra

`architecture/`, `product/`, `decisions/`, `roadmap/`, `operations/`, `standards/`, `audits/`. Migracja istniejących ścieżek stopniowa, z zachowaniem kompatybilności linków. Indeks: [docs/README.md](../README.md).
