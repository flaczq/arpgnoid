# Plan rozwoju — co dodać, żeby gra była lepsza i bardziej grywalna

Dokument dla kolejnych agentów i właściciela projektu. Punkt wyjścia: stan po
sesji 2026-12-12 (menu 1280×768, Kuźnia z prefiksami/sufiksami, fale + loot).
Kolejność jest propozycją — każdy punkt ma priorytet, koszt i konkretne miejsce
w kodzie.

Legenda: **P1** = robić zaraz, **P2** = następny krok, **P3** = warto, **P4** =
pomysł na później. Koszt: S (do 1 h), M (2–4 h), L (dzień+).

## 1. Co już działa

- Menu startowe, pełny ekran (F11), głośność zapisywana w `user://settings.cfg`.
- Fale wrogów (co 5. boss), punkty, XP, level-up z wyborem 1 z 3 ulepszeń.
- Loot z affiksami, plecak, zakładanie/zdejmowanie, zestawy (progi 2/4).
- Kuźnia po fali: dodawanie losowych prefiksów/sufiksów za punkty, usuwanie,
  zakładanie przedmiotów, sortowanie plecaka.
- Cała grafika rysowana kodem (`Style`), dźwięki w `assets/audio`.

## 2. Największe braki grywalności

1. **Decyzja przy dropie jest słaba** — gracz nie widzi, czy nowy przedmiot jest
   lepszy; klika na ślepo. To zabija cały sens lootu.
2. **Za mało „juice”** — trafienia, zakładanie i drop nie mają wystarczającego
   feedbacku (dźwięk, błysk, wstrząs, licznik).
3. **Fale są powtarzalne** — te same układy wrogów, brak modyfikatorów i celów.
4. **Brak meta-progresji** — restart = zero, brak zachęty do kolejnych runów.
5. **Brak zapisu** — zamknięcie gry traci cały postęp.
6. **Brak emocji między falami** — Kuźnia jest dobra, ale nie ma „nagrody fali”.

## 3. Faza A — dopracowanie obecnej pętli (P1, mały koszt, duży zysk)

### A1. Tooltip porównawczy (P1, M)
`ItemTile` ma dziś tylko `tooltip_text = item.get_summary()`. Dodać własny
`ItemTooltip` (Control w `SidePanel`, `mouse_filter=IGNORE`) z sekcją delt:
`▲ +2 Obrony`, `▼ -5 XP`, `Zestaw Burza: 2/4 → 3/4`, `MOC +7`.
Wymaga `PlayerStats.preview_equip(item)` / `preview_unequip(slot)` liczonych na
kopii agregatu (bez mutacji). To fundament wszystkich przyszłych porównań.

### A2. Feedback zakładania (P1, S)
- dźwięk `equip` (nowy plik lub `pickup` z podbitym `pitch_scale`),
- błysk kafla i „pop” skali (tween po odroczonym `refresh`),
- toast `Zalozono: <nazwa> (+7 MOC)` w kolorze rzadkości.

### A3. Badge NOWE + MOC (P1, S/M)
Nowy łup dostaje pulsującą obwódkę i plakietkę `NOWE` (znika po najechaniu lub
założeniu). MOC postaci już liczy `PlayerStats.get_total_power()` — pokazać ją
w panelu i animować licznik przy zmianie.

### A4. Pauza na ESC (P1, S)
Dziś ESC natychmiast wraca do menu i traci run. Zrobić `PauseMenu` (Wznow,
Ustawienia: pełny ekran/głośność, Wyjdz do menu, Restart). `_sync_pause()` musi
uwzględniać trzy modale: level-up, Kuźnia, pauza.

### A5. Balans Kuźni (P1, S — wymaga playtestu)
- punkty startowe 3, +2/fala, +5 boss; koszt affiksu 1; usuwanie darmowe.
- Jeśli za łatwo: usuwanie kosztuje 1 punkt albo dodanie kosztuje 2.
- Limit plecaka (np. 20) + automatyczne złomowanie najsłabszego.

## 4. Faza B — głębia pętli (P2)

### B1. Nagroda fali: wybór 1 z 3 (P2, L)
Po wyczyszczeniu fali, przed Kuźnią, pokazać 3 karty (ikona, affiksy, „Runy
4/4!”, „+6 MOC”, opcjonalnie „+złoto”). Losowanie z biasem na dominujący zestaw,
minimalna rzadkość rośnie z falą, boss gwarantuje RARE+. Nowy `RewardScreen`
wg wzorca `LevelUpUI`; jedna kolejka modalna.

### B2. Pipsy zestawów + podgląd paletki (P2, M)
Zamiast tekstu „Zestaw X (n/4)” — 3 rzędy po 4 romby (zapalone = założone).
Hover pokazuje aktywny bonus. Mini-podgląd paletki z założonym ekwipunkiem
(kopiuje rysowanie z `paddle.gd`) daje efekt „ubierania postaci”.

### B3. Złom i złoto (P2, M)
PPM na przedmiocie = złom za złoto (1/3/8/20 wg rzadkości). Złoto u kupca co
5 fal: reroll karty nagrody, zakup wybranego slotu, leczenie. Domyka decyzję
„zatrzymać czy przetopić”.

### B4. Drag & drop (P3, M)
Przeciąganie plecak ↔ sloty, odrzucanie złego slotu, przekładanie między
slotami. Klik zostaje dla dostępności. Uwaga: akcje po referencji `ItemData`,
nie po indeksie.

## 5. Faza C — różnorodność contentu (P2/P3)

