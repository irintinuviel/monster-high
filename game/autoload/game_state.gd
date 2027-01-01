extends Node
## Stan gry.
##
## Flagi fabularne i Kule Prawdy trzymamy w zmiennych Dialogic
## (Dialogic > Settings > Variables). Dzięki temu ustawiasz je i sprawdzasz
## prosto w osiach czasu: `set {ch1.kaluza} = true`, `if {kule.ch1_sok} == true:`.
##
## Konwencja nazw:
##   chN.cos     – flagi rozdziału N (np. ch1.zbrodnia, ch1.kaluza)
##   kule.id     – zebrane Kule Prawdy (opis każdej w game/data/kule/<id>.tres)

const EVIDENCE_DIR := "res://game/data/kule/"

const STORY_LOCKS := preload("res://game/data/story_locks.gd")

## Kliknięte już hotspoty (żeby przy kolejnym kliknięciu puścić krótszy tekst).
var examined := {}
## Uczniowie, których już nie ma (sala rozpraw pokazuje za nich skulette w ramce): imię -> true.
var trial_absent := {}
## Posiadane prezenty: id -> liczba sztuk (lista prezentów w game/data/presents.gd).
var presents := {}
## Skull Coins do automatu z prezentami w sklepie (game/ui/present_machine.gd).
## Skąd się biorą: pierwsze obejrzenie rzeczy w pokoju (COINS_FIRST_LOOK) i wynik procesu
## (sygnały "trial mistake" / "trial reward"), a także sygnał "coins <ile>".
var coins := 0
## Nowo obejrzane rzeczy od ostatniej monety (0..LOOKS_PER_COIN-1).
var looks_toward_coin := 0
## Błędy na trwającym procesie (zeruje je "trial reward").
## Tryb DEMO (menu: "Demo - Free Roam"): wszystkie pokoje otwarte od razu, bez fabuły.
## Drzwi z warunkiem locked_if są wtedy zawsze otwarte. Fabuła (New Game) ma demo = false.
var demo := false
var trial_mistakes := 0
var trial_retries := 0              # ile razy po GAME OVER wybrano "try again"
var trial_hits := 0                 # ile kawałków serca stracono na tej rozprawie (każda pomyłka w każdej mini-grze)
## Części rozprawy do ekranu wyników (game/ui/trial_results.gd): [{kind, hits0, hits1, t0, t1}]
var trial_log: Array = []
## Zszyte serca Frankie na rozprawie (game/ui/trial_hearts.gd): TRIAL_HEARTS serc po 2 kawałki.
## Każdy błąd w Nonstop Debate zabiera kawałek; "trial reward" znów je napełnia.
const TRIAL_HEARTS := 5
const TRIAL_HEART_PIECES := TRIAL_HEARTS * 2
var trial_hp := TRIAL_HEART_PIECES
## Temat rozmowy na rozprawie (game/data/trial_music.gd), wraca po debatach: dawn, sun, resurrection.
var trial_mood := "dawn"
## Umiejętności na rozprawę (game/data/skills.gd): kupione i założone, id -> true.
const SKILLS := preload("res://game/data/skills.gd")
const REPORT_CARDS := preload("res://game/data/report_cards.gd")
const GIFTS := preload("res://game/data/gifts.gd")
var skills_owned := {}
var skills_set := {}
var lucky_used := false            # Lucky Bolt zadziałał już na tej rozprawie
const COINS_FIRST_LOOK := 1
const LOOKS_PER_COIN := 5          # co tyle nowo obejrzanych rzeczy jedna moneta
const TRIAL_COINS := 10            # za proces bez błędów (przed premią)
const TRIAL_MISTAKE_COST := 2      # tyle mniej za każdy błąd
const TRIAL_MIN_COINS := 2         # nawet przy wielu błędach
const TRIAL_FLAWLESS_BONUS := 5    # premia za proces bez ani jednego błędu
## Wolny czas (Free Time, game/data/gifts.gd): ile tur zostało i oś czasu po ostatniej.
var free_time_left := 0
var free_time_next := ""
## Historia dialogów do Backlogu: [[imię, tekst, nazwa postaci], ...] (najnowsze na końcu).
var backlog: Array = []
const BACKLOG_MAX := 400


func present_count(id: String) -> int:
	return int(presents.get(id, 0))


## Dodaje (albo przy ujemnej liczbie zabiera) prezent; liczba sztuk 0..99.
func add_present(id: String, amount := 1) -> void:
	presents[id] = clampi(present_count(id) + amount, 0, 99)


## Dodaje (ujemne: zabiera) monety i pokazuje komunikat.
func add_coins(n: int, why := "") -> void:
	coins = maxi(coins + n, 0)
	if n > 0:
		Hud.toast("+%d Skull Coin%s%s" % [n, "" if n == 1 else "s", ("  (%s)" % why) if why != "" else ""])


