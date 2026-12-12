# Design: ekwipunek i przedmioty po prawej stronie

Dokument projektowy dla kolejnych agentów. Opisuje **co** zmienić w panelu
`SidePanel`, **dlaczego** to wciąga gracza i **jak** to zaimplementować w obecnym
kodzie (Godot 4.7, GDScript, grafika rysowana kodem).

Status: propozycja. Część fundamentów jest już wdrożona: rozdzielczość
1280×768 (panel 384×768), `ItemData.get_power()`, system prefiksów/sufiksów
oraz ekran Kuźni po fali (`scripts/forge_ui.gd`). Tooltip porównawczy,
feedback zakładania, badge NOWE i pipsy zestawów pozostają do zrobienia.

## 1. Diagnoza obecnego stanu

Działa: panel zawsze widoczny, klik zakłada/zdejmuje, odroczony `refresh()`,
ikony i kolory rzadkości rysowane kodem, paletka pokazuje założony ekwipunek,
zestawy mają kolory i progi 2/4 części.

Nie wciąga, bo:

1. **Brak porównania** — tooltip pokazuje tylko statystyki przedmiotu, nie mówi,
   czy jest lepszy od założonego. Gracz nie podejmuje decyzji, tylko klika.
2. **Brak widocznego postępu** — statystyki to trzy linijki tekstu; nie ma jednej
   liczby „mocy”, nie ma pasków zestawów, nie widać, że postać rośnie.
3. **Słaby feedback** — założenie przedmiotu nie ma dźwięku, błysku ani animacji;
   nowy łup wygląda tak samo jak stary.
4. **Brak antycypacji** — loot wpada do plecaka automatycznie; nie ma momentu
   wyboru, który buduje emocje.
5. **Plecak bez hierarchii** — wszystkie kafle 62×62, liczy się tylko kolor ikony
   i mała kropka zestawu.
6. **Zestawy ukryte w tekście** — gracz nie czuje kolekcjonowania.

## 2. Filary doświadczenia

| Filar | Co daje | realizacja |
|---|---|---|
| **Decyzja** | każdy drop to wybór | tooltip z deltami, porównanie, złom |
| **Wzrost** | „number go up” | MOC, pipsy zestawów, podgląd paletki |
| **Juice** | przyjemność z kliknięcia | dźwięk, błysk slotu, animacja, badge NOWE |
| **Antycypacja** | czekanie na nagrodę | karty nagród fali, beam rzadkości |
| **Czytelność** | panel do ogarnięcia w 1 s | mniej tekstu, ikony, kolory, podgląd |

## 3. Docelowy layout panelu (384×648)

```text
┌─ PANEL 384×648 ────────────────────┐
│ FALA 3                 Punkty: 240 │  HUD
│ HP ███████░░░░  7/10   DEF 2       │
│ XP ████░░░░░░░  Poz. 4  (35/156)   │
│ ── POSTAC ──────────────────────── │
│  [HELM]   ┌──────────────┐ [WEAP]  │  podgląd paletki
│  [ARMOR]  │  mini-paletka │ [BOOT]  │  + 4 sloty
│           └──────────────┘         │
│            MOC 34   ▲ +6           │
│ ── ZESTAWY ─────────────────────── │
│ Stal   ◆◆◇◇   Burza ◆◇◇◇   Runy …  │  pipsy 2/4
│ ── STATYSTYKI ──────────────────── │
│ ⚔ 3   ✦ 15%   ↔ 120%   ● 100%      │  zwarte, kolorowane
│ ── PLECAK (7) ─────────── [SORT] ── │
│ [ ][ ][ ][ ][ ]                    │
│ [ ][ ][ ][ ][ ]                    │
│ ────────────────────────────────── │
│ LPM zaklada • PPM zlomuje • A/D    │
└────────────────────────────────────┘
```

Budżet wysokości (na podstawie obecnego drzewa UI): HUD ~92 px, postać ~172 px,
zestawy ~50 px, statystyki ~40 px, plecak ~190 px, hint ~30 px + separatory.
Jeśli zabraknie miejsca — **nie zmniejszaj kafli poniżej 56 px**; zamiast tego
skróć statystyki do dwóch linii i przenieś szczegóły do tooltipa.

## 4. Funkcje

### 4.1 Tooltip porównawczy (P0 — największy zysk)

Zastąpić domyślny `tooltip_text` własnym `ItemTooltip` (Control rysowany kodem
albo `PanelContainer` + `RichTextLabel` z BBCode).

Zawartość:

```text
Burzowy Helm                    [RZADKI]
Helm • Zestaw Burza

+2 Obrony
+10% Kryt
+8% Szerokosci paletki

Zakladasz (zamiast Stalowy Helm):
  ▲ +1 Obrony
  ▲ +10% Kryt
  ▼ -5 XP za wroga
  Zestaw Burza: 2/4 → 3/4
MOC  +7
```