### C1. Modyfikatory fal (P2, M)
Co kilka fal losowy modyfikator: „Wrogowie +1 HP”, „Szybsze pociski”, „Loot +50%”,
„Brak leczenia”, „Podwójne punkty”. Wyświetlać w HUD; wpływa na decyzje gracza.
Miejsce: `main.gd::_start_wave`, nowy `WaveModifier` (dane + opis).

### C2. Więcej typów wrogów i wzorów bossów (P2/L)
- nowy typ: TANK (dużo HP, wolny), SPLITTER (dzieli się po śmierci),
  HEALER (leczy innych),
- bossy z fazami: pociski wachlarzem, przyzywanie sług, tarcza wymagająca
  trafienia w słaby punkt.
- `enemy.gd` rysuje kodem — nowe typy to głównie `_draw` + logika `hit`.

### C3. Areny / biomechanika (P3, L)
Ruchome przeszkody, strefy (lawa/spowolnienie), bramki punktowe. Rozszerzyć
`Arena` o warianty układu; nie ruszać bazowego 896×768.

### C4. Elitarni wrogowie i skrzynie (P3, M)
Losowy wróg „elite” (złota obwódka, 2× HP, gwarantowany drop), skrzynia na
planszy (3 s na rozbicie). Daje mikro-cele w trakcie fali.

## 6. Faza D — feel i audio (P2)

### D1. Pula SFX (P2, S)
Jeden `AudioStreamPlayer` ucina efekty. Pula 4–6 odtwarzaczy w
`audio_manager.gd`, losowy `pitch_scale` ±5%.

### D2. Hit-stop i iskry (P2, S/M)
Krótkie zatrzymanie (0.03–0.05 s) przy krycie/bossie, iskry przy trafieniu,
smuga za piłką przy dużej prędkości. `Engine.time_scale` tylko punktowo.

### D3. Muzyka warstwowa (P3, M)
Spokojna baza + warstwa perkusyjna przy niskim HP / bossie. Dwa
`AudioStreamPlayer` z fade.

### D4. Przejścia między falami (P3, S)
Krótki fade/„FALA N” z animacją, dźwięk startu, zatrzymanie piłki na 1 s.

## 7. Faza E — meta i zapis (P3)

### E1. Save/load runu (P3, L)
`ItemData` to `Resource`; zapis przez `ConfigFile`/JSON do `user://run.save`
(poziom, XP, HP, ekwipunek, plecak, punkty kuźni, fala, wynik). Automatyczny
zapis po Kuźni. Uwaga na referencje przy wczytywaniu.

### E2. Odblokowania i cele (P3, L)
Za osiągnięcia (np. „dojdź do fali 5 bez utraty HP”) odblokować startowe
przedmioty, nowe zestawy, trudniejszy tryb. Prosty ekran „Kolekcja”.

### E3. Tryb trudności i dziennik wyników (P4, M)
Normal/Hard/Ironman; zapis najlepszych runów (fala, punkty, MOC).

## 8. Faza F — jakość i dostępność (P2/P3)

- **Sterowanie:** strzałki i mysz do paletki (P2), potem gamepad (P3).
- **Ustawienia:** osobne suwaki muzyka/SFX, remap klawiszy (P3).
- **Testy:** `res://tests/` + `test_run` — `PlayerStats`, `ItemData` affiksy,
  progi zestawów, sortowanie (P2).
- **Zapis ustawień:** już działa; dodać „przywróć domyślne” (P3).
- **Wydajność:** plecak jako Control na przedmiot do ~50 sztuk; przy większej
  liczbie limit + auto-złom (P3).
- **Lokalizacja:** teksty UI po angielsku jako opcja? Najpierw ustalić, czy
  projekt ma zostać po polsku/ASCII (P4).

## 9. Proponowana kolejność (3 sprinty)

### Sprint 1 — „Decyzja i feedback” (największy zwrot)
1. `PlayerStats._aggregate()` + `preview_equip/unequip`.
2. Tooltip porównawczy z deltami i zmianą progu zestawu.
3. Dźwięk + błysk + toast przy zakładaniu; badge NOWE; MOC w panelu.
4. Pauza na ESC; wspólna kolejka modalów (level-up → nagroda → Kuźnia).
5. Playtest i balans punktów Kuźni.

### Sprint 2 — „Nagroda i kolekcja”
1. `RewardScreen` 1 z 3 po fali.
2. Pipsy zestawów + podgląd paletki.
3. Złom/złoto + kupiec co 5 fal.
4. Drag & drop i sortowanie w Kuźni.

### Sprint 3 — „Różnorodność i meta”
1. Modyfikatory fal + 2 nowe typy wrogów.
2. Boss z fazami.
3. Save/load runu.
4. Pula SFX, hit-stop, przejścia fal.
5. Testy automatyczne i porządki w dokumentacji.

## 10. Zasady przy dodawaniu funkcji

- Najpierw dane (`ItemData`/nowy Resource), potem agregacja (`PlayerStats`),
  potem użycie (`main.gd`/`ball.gd`), na końcu prezentacja (`SidePanel`/nowy UI).
- Każdy nowy modal: `PROCESS_MODE_ALWAYS`, jedna kolejka, jedno źródło prawdy
  dla `get_tree().paused`.
- Każda nowa mechanika musi mieć miejsce w panelu lub HUD, żeby gracz ją widział.
- Nowe teksty UI bez polskich znaków (ASCII); komentarze i dokumentacja po polsku.
- Grafika tylko kodem — nowe kolory do `Style`, stałe układu do `Arena`.