## Wołane przy oglądaniu rzeczy w pokoju: pierwszy raz = moneta. Zwraca, czy to pierwszy raz.
func first_look(key: String, has_timeline: bool) -> bool:
	var first := not examined.has(key)
	examined[key] = true
	if first and has_timeline:
		looks_toward_coin += 1
		if looks_toward_coin >= LOOKS_PER_COIN:
			looks_toward_coin = 0
			coins += COINS_FIRST_LOOK
			Hud.coin_found(COINS_FIRST_LOOK)        # moneta na środku ekranu i dźwięk
	return first


## Koniec procesu: monety za wynik (base = ile za proces bez błędów).
func trial_reward(base := TRIAL_COINS) -> void:
	var n := maxi(base - trial_mistakes * TRIAL_MISTAKE_COST, TRIAL_MIN_COINS)
	if trial_mistakes == 0:
		add_coins(n + TRIAL_FLAWLESS_BONUS, "flawless trial!")
	else:
		add_coins(n, "trial: %d mistake%s" % [trial_mistakes, "" if trial_mistakes == 1 else "s"])
	start_trial()


## Świeży początek rozprawy: pełne serca i bez błędów.
func start_trial() -> void:
	trial_mistakes = 0
	trial_hits = 0
	trial_retries = 0
	trial_log.clear()
	trial_mood = "dawn"
	lucky_used = false
	trial_hp = trial_hp_max()


func has_skill(id: String) -> bool:
	return skills_set.has(id)


func trial_hp_max() -> int:
	return TRIAL_HEART_PIECES + (2 if has_skill("extra_heart") else 0)


## Umiejętność Sew It Up: dobra odpowiedź zszywa pół serca.
func trial_mend() -> void:
	if has_skill("mend"):
		trial_hp = mini(trial_hp + 1, trial_hp_max())


## Mnożnik czasu na zegarach rozprawy.
func trial_time_scale() -> float:
	return 1.3 if has_skill("time") else 1.0


func skill_slots_used() -> int:
	var n := 0
	for id in skills_set:
		n += int(SKILLS.find(id).get("cost", 0))
	return n


## Friendship Fragments: po jednym za każdy poziom przyjaźni, minus wydane na umiejętności.
func fragments_left() -> int:
	var n := 0
	for who in GIFTS.CAST:
		var v = get_var("friendship." + who)
		n += clampi(int(v) if (v is int or v is float) else 0, 0, REPORT_CARDS.MAX_LEVEL)
	for id in skills_owned:
		n -= int(SKILLS.find(id).get("cost", 0))
	return maxi(n, 0)


func add_backlog(who: String, text: String, id := "") -> void:
	backlog.append([who, text, id])
	if backlog.size() > BACKLOG_MAX:
		backlog = backlog.slice(backlog.size() - BACKLOG_MAX)


func get_var(path: String) -> Variant:
	return Dialogic.VAR.get_variable(path, null, true)


func is_true(path: String) -> bool:
	return get_var(path) == true


## Zmienne dodane po starcie edytora: otwarty edytor Godota uruchamia grę ze starymi
## ustawieniami projektu (bez nowych zmiennych Dialogica) i wtedy "set" w dialogu nic nie robi.
## Tu brakujące dostają wartość domyślną (na starcie, przy każdym dialogu i po wczytaniu zapisu).
const EXTRA_VARS := {
	"ch1": {"d2_sniadanie": false, "zaby_zabrane": false, "ft3": false},
}


func ensure_vars() -> void:
	var store: Dictionary = Dialogic.VAR.var_storage
	for folder in EXTRA_VARS:
		if not store.has(folder) or typeof(store[folder]) != TYPE_DICTIONARY:
			store[folder] = {}
		for key in EXTRA_VARS[folder]:
			if not store[folder].has(key):
				store[folder][key] = EXTRA_VARS[folder][key]


func set_var(path: String, value: Variant) -> void:
	Dialogic.VAR.set_variable(path, value)


func all_true(paths: PackedStringArray) -> bool:
	for p in paths:
		if not is_true(p.strip_edges()):
			return false
	return true


## Warunek widoczności używany w pokojach:
##   ""                -> zawsze
##   "ch1.zbrodnia"    -> gdy zmienna = true
##   "!ch1.zbrodnia"   -> gdy zmienna != true
##   "a & !b"          -> oba warunki naraz
## Czy pokój jest teraz zamknięty przez fabułę (game/data/story_locks.gd)?
## Zwraca oś czasu do zagrania przy zamkniętych drzwiach ("door_locked", gdy reguła jej nie ma)
## albo "", gdy można wejść. W trybie demo nic nie jest zamknięte.
func room_lock(room_id: String) -> String:
	if demo or room_id == "":
		return ""
	for rule in STORY_LOCKS.HARD_LOCKS:
		if check(str(rule.get("if", ""))) and room_id in rule.get("rooms", []):
			return str(rule.get("timeline", "door_locked"))
	for rule in STORY_LOCKS.LOCKS:
		if not check(str(rule.get("if", ""))):
			continue
		var locked: bool
		if rule.has("allow"):
			locked = not (room_id in rule.allow)
		else:
			locked = room_id in rule.get("rooms", [])
		if locked:
			var tl := str(rule.get("timeline", ""))
			return tl if tl != "" else "door_locked"
		return ""
	return ""