Zasady:
- nazwa w kolorze rzadkości, ramka w kolorze rzadkości,
- delty liczone względem **aktualnie założonego** przedmiotu w tym slocie
  (a jeśli slot pusty — względem braku przedmiotu),
- zielone `▲`, czerwone `▼`, szare `=`, brak zmian pomijamy,
- zmiana progu zestawu (2 lub 4) zawsze pokazana, także gdy bonus **tracony**,
- pozycja: przy kaflu, dociągana do granic panelu; `mouse_filter = IGNORE`,
- opóźnienie 0,12 s, żeby nie migało przy przejeżdżaniu,
- ten sam komponent obsługuje pipsy zestawów (lista progów) i karty nagród.

### 4.2 Feedback zakładania (P0)

- dźwięk `equip` (nowy plik albo `pickup` z podbitym `pitch_scale`),
- błysk kafla (tween `modulate` na biało → normalnie, 0,15 s),
- krótki „pop” skali kafla (1,0 → 1,08 → 1,0),
- toast w arenie: `Zalozono: <nazwa> (+7 MOC)` w kolorze rzadkości,
- przy zdejmowaniu toast `Zdjeto: <nazwa>`,
- panel odświeża się odroczo (już jest), więc animację odpalaj **po** refreshu
  przez `tween_callback`/`call_deferred`, inaczej kafel zostanie zniszczony.

### 4.3 MOC i oznaczenie nowych przedmiotów (P0/P1)

- `ItemData.get_power() -> int` — jedna liczba do porównań i sortowania.
- MOC postaci = suma mocy założonych przedmiotów + wartość poziomów/ulepszeń;
  licznik animuje się przy zmianie (count-up 0,3 s).
- Nowy łup: `is_new = true` w kaflu → pulsująca obwódka + plakietka „NOWE”;
  znika po najechaniu lub założeniu. Lista nowych trzymana w `PlayerStats`
  (np. `Array[ItemData]` albo `Dictionary` po `instance_id`).
- Sortowanie plecaka: rzadkość malejąco, potem MOC malejąco, potem slot.
  Przycisk `[SORT]` w nagłówku; domyślnie sortuj przy dodaniu.

### 4.4 Podgląd paletki + pipsy zestawów (P1)

- `PaddlePreview` (Control ~120×150): rysuje mini-paletkę w stylu `Style`,
  z nałożonym ekwipunkiem dokładnie jak `paddle.gd::_draw` (buty, broń, hełm,
  zbroja w kolorach rzadkości). Hover na slocie podświetla odpowiedni element.
- Pipsy: 3 rzędy (Stal/Burza/Runy), po 4 romby; zapalone = założone części.
  Hover na rzędzie pokazuje tooltip z opisem progów (2/4) i aktywnych bonusów.
- To zamienia „tabelkę” w „postać”, którą gracz ubiera — kluczowy efekt
  przywiązania.

### 4.5 Nagroda fali — wybór 1 z 3 (P1)

Po wyczyszczeniu fali (przed `_start_wave`) pokaż 3 karty:

```text
┌ NAGRODA FALI 3 ─────────────────────────────┐
│ [karta 1]      [karta 2]      [karta 3]     │
│ ikona+ramka    ikona+ramka    ikona+ramka   │
│ nazwa          nazwa          nazwa         │
│ affixy         affixy         affixy        │
│ „Runy 4/4!”    „+6 MOC”       „NOWY SET”    │
└─────────────────────────────────────────────┘
```

- karty losowane z biasem na dominujący zestaw gracza (jak `_roll_item()`),
- minimalna rzadkość rośnie z falą (np. 1–4 NORMAL+, 5–9 MAGIC+, 10+ RARE+,
  boss: gwarantowany RARE, szansa na UNIQUE),
- jedna karta może być „+15 zlota” (jeśli wprowadzimy złom),
- wybór → przedmiot do plecaka → zamknięcie → `_start_wave`,
- modal pauzuje grę tak jak `LevelUpUI`; kolejność: najpierw level-up, potem
  nagroda (albo wspólna kolejka modalna — patrz ryzyka).

### 4.6 Złom i złoto (P2 — opcjonalne, ale domyka pętlę)

- PPM na przedmiocie = złomowanie za złoto zależne od rzadkości (1/3/8/20).
- Złoto: licznik w HUD, wydawane co 5 fal u „Kupca” (reintrodukcja pomysłu
  z usuniętego `map_ui`): reroll jednej karty nagrody, zakup przedmiotu
  wybranego slotu, leczenie.
