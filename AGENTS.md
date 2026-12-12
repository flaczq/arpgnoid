# AGENTS.md — praca zespołowa agentów AI nad projektem

Ten plik czytaj **zawsze pierwszy**. Opisuje projekt, zasady i protokół przekazywania
pracy między agentami (zmiana → handoff).

## 1. Co to za projekt

- **Arkanoid + RPG w 2D**, Godot **4.7.2** / GDScript, renderer Forward+, na Windows D3D12.
- Rozdzielczość logiczna **1280×768** (skalowana, `stretch/aspect = keep`): arena gry
  po lewej (896 px), stały panel ekwipunku po prawej (384 px).
- Start gry: menu (`scenes/main_menu.tscn`) z opcjami (pełny ekran, głośność) i startem.
- Pętla gry: fale wrogów (co 5. fala boss) → zniszczony wróg daje punkty i XP →
  level-up z wyborem ulepszenia → po wyczyszczeniu fali **Kuźnia** (zakładanie
  ekwipunku + dodawanie/usuwanie prefiksów i sufiksów za punkty) → wypadający loot
  (4 sloty, 3 zestawy, affixy) → zakładanie przedmiotów z plecaka.
- **Cała grafika jest rysowana kodem** (`_draw`, `Style`), nie ma sprite'ów.
  Jedyne assety to dźwięki w `assets/audio`.
- Stan: grywalny prototyp 2D po konwersji z wersji 3D. Szczegóły i otwarte zadania:
  **`docs/HANDOFF.md`**. Plan rozwoju panelu ekwipunku:
  **`docs/INVENTORY_DESIGN.md`**.

## 2. Zanim zaczniesz (obowiązkowa rozgrzewka)

1. Przeczytaj `docs/HANDOFF.md` — tam jest aktualny stan, decyzje i następne kroki.
2. Sprawdź połączenie z edytorem: `session_manage(op="list")` (godot-ai).
   Aktywna sesja: `arpgnoid@118b265ac11c8ccc`, projekt
   `D:/Programming/AI/Antigravity/Godot/arpgnoid/`.
3. `git status` — jeśli są niezacommitowane zmiany, ustal, czyje są. Poprzedni agent
   mógł przerwać w połowie. **Nie nadpisuj ich bez zrozumienia.**
4. Zrób baseline przed zmianami: uruchom grę, zobacz logi i zrzut ekranu
   (`project_run` → `logs_read(source="all")` → `editor_screenshot(source="game")`
   → `project_manage(op="stop")`).

## 3. Mapa projektu

| Plik | Rola |
|---|---|
| `scenes/main_menu.tscn` | scena startowa: START, pełny ekran, głośność, wyjście |
| `scenes/main.tscn` | scena gry: `PlayerStats`, `AudioManager`, `AttackTimer`, `Camera2D`, `Bricks`, `Paddle`, `Ball`, `UI/SidePanel`, `UI/LevelUpUI`, `UI/ForgeUI` |
| `scripts/main_menu.gd` | buduje menu w kodzie (Style), zmienia scenę na `main.tscn` |
| `scripts/game_settings.gd` | autoload `GameSettings`: tryb okna/pełny ekran (F11), głośność, zapis `user://settings.cfg` |
| `scripts/main.gd` | pętla fal, spawn wrogów/bossa, loot, level-up, Kuźnia między falami, pociski wroga, toast, HUD, restart (R), ESC = menu |
| `scripts/player_stats.gd` | HP/XP/level, ekwipunek i plecak, punkty kuźni, sortowanie, sumowanie bonusów, bonusy zestawów |
| `scripts/item_data.gd` | `class_name ItemData`: sloty, rzadkości, zestawy, prefiksy/sufiksy, `roll_random()`, `get_power()` |
| `scripts/side_panel.gd` | stały panel: HUD + sloty ekwipunku + plecak (klik = zakładanie/zdejmowanie) |
| `scripts/level_up_ui.gd` | modal wyboru 1 z 3 ulepszeń; pauzuje grę (`get_tree().paused`) |
| `scripts/forge_ui.gd` | modal Kuźni po fali: ekwipunek, plecak, dodawanie/usuwanie affiksów za punkty |
| `scripts/paddle.gd` | paletka gracza (A/D), rysowanie założonego ekwipunku |
| `scripts/ball.gd` | fizyka piłki, obrażenia/kryt/rozbryzg, odbicie od paletki |
| `scripts/enemy.gd` | wróg (`StaticBody2D`), typy GOBLIN/ORC/SHAMAN/BOSS, rysowanie, `hit()` |
| `scripts/enemy_projectile.gd` | pocisk wroga (`Area2D`), trafia paletkę |
| `scripts/loot_drop.gd` | spadający przedmiot (`Area2D`), podnoszony paletką |
| `scripts/hit_particles.gd` | cząstki po zniszczeniu wroga |
| `scripts/camera_shake.gd` | trauma-based screen shake |
| `scripts/audio_manager.gd` | muzyka w pętli + SFX |
| `scripts/style.gd` | `class_name Style`: paleta, `box()`, `draw_*`, wspólny `Theme` |
| `scripts/arena.gd` | `class_name Arena`: stałe układu (WIDTH/HEIGHT/PADDLE_Y/UNIT/OUT_Y) |
| `addons/godot_ai/` | plugin MCP godot-ai — **nie modyfikować** |