## Komentarz przy drzwiach (game/data/story_locks.gd DOOR_NOTES): [oś czasu, etykieta] albo [].
func door_note(room_id: String) -> Array:
	if demo or room_id == "":
		return []
	for rule in STORY_LOCKS.DOOR_NOTES:
		if not check(str(rule.get("if", ""))):
			continue
		if not room_id.begins_with(str(rule.get("prefix", ""))):
			continue
		return [str(rule.get("timeline", "")), room_id]
	return []


## Czy Frankie zna już tę postać (imię zamiast "???": plansza przedstawienia albo sygnał "met").
func knows(who: String) -> bool:
	if who == "Monstromi" and is_true("ch0.zebranie") and not is_true("ch0.w_prologu"):
		return true                     # przedstawiła się w prologu (prolog_03); starsze zapisy tego nie mają
	return demo or who == "" or who == "Frankie" or examined.has("met/" + who)


## Czy postać z obsady (story_cast) ma teraz stać w pokoju: podczas sceny (ch1.scena)
## stoją tylko postacie tej sceny (wpisy z "@"), poza sceną zwykłe warunki.
## Klucz w examined: ta postać (z tym warunkiem wpisu) odeszła po rozmowie i już nie wraca
## (korytarz jej nie pokazuje, mapa nie pokazuje jej ikonki).
func walk_off_key(who: String, show_if: String) -> String:
	return "walked_off/%s/%s" % [who, show_if]


func cast_visible(show_if: String) -> bool:
	var scena := str(get_var("ch1.scena"))
	if scena != "" and scena != "<null>" and not show_if.contains("@"):
		return false
	return check(show_if)


func check(condition: String) -> bool:
	if condition.contains("|"):         # "a|b" = którykolwiek z warunków (każdy może mieć swoje &)
		for alt in condition.split("|", false):
			if check(alt):
				return true
		return false
	for part in condition.split("&", false):
		var c := part.strip_edges()
		if c.is_empty():
			continue
		var neg := c.begins_with("!")
		if neg:
			c = c.substr(1)
		var ok := is_true(c)
		if c.begins_with("@"):      # "@id" = ta część sceny, "@id*" = każda część zaczynająca się od id
			var sc := str(get_var("ch1.scena"))
			ok = sc.begins_with(c.substr(1, c.length() - 2)) if c.ends_with("*") else sc == c.substr(1)
		if neg:
			ok = not ok
		if not ok:
			return false
	return true


## Wszystkie zdefiniowane Kule Prawdy (pliki .tres w game/data/kule).
func all_evidence() -> Array[EvidenceItem]:
	var out: Array[EvidenceItem] = []
	for file in DirAccess.get_files_at(EVIDENCE_DIR):
		file = file.trim_suffix(".remap")
		if not file.ends_with(".tres"):
			continue
		var item := load(EVIDENCE_DIR + file) as EvidenceItem
		if item:
			out.append(item)
	out.sort_custom(func(a, b): return a.order < b.order)
	return out


## Kule Prawdy, które gracz już zdobył (zmienna kule.<id> = true).
func collected_evidence() -> Array[EvidenceItem]:
	var out: Array[EvidenceItem] = []
	for item in all_evidence():
		if is_true("kule." + item.id):
			out.append(item)
	return out


## Początek części rozprawy (debata, pytanie, anagram...): zamyka poprzednią i zaczyna liczyć nową.
func trial_seg_begin(kind: String) -> void:
	trial_seg_end()
	trial_log.append({"kind": kind, "hits0": trial_hits, "hits1": -1, "t0": Time.get_ticks_msec(), "t1": -1})


## Zamyka otwartą część rozprawy (jeśli jest).
func trial_seg_end() -> void:
	if not trial_log.is_empty() and int(trial_log[-1].hits1) < 0:
		trial_log[-1].hits1 = trial_hits
		trial_log[-1].t1 = Time.get_ticks_msec()


## Wynik części: 5000 punktów, mniej za każdą pomyłkę i za długie myślenie.
static func trial_seg_score(seg: Dictionary) -> int:
	var hits: int = int(seg.hits1) - int(seg.hits0)
	var secs: float = (int(seg.t1) - int(seg.t0)) / 1000.0
	return clampi(int(5000 - hits * 900 - maxf(secs - 25.0, 0.0) * 6.0), 600, 5000)


## Ocena za wynik części albo średni wynik rozprawy.
static func trial_rank(score: int) -> String:
	if score >= 4600:
		return "S"
	if score >= 3700:
		return "A"
	if score >= 2600:
		return "B"
	return "C"


## Ile monet da trial_reward (liczone przed nim, bo trial_reward zeruje rozprawę).
func trial_coins_preview(base := TRIAL_COINS) -> int:
	var n := maxi(base - trial_mistakes * TRIAL_MISTAKE_COST, TRIAL_MIN_COINS)
	return n + (TRIAL_FLAWLESS_BONUS if trial_mistakes == 0 else 0)
