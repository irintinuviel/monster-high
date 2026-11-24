# Monster High: Mama wie najlepiej — szkielet gry

Godot **4.5 lub nowszy** + Dialogic **2.0-alpha-20** (jest już w `addons/`, nic nie trzeba instalować).

## Pierwsze uruchomienie

1. Otwórz folder w Godocie (Import → `project.godot`) i poczekaj, aż zaimportuje grafiki.
2. Jeśli przy pierwszym imporcie pojawią się błędy Dialogic: **Project → Reload Current Project**.
3. **F5** uruchamia grę. Przykład przechodzi prolog → odkrycie ciała Lagoony → śledztwo (basen + kuchnia) → początek rozprawy z wyborem Kuli Prawdy.

## Jak układać grę

Całą kolejność scen układasz w edytorze **Dialogic** (zakładka u góry edytora, obok 2D/3D/Script). Każda oś czasu (`.dtl`) to jedna scena: dialogi, miny postaci, głosy, tła, wybory, warunki. Oś czasu przechodzi do następnej zdarzeniem **Jump**.

Gra reaguje na zdarzenie **Signal** z tekstem:

| Sygnał | Co robi |
|---|---|
| `room pool` | przejście do pokoju (dialog trwa dalej) |
| `explore pool ch1_03_narada ch1.kaluza,ch1.krata` | swobodne zwiedzanie; gdy wszystkie zmienne będą `true`, sama startuje oś `ch1_03_narada` |
| `free` | swobodne zwiedzanie bez celu |
| `title Rozdział 1\|Family First` | plansza rozdziału |
| `toast Nowa Kula Prawdy!` | krótki komunikat |
| `music res://audio/music/x.ogg` / `music stop` | muzyka |
| `menu` | powrót do menu |

**Zmienne** (Dialogic → Settings → Variables): `chN.*` to flagi rozdziału, `kule.*` to zdobyte Kule Prawdy. Ustawiasz je zdarzeniem **Set Variable** (`set {ch1.kaluza} = true`), sprawdzasz zdarzeniem **Condition** albo warunkiem przy wyborze.

**Kule Prawdy**: opis każdej to plik `game/data/kule/<id>.tres` (nazwa, opis, ikona). Gracz ma Kulę, gdy `kule.<id>` = true. Menu Kul: klawisz **E**.

**Postacie**: 18 postaci jest gotowych w `characters/` z portretami zgodnymi z listą sprite'ów (`neutral`, `scared`, `objection`…). Wystarczy podmienić pliki PNG w `art/sprites/<KOD>/` na prawdziwe, z tą samą nazwą. Nowe miny dodajesz w edytorze postaci Dialogic.

**Głosy**: zdarzenie **Voice** wstawione tuż przed linią tekstu (`[voice path="res://audio/voice/DRA/DRA_V03_scared.ogg"]`). Pliki trzymaj w `audio/voice/<KOD>/`.

## Pokoje

Pokój to scena `game/rooms/<id>.tscn`. Nowy pokój: zduplikuj `_room_template.tscn` i nazwij go identyfikatorem z mapy (np. `library.tscn`).

```
Room            (room.gd: room_id, display_name, assemble_on_enter, music, first_visit_timeline)
├─ Background   całe namalowane tło 1920×1080 (art/rooms/<id>.png)
├─ Props        Sprite2D ze skryptem prop.gd: rzeczy, które się pojawiają/znikają
└─ Hotspots     Area2D ze skryptem hotspot.gd + CollisionPolygon2D
```

- **Prop**: pole `show_if` (np. `ch1.zbrodnia`, `!ch1.sprzatniete`, `a & !b`). Gdy zmienna zmieni się w trakcie dialogu, prop wskakuje na scenę na oczach gracza.
- **Hotspot**: obrysuj obiekt na tle narzędziem polygon (zaznacz `Shape` → kliknij punkty). Pola: `label` (nazwa po najechaniu), `timeline` (oś po kliknięciu), `timeline_repeat` (przy kolejnych kliknięciach), `target_room` (jeśli to wyjście), `show_if`.
- `assemble_on_enter` = propsy pojawiają się po kolei z animacją przy wejściu.

## Mapa

`game/ui/map.tscn`: trzy piętra (Parter, Piętro 2, Katakumby) z obrazkami z `art/maps/`. Każdy pokój to niewidzialny przycisk `MapButton` z polem `room_id`; w edytorze widać żółte ramki, które można przesuwać. Pokoje bez gotowej sceny są nieaktywne. Klawisz **M**.

## Foldery

```
addons/dialogic   wtyczka
characters/       postacie Dialogic (.dch)
dialogs/          osie czasu (.dtl), po folderze na rozdział
art/sprites/      miny postaci (KOD_NR_nazwa.png)
art/rooms/        tła pokojów
art/props/        przedmioty i ciała
art/maps/         mapy pięter
audio/voice/      kwestie głosowe (KOD_Vnr_nazwa.ogg)
game/autoload/    GameState, Router, Flow
game/rooms/       pokoje + skrypty room/prop/hotspot
game/ui/          HUD, mapa, menu
game/data/kule/   Kule Prawdy
```
