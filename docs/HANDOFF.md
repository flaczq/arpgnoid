# HANDOFF — stan pracy i przekazanie zmiany

> Ten plik jest **żywy**. Czytaj go po `AGENTS.md`, a po każdej sesji dopisz nowy wpis
> na samej górze sekcji „Dziennik”. Nie usuwaj starszych wpisów — to historia decyzji.

## Aktualny stan (skrót)

- **Etap:** grywalny prototyp 2D (Arkanoid + RPG). Sprzątanie po 3D zakończone;
  gotowy plan rozbudowy panelu ekwipunku (`docs/INVENTORY_DESIGN.md`), czeka na
  wybór zakresu przez użytkownika.
- **Ostatnia zmiana:** usunięcie martwego kodu 3D/roguelike + dokument projektowy
  panelu ekwipunku.
- **Ostatni commit:** `8ca0ed0` — `chore: remove unused 3D and legacy UI leftovers`
  (dokumentacja w osobnym commicie).
- **Stan weryfikacji:** gra uruchamia się czysto po usunięciu plików — 0 errorów,
  1 warning (`main.gd:214`, integer division).

## Otwarte zadania (priorytet malejąco)

1. **P1 — warning `main.gd:214`:** `guard.setup(1, bonus_hp / 5)` → działanie jest
   poprawne (int), ale Godot ostrzega. Zamień na jawny `int()`/`floori(...)`.
2. **P1 — faza 1 panelu ekwipunku** (`docs/INVENTORY_DESIGN.md`): `get_power()`,
   czysta agregacja + `preview_equip/unequip`, tooltip porównawczy, feedback
   zakładania, badge NOWE. To największy zysk za najmniejszy koszt.
3. **P2 — sterowanie:** dodać strzałki (←/→) i/lub mysz do paletki obok A/D
   (`paddle.gd` używa `Input.is_physical_key_pressed`, więc nie ma InputMap).
4. **P2 — oddech po stracie piłki:** zamiast natychmiastowego `reset_above_paddle`
   w `main.gd::_on_ball_fell_out` dodać krótką pauzę (np. 0.6 s) i dopiero potem
   reset + start. Uwaga na `stats.died` (game over).
5. **P2 — audio SFX:** jeden `AudioStreamPlayer` ucina efekty. Rozważyć pulę
   odtwarzaczy (np. 4–6) w `audio_manager.gd`.
6. **P3 — balans:** utrata 3 HP za wypadnięcie przy `max_hp = 10` jest surowa;
   fale 1–4 mają 12/18/18/24 wrogów. Do decyzji po playteście.
7. **P3 — testy:** dodać `res://tests/test_*.gd` i użyć `test_run` (godot-ai),
   minimum: `PlayerStats` (XP/level, bonusy zestawów), `ItemData.roll_random`.
8. **P3 — dalsze fazy designu panelu:** podgląd paletki + pipsy (faza 2),
   nagroda fali 1 z 3 (faza 3), złom/złoto (faza 4).

## Znane problemy i pułapki

- **Pauza a restart:** przy otwartym level-upie `get_tree().paused = true`, a
  `main.gd::_unhandled_input` nie dostaje wtedy inputu — R nie restartuje, dopóki
  nie wybierzesz ulepszenia. Nie „naprawiaj” tego przez zmianę process_mode całości.
- **Wrogowie to `StaticBody2D`,** a piłka to `CharacterBody2D` z `move_and_collide`.
  Nie zmieniaj wrogów na `Area2D` bez przeglądu `ball.gd::_physics_process`.
- **Boss i strażnicy:** `remaining_bricks` liczy bossa + 4 strażników; pasek bossa
  chowa się po HP bossa = 0, ale fala kończy się po zabiciu wszystkich.
- **Loot poza planszą:** `loot_drop.gd` usuwa się po `position.y > Arena.HEIGHT + 30`;
  przedmiot można przegapić — to zamierzone.
- **Zestawy:** logika bonusów jest rozproszona: `PlayerStats` (progi 2 części),
  `main.gd` (`_runic_explosion`, leczenie przy odbiciu), `ball.gd` (crit chain).
  Zmiana bonusu wymaga przejrzenia wszystkich trzech miejsc + `SET_BONUS_TEXT`.
- **Konwencja tekstów UI:** bez polskich znaków (ASCII). Nowe napisy trzymaj w tym
  stylu, inaczej font/istniejące stringi będą niespójne.
- **`Arena` i `Style` to `class_name`** (nie autoloady) — dostępne globalnie bez
  wpisów w ProjectSettings.
- **`addons/godot_ai` jest wersjonowane (339 plików)** — nie ruszaj, nie formatuj.

## Szablon wpisu (kopiuj na górę „Dziennika”)

```markdown
### RRRR-MM-DD — <krótki tytuł sesji>
- **Agent / narzędzie:** <model, harness>
- **Gałąź / commit:** <branch> @ <sha albo „brak commita”>
- **Cel sesji:**
- **Zrobione:**
  - `plik` — co i po co
- **Weryfikacja:** project_run / logi / screenshot / test ręczny — wynik
- **Decyzje i pułapki:**
- **Następne kroki:**
  1.
- **Przerwane w połowie:** <funkcja/linia albo „nie”>
```

---

## Dziennik

### 2026-12-12 — sprzątanie po 3D + design panelu ekwipunku
- **Agent / narzędzie:** DeepSeek V4.1 Flash Free (opencode) + godot-ai 4.5.3
- **Gałąź / commit:** `master` @ `8ca0ed0` (sprzątanie); ten wpis i
  `docs/INVENTORY_DESIGN.md` w commicie dokumentacyjnym.