- Daje decyzję „zatrzymać czy przetopić” — najtańszy sposób na głębię.

### 4.7 Rzadkość i „juice” łupu (P1)

- beam światła nad dropem RARE/UNIQUE + wolniejszy fall,
- inny dźwięk dla RARE/UNIQUE,
- przy podniesieniu: toast z nazwą i `+MOC`, krótki flash panelu,
- UNIQUE: delikatna pulsująca poświata ramki w plecaku.

## 5. Kontrakty techniczne

### 5.1 `ItemData`

```gdscript
func get_power() -> int          # waga bonusów, do porównań i sortowania
func get_affix_lines() -> Array[String]
func get_rarity_name() -> String
static func roll_reward(preferred_set: int, min_rarity: int, wave: int) -> ItemData
```

Wagi MOC (punkt odniesienia, można stroić):

```gdscript
defense * 3 + damage * 8 + crit * 60 + paddle_width * 25
+ ball_speed * 25 + xp * 0.4 + splash * 5 + lifesteal * 50
```

### 5.2 `PlayerStats` — czysta agregacja + podgląd

Obecnie każdy getter sumuje przedmioty osobno. Wydzielić:

```gdscript
func _aggregate(equipped_override: Dictionary = {}) -> Dictionary
# klucze: defense, damage, crit, paddle_width, ball_speed,
#         brick_xp, splash, lifesteal, sets (Dictionary set_id -> count)

func preview_equip(item: ItemData) -> Dictionary
func preview_unequip(slot: int) -> Dictionary
func get_power() -> int
```

`preview_equip` podstawia `item` w jego slot (stary przedmiot wraca do plecaka)
i zwraca agregat **bez mutacji**. Wszystkie `get_total_*` mają czytać
z `_aggregate(equipped)`, żeby podgląd i realne założenie liczyły się identycznie.
To refaktor zachowujący zachowanie — najpierw testy równoważności, potem UI.

### 5.3 `ItemTile`

```gdscript
signal hovered(item: ItemData, tile: ItemTile)
signal unhovered()
signal activated(item: ItemData)          # LPM
signal alt_activated(item: ItemData)      # PPM (zlom)
signal drop_received(item: ItemData)      # drag&drop

var is_new: bool
var highlight: bool
var slot_kind: int
```

- `_get_drag_data` zwraca `{"item": item, "source": "backpack"|"slot"}`,
- sloty akceptują tylko `item.slot == slot_kind`; plecak akceptuje wszystko
  (zdejmowanie),
- klik zostaje jako alternatywa (dostępność),
- rysowanie: ramka w kolorze rzadkości, poświata UNIQUE, badge NOWE, hover.

### 5.4 `SidePanel`

- `_tooltip: ItemTooltip` jako dziecko panelu (na wierzchu, `mouse_filter=IGNORE`),
- `_on_tile_hovered(item, tile)` → policz `stats.preview_equip/unequip` → pokaż,
- `_on_tile_unhovered` → ukryj po 0,1 s,
- `set_power(value)` + animacja licznika,
- `_build_stats_text()` skrócić; pełne wartości w tooltipach,
- sekcja zestawów → `SetPips` (nowy Control) zamiast tekstu,
- sekcja postaci → `PaddlePreview` + 4 sloty.

### 5.5 `RewardScreen` (nowy)

- wzorowany na `level_up_ui.gd`: `Control`, `PROCESS_MODE_ALWAYS`, pełna arena,
  przyciemnienie, 3 karty,
- `signal reward_chosen(item: ItemData)`; emit po kliknięciu,
- karty rysowane kodem; pokazują affixy, delty i podpowiedź zestawu,
- integracja w `main.gd`: po `remaining_bricks <= 0` zamiast od razu
  `_start_wave.call_deferred()` → `_offer_wave_reward()`, a po wyborze
  dopiero następna fala.

### 5.6 Pauza i kolejka modali

`_sync_pause()` obecnie sprawdza tylko `level_up_ui.visible`. Rozszerzyć do:

```gdscript
func _sync_pause() -> void:
    get_tree().paused = level_up_ui.visible or reward_screen.visible
```

Jeśli level-up i nagroda wypadną razem (XP z ostatniego wroga), potrzebna jest
**jedna kolejka**: najpierw level-up (już ma `_pending_level_ups`), po zamknięciu
ostatniego poziomu pokaż nagrodę. Nie otwieraj dwóch modalów naraz.

## 6. Fazy wdrożenia

### Faza 1 — fundament i tooltip (P0)