Grupy węzłów: `breakables` (wrogowie do trafienia), `stage_transient`
(pociski/loot/cząstki czyszczone przy nowej fali), `paddle`.

Pozostałości po 3D/roguelike zostały usunięte (2026-12-12, commit `8ca0ed0`):
`brick.*`, `inventory_ui.*`, `map_ui.*`, `assets/textures/*`. Jeśli potrzebujesz
ekwipunku pełnoekranowego albo mapy etapów — projektuj od nowa, nie wskrzeszaj
starych plików.

## 4. Zasady kodowania

- Godot 4.7 / GDScript, typy statyczne gdzie się da (`var x: int`, `func f() -> void`).
- **Grafika UI i gry tylko kodem** — nowe kolory/boxy dodawaj do `Style`, nowe stałe
  układu do `Arena`. Nie dodawaj sprite'ów bez uzgodnienia.
- **Teksty widoczne w UI pisz bez polskich znaków** (ASCII) — taka jest konwencja
  projektu, font domyślny. Komentarze i dokumentacja po polsku.
- Nowe bonusy/typy przedmiotów: najpierw `ItemData` (dane + opis), potem
  `PlayerStats` (sumowanie), potem `main.gd`/`ball.gd` (użycie) i panel (prezentacja).
- Trzymaj się istniejących wzorców: sygnały + `bind`, grupy węzłów, odroczony
  `refresh()` w panelu, `queue_free()` zamiast natychmiastowego usuwania.
- Zmiany w scenach rób przez narzędzia godot-ai (`node_create`, `node_set_property`,
  `scene_save`), a nie ręczną edycję `.tscn`. Edytor trzyma otwartą scenę w pamięci
  i `project_run(autosave=true)` zapisuje ją z powrotem na dysk — ręczna edycja
  `.tscn` zostanie **nadpisana**. Jeśli musisz zmienić plik ręcznie, najpierw
  zamknij scenę w edytorze (`scene_manage(op="close")`).
- Nie ruszaj ustawień startowych projektu (`application/run/main_scene`, autoload
  `_mcp_game_helper`, renderer, fizyka) bez potrzeby. Wyjątek: menu startowe,
  rozdzielczość i autoload `GameSettings` są częścią uzgodnionej funkcji.
- **Minimalny diff**: nie refaktoryzuj „przy okazji”. Jedno zadanie = jedna zmiana =
  jeden commit.

## 5. Definition of Done (weryfikacja)

- [ ] `project_run(mode="main")` startuje bez `break` / błędu parsowania.
- [ ] `logs_read(source="all")` — brak nowych `error`; każde nowe `warn` wyjaśnione.
- [ ] `editor_screenshot(source="game")` — layout (arena + panel) się nie rozjechał.
- [ ] Przetestowany scenariusz, którego dotyczy zmiana (opisz w HANDOFF, co zrobiłeś).
- [ ] Gra zatrzymana: `project_manage(op="stop")`.
- [ ] `git status` czysty albo zmiany opisane; commit z krótkim opisem.

## 6. Handoff — co zostawiasz następnemu agentowi

Po **każdej** sesji dopisz wpis na górze `docs/HANDOFF.md` (szablon w tym pliku).
Wpis musi zawierać:

1. Data, model/narzędzie, gałąź i commit (albo „brak commita”).
2. **Cel sesji** i **co faktycznie zrobiono** (pliki + zmiana zachowania).
3. **Stan weryfikacji**: co uruchomiono, wynik, zrzut ekranu, znane błędy.
4. **Decyzje i pułapki**: dlaczego tak, czego nie ruszać, co odrzucono.
5. **Następne kroki** — konkretne, numerowane, z priorytetem.
6. Jeśli praca przerwana: **dokładne miejsce** (funkcja/linia), co jest w połowie,
   jak cofnąć lub dokończyć.

Nie zostawiaj gry uruchomionej ani niezapisanych zmian w edytorze, chyba że to
celowe i opisane w HANDOFF.

## 7. Ściąga godot-ai

| Cel | Wywołanie |
|---|---|
| lista sesji | `session_manage(op="list")` |
| stan edytora | `editor_state({})` |
| uruchom grę | `project_run({mode:"main"})` |
| zatrzymaj grę | `project_manage(op="stop")` |
| logi (wszystko) | `logs_read({source:"all", count:60})` |
| zrzut gry | `editor_screenshot({source:"game", max_resolution:900})` |
| drzewo w grze | `game_manage(op="get_scene_tree", params:{depth:4})` |
| UI w grze | `game_manage(op="get_ui_elements", params:{max_depth:8})` |
| GDScript w grze | `editor_manage(op="game_eval", params:{code:"..."})` |
| inspekcja API | `api_manage(op="get_class", params:{class_name:"Node2D"})` |

## 8. Znane problemy / dług techniczny

- Sterowanie tylko klawiaturą (A/D), brak myszy/padów/strzałek.
- Jeden `AudioStreamPlayer` dla SFX — dłuższe efekty przerywają krótsze.
- Piłka po wypadnięciu natychmiast wraca nad paletkę (bez krótkiej pauzy).
- Brak testów (`res://tests/` nie istnieje) — godot-ai `test_run` gotowe do użycia.