- **Cel sesji:** usunąć martwy kod po wersji 3D i zaproponować, jak rozbudować
  ekwipunek po prawej stronie, żeby wciągał w grę.
- **Zrobione:**
  - usunięto: `scripts/brick.gd(.uid)`, `scenes/brick.tscn`,
    `scripts/inventory_ui.gd(.uid)`, `scenes/inventory_ui.tscn`,
    `scripts/map_ui.gd(.uid)`, `scenes/map_ui.tscn`, całe `assets/textures/`
    (używane wyłącznie przez `inventory_ui.tscn`),
  - `git grep` — brak referencji do usuniętych plików (zostały tylko nazwy
    zmiennych `brick` w logice gry, bez związku z plikami),
  - `docs/INVENTORY_DESIGN.md` — pełny design: tooltip porównawczy, MOC, badge
    NOWE, podgląd paletki, pipsy zestawów, nagroda fali 1 z 3, opcjonalny
    złom/złoto; kontrakty techniczne i 4 fazy wdrożenia,
  - aktualizacja `AGENTS.md` (usunięty martwy kod z mapy i długu technicznego)
    oraz tego pliku (backlog).
- **Weryfikacja:**
  - `project_run(mode="main")` → `status: live`, `recent_errors: []`.
  - `logs_read(source="game")` → tylko wpis rejestracji helpera, 0 errorów.
  - `logs_read(source="editor")` → nadal tylko 1 warning `main.gd:214`.
  - Screenshot gry: arena + panel bez zmian, wrogowie/piłka/paletka na miejscu.
  - Gra zatrzymana (`project_manage(op="stop")`), edytor `ready`.
- **Decyzje i pułapki:**
  - Tekstury i stare UI usunięte, bo były podłączone tylko do nieużywanej sceny
    `inventory_ui.tscn`; nic w `main.tscn` ich nie importowało.
  - Design panelu **nie został wdrożony** — to propozycja do akceptacji. Faza 1
    wymaga refaktoru `PlayerStats` na czystą agregację; bez tego podgląd delt
    rozjedzie się z rzeczywistością.
  - Nie zwiększać liczby kafli kosztem czytelności; tooltip ma być pływający,
    bo panel ma tylko 648 px wysokości.
- **Następne kroki:**
  1. Potwierdzić zakres fazy 1 (tooltip + MOC + feedback) i wdrożyć.
  2. Naprawić warning `main.gd:214` przy okazji fazy 1.
  3. Dopiero potem faza 2 (podgląd paletki, pipsy, drag&drop).
- **Przerwane w połowie:** nie.

### 2026-12-12 — analiza startowa projektu + protokół pracy zespołowej
- **Agent / narzędzie:** DeepSeek V4.1 Flash Free (opencode) + godot-ai 4.5.3
- **Gałąź / commit:** `b73f71f [claude free] 2D`; dodane `AGENTS.md` i
  `docs/HANDOFF.md` (niezacommitowane w chwili pisania).
- **Cel sesji:** ustalić zasady przekazywania pracy między agentami i przeanalizować
  projekt przez podłączony edytor Godot.
- **Zrobione:**
  - `AGENTS.md` — instrukcja dla agentów: mapa projektu, konwencje, DoD, protokół
	handoffu, ściąga godot-ai, znany dług techniczny.
  - `docs/HANDOFF.md` — ten plik: stan, backlog, pułapki, szablon wpisu.
  - Brak zmian w kodzie gry i scenach.
- **Weryfikacja:**
  - `session_manage(op="list")` → 1 sesja `arpgnoid@118b265ac11c8ccc`, Godot
	4.7.2, plugin 4.5.3, scena `res://scenes/main.tscn`, readiness `ready`.
  - `project_run(mode="main")` → `game_status.status = "live"`, helper live,
	`recent_errors: []`.
  - `logs_read(source="editor")` → 1 warning: `main.gd:214` integer division.
  - `logs_read(source="game")` → tylko komunikat rejestracji helpera, 0 errorów.
  - Runtime: 55 węzłów, fala 1 = 12 wrogów (2 rzędy × 6), UI = 23 elementy;
	panel `SidePanel` na x=768, szer. 384, wys. 648 — zgodny z `Arena`.
  - Screenshot gry: arena po lewej z paskami tła i czarną ramką, wrogowie
	rysowani kodem, paletka+piłka, po prawej HUD (FALA/Punkty/HP/XP), sloty
	ekwipunku z ikonami, statystyki i plecak. Layout poprawny.
  - Po ~10 s bez inputu: HP 4/10, Punkty 30, XP 75/100, 9/12 wrogów — czyli
	punktacja, XP i obrażenia działają; piłka wypada, bo paletka stoi (oczekiwane).
- **Decyzje i pułapki:**
  - Dokumentacja po polsku (język użytkownika), teksty w grze pozostają ASCII.
  - Nie usunięto martwego kodu 3D w tej sesji — wymaga zgody użytkownika; wpisane
	jako P1 w backlogu.
  - `docs/HANDOFF.md` jest jedynym źródłem prawdy o stanie; `AGENTS.md` — o zasadach.
- **Następne kroki:**
  1. Potwierdzić z użytkownikiem zakres sprzątania po 3D (P1) i wykonać osobno.
  2. Naprawić warning `main.gd:214` (P1).
  3. Wybrać jedno z P2 (sterowanie / respawn piłki / audio) i dostarczyć z testem.
- **Przerwane w połowie:** nie.