Pliki: `item_data.gd`, `player_stats.gd`, `item_tile.gd`, `side_panel.gd`,
nowy `item_tooltip.gd`.
1. `get_power()`, `get_affix_lines()` w `ItemData`.
2. `_aggregate()` + `preview_equip/unequip` + test równoważności.
3. Sygnały hover w `ItemTile`, `ItemTooltip` z deltami i zmianą zestawu.
4. Dźwięk/błysk/toast przy zakładaniu; badge NOWE; MOC w panelu.
Kryteria: hover pokazuje poprawne delty; po założeniu wartości w panelu są
identyczne jak w podglądzie; brak błędów w logach; screenshot panelu.

### Faza 2 — postać, pipsy, drag&drop (P1)

Pliki: nowy `paddle_preview.gd`, nowy `set_pips.gd`, `side_panel.gd`,
`item_tile.gd`.
1. Podgląd paletki z podświetlaniem slotu.
2. Pipsy zestawów + tooltip progów.
3. Drag&drop plecak ↔ sloty, sortowanie plecaka.
4. Animacje i dźwięki dopięte do dropu.
Kryteria: przeciągnięcie złego slotu jest odrzucane; po drag&drop panel
i paletka w grze są spójne; sortowanie nie gubi przedmiotów.

### Faza 3 — nagroda fali (P1)

Pliki: nowy `reward_screen.gd`, `main.gd`, `player_stats.gd` (jeśli złoto).
1. Trzy karty, ważenie zestawu, minimum rzadkości od fali.
2. Wspólna kolejka modalna z level-upem.
3. „+złoto” jako czwarta opcja (opcjonalnie).
Kryteria: po fali zawsze dokładnie jeden wybór; gra wznawia się poprawnie;
przedmiot trafia do plecaka i widać go w panelu.

### Faza 4 — złom i kupiec (P2, opcjonalnie)

Pliki: `player_stats.gd`, `side_panel.gd`, `main.gd`, nowy `merchant_ui.gd`.
1. Złomowanie PPM + licznik złota.
2. Kupiec co 5 fal: reroll / zakup / leczenie.
Kryteria: złoto nie może wejść na minus; brak duplikacji przedmiotów;
modal nie koliduje z nagrodą fali.

## 7. Ryzyka i decyzje

- **Wysokość panelu**: 648 px to mało. Tooltip musi być pływający, nie stały.
  Nie zmniejszać kafli poniżej 56 px — czytelność bije upakowanie.
- **Indeksy w plecaku**: obecnie `clicked.connect(...bind(i))` wiąże indeks.
  Po sortowaniu/drag&drop indeksy się zmieniają — w akcjach szukaj przedmiotu
  po referencji (`backpack.find(item)`), nie po starym `i`.
- **Odroczony refresh**: każda animacja kafla musi startować po przebudowie
  (`call_deferred`/`tween_callback`), inaczej animujesz usunięty węzeł.
- **Pauza**: dwa modale naraz = zawieszona gra. Jedna kolejka, jedno źródło
  prawdy dla `get_tree().paused`.
- **Zapis stanu**: gra nie ma save/load. Jeśli dojdzie, `ItemData` to `Resource`
  — zapisuj jawnie (dict → `ResourceSaver`), nie polegaj na referencjach.
- **Duplikaty**: dwa identyczne przedmioty to dwie różne instancje `ItemData`;
  porównuj `instance_id`, nie zawartość.
- **Wydajność**: plecak jako `Control` na przedmiot jest OK do ~50 sztuk;
  przy większej liczbie wprowadź limit + automatyczny złom.
- **Dostępność**: klik musi zostać, drag&drop tylko jako dodatek.
- **Brak sprite'ów**: wszystko rysowane kodem — nie dodawaj tekstur.

## 8. Poza zakresem

- pełnoekranowy ekwipunek (przerywa flow; panel ma być zawsze widoczny),
- poziomy przedmiotów, trwałość, crafting, gemy,
- multiplayerm, chmura, save/load (osobne zadanie),
- zmiana układu areny.

## 9. Testy

Automatyczne (przez `test_run` lub `game_eval`):
- `preview_equip(item)` przed założeniem == realne statystyki po założeniu,
- `preview_unequip(slot)` == statystyki po zdjęciu,
- progi zestawów: 0→1→2→3→4 zmieniają bonusy dokładnie w 2 i 4,
- `get_power()` rośnie dla przedmiotu z większą sumą bonusów (przykłady),
- sortowanie nie gubi i nie duplikuje elementów.

Manualne (opisz w HANDOFF):
1. zdobądź łup → hover → porównaj delty → załóż → sprawdź panel i paletkę,
2. zdejmij przez klik i przez drag&drop na plecak,
3. wyczyść falę → wybierz nagrodę → następna fala startuje,
4. level-up i nagroda w tej samej chwili → oba modale po kolei, bez zwisu,
5. screenshot panelu po każdej fazie.
