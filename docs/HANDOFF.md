# HANDOFF — stan pracy i przekazanie zmiany

> Ten plik jest **żywy**. Czytaj go po `AGENTS.md`, a po każdej sesji dopisz nowy wpis
> na samej górze sekcji „Dziennik”. Nie usuwaj starszych wpisów — to historia decyzji.

## Aktualny stan (skrót)

- **Etap:** grywalny prototyp 2D (Arkanoid + RPG) z menu startowym i Kuźnią
  między falami. Sprzątanie po 3D zakończone.
- **Ostatnia zmiana:** rozdzielczość 1280×768 (arena 896 + panel 384), menu główne
  z pełnym ekranem i głośnością, Kuźnia (ekwipunek + prefiksy/sufiksy za punkty),
  system affiksów w `ItemData`, `GameSettings` (zapis ustawień).
- **Ostatni commit:** `cd20b1d` — `feat: menu, 1280x768, forge with prefix/suffix rerolling`
  (poprawka przeliczania statystyk po affiksie założonego przedmiotu + ten wpis
  są w kolejnym commicie).
- **Stan weryfikacji:** menu i gra uruchamiają się bez errorów; przetestowane:
  start z menu, level-up → Kuźnia → następna fala, zakładanie przedmiotu,
  dodawanie prefiksów/sufiksów, powrót do gry (szczegóły w dzienniku).

## Otwarte zadania (priorytet malejąco)

1. **P1 — playtest balansu Kuźni:** punkty startowe 3, +2 za falę (+5 za bossa),
   koszt affiksu 1. Sprawdzić, czy nie da się „przefarmić” affiksów zbyt tanio
   (usuwanie jest darmowe) i czy fale nie są za długie po dodaniu przerwy.
2. **P1 — faza 1 designu panelu** (`docs/INVENTORY_DESIGN.md`): tooltip
   porównawczy z deltami, feedback zakładania (dźwięk/błysk/toast), badge NOWE.
   `get_power()` już istnieje, więc został refaktor `PlayerStats._aggregate()`.
3. **P1 — pauza zamiast wyjścia:** ESC w grze natychmiast wraca do menu i traci
   run. Docelowo ESC = menu pauzy (Wznow / Ustawienia / Wyjdz do menu).
4. **P2 — sterowanie:** dodać strzałki (←/→) i/lub mysz do paletki obok A/D
   (`paddle.gd` używa `Input.is_physical_key_pressed`, więc nie ma InputMap).
5. **P2 — oddech po stracie piłki:** zamiast natychmiastowego `reset_above_paddle`
   w `main.gd::_on_ball_fell_out` dodać krótką pauzę (np. 0.6 s) i dopiero potem
   reset + start. Uwaga na `stats.died` (game over).
6. **P2 — audio SFX:** jeden `AudioStreamPlayer` ucina efekty. Rozważyć pulę
   odtwarzaczy (np. 4–6) w `audio_manager.gd`.
7. **P3 — balans:** utrata 3 HP za wypadnięcie przy `max_hp = 10` jest surowa;
   fale 1–4 mają 12/18/18/24 wrogów. Do decyzji po playteście.
8. **P3 — testy:** dodać `res://tests/test_*.gd` i użyć `test_run` (godot-ai),
   minimum: `PlayerStats` (XP/level, bonusy zestawów), `ItemData.roll_random`,
   `ItemData` affiksy (limity, usuwanie, nazwa).
9. **P3 — dalsze fazy designu panelu:** podgląd paletki + pipsy (faza 2),
   nagroda fali 1 z 3 (faza 3), złom/złoto (faza 4). Szerszy plan: `docs/PLAN.md`.

## Znane problemy i pułapki

- **Pauza a restart:** przy otwartym level-upie `get_tree().paused = true`, a
  `main.gd::_unhandled_input` nie dostaje wtedy inputu — R nie restartuje, dopóki
  nie wybierzesz ulepszenia. Nie „naprawiaj” tego przez zmianę process_mode całości.
- **Kolejka modalów:** level-up i Kuźnia nie mogą być widoczne naraz. Level-up ma
  pierwszeństwo; po jego zamknięciu `_on_upgrade_selected` woła `_try_open_forge`.
  `_sync_pause()` ustawia pauzę na `level_up_ui.visible or forge_ui.visible`.
- **Edytor nadpisuje ręcznie edytowane sceny:** `main.tscn` jest otwarta w edytorze;
  `project_run(autosave=true)` zapisał jej starą wersję i skasował ręcznie dodany
  `UI/ForgeUI` + zmianę pozycji kamery. Zmiany scen rób wyłącznie przez godot-ai
  (`node_create` → `node_set_property` → `scene_save`) albo najpierw zamknij scenę.
- **Kuźnia i plecak:** w `forge_ui.gd` kafle plecaka wiążą **referencję** do
  `ItemData`, nie indeks — po sortowaniu/equipie indeksy się zmieniają. Nie wracaj
  do `bind(i)` bez sprawdzenia wszystkich akcji.
- **Affiksy są losowe:** `add_random_affix()` może się nie udać dopiero po
  sprawdzeniu limitu; przy porażce `forge_ui._try_add_affix` zwraca punkt.
  Usuwanie jest darmowe (affiks przepada) — świadoma decyzja, do balansu.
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

### 2026-12-12 — menu, rozdzielczość 1280×768, Kuźnia z prefiksami/sufiksami
- **Agent / narzędzie:** DeepSeek V4.1 Flash Free (opencode) + godot-ai 4.5.3
- **Gałąź / commit:** `master` @ `cd20b1d`.
- **Cel sesji:** podnieść rozdzielczość, dodać okno/pełny ekran, proste menu
  startowe oraz etap ustawiania ekwipunku po fali z ulepszaniem przedmiotów
  przez prefiksy/sufiksy (wzór: Path of Exile 2).
- **Zrobione:**
  - `scripts/arena.gd` — układ 896×768 (arena) + 384 (panel), `PADDLE_Y=712`.
  - `project.godot` — viewport 1280×768, `stretch/aspect="keep"`, autoload
    `GameSettings`, scena startowa `main_menu.tscn`.
  - `scenes/main.tscn` — kamera na `(640, 384)`, nowy `UI/ForgeUI` (przez
    godot-ai: `node_create` + `node_set_property` + `scene_save`).
  - `scripts/game_settings.gd` (autoload) — pełny ekran (F11), głośność,
    zapis `user://settings.cfg`.
  - `scenes/main_menu.tscn` + `scripts/main_menu.gd` — START, pełny ekran,
    suwak głośności, wyjście; Enter startuje.
  - `scripts/item_data.gd` — przebudowa na prefiksy/sufiksy: losowe wartości,
    limity zależne od rzadkości, usuwanie, nazwa budowana z affiksów,
    `get_power()`, `get_summary()`; 8 typów affiksów (obrona, obrażenia,
    szerokość, XP, kryt, prędkość piłki, rozbryzg, leczenie).
  - `scripts/player_stats.gd` — `equip_item()` po referencji, `sort_backpack()`,
    punkty kuźni (`forge_points`, `add/spend_forge_points`), `get_total_power()`.
  - `scripts/forge_ui.gd` — Kuźnia po fali: 4 sloty, plecak, zaznaczanie
    przedmiotu, zakładanie/zdejmowanie, `+ PREFIKS`/`+ SUFIKS` za 1 punkt,
    darmowe usuwanie affiksu, sortowanie, `DALEJ` startuje następną falę;
    zmiana affiksu na **założonym** przedmiocie emituje `stats_changed`, więc
    obrażenia/kryt/szerokość są przeliczane od razu.
  - `scripts/main.gd` — punkty kuźni po fali (+2, boss +5), kolejka
    level-up → Kuźnia, wspólna pauza, ESC = menu, poprawiony warning
    `floori(bonus_hp / 5.0)`.
  - `scripts/style.gd` — kolor tekstu przycisków disabled (był nieczytelny).
  - `scripts/item_tile.gd` — ramka kafelka w kolorze rzadkości.
- **Weryfikacja:**
  - `project_run(mode="main")` → menu widoczne (screenshot), 0 errorów.
  - `project_run(mode="custom", scene="res://scenes/main.tscn")` → arena 896 +
    panel 384, HUD i fale działają, 0 errorów.
  - Ręcznie przez `game_eval`: zabicie całej fali → level-up → Kuźnia (panel
    widoczny po prawej), dodanie 3 affiksów do rzadkiego hełmu (punkty 8→5,
    MOC 2→25), założenie hełmu (slot + panel + paletka), `DALEJ` → fala 2
    z 18 wrogami, `paused=false`.
  - Pełny ekran: w oknie embedded edytora Godot odpowiada „Embedded window only
    supports Windowed mode.” — nie da się go zweryfikować wizualnie; flaga
    zapisuje się w `user://settings.cfg` i zadziała w osobnym oknie/eksporcie.
  - Znany, nienaprawiony warning: brak (poza `Standalone expression` z ewaluacji
    testowych i ostrzeżeniem o UID przy pierwszym imporcie nowego skryptu).
- **Decyzje i pułapki:**
  - Menu i Kuźnia są budowane w kodzie (Style), bez sprite'ów — zgodnie z zasadą.
  - Kuźnia zakrywa tylko arenę; panel po prawej zostaje widoczny i klikalny.
  - Usuwanie affiksu jest darmowe, dodawanie kosztuje punkt — prosta pętla
    „ryzyko vs nagroda”, do balansu po playteście.
  - `ItemData` ma teraz affiksy jako `Array[Dictionary]`; nie zmieniaj nazw pól
    (`bonus_defense` itd.), bo `PlayerStats`/paletka ich używają.
  - Ręczna edycja `main.tscn` została nadpisana przez autosave edytora — patrz
    „Znane problemy i pułapki”.
- **Następne kroki:**
  1. Playtest: długość fal, ekonomia punktów kuźni, czytelność panelu.
  2. Faza 1 designu: tooltip porównawczy + feedback zakładania + badge NOWE.
  3. Pauza na ESC (zamiast natychmiastowego wyjścia do menu).
  4. Szerszy plan rozwoju: `docs/PLAN.md`.
- **Przerwane w połowie:** nie.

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
