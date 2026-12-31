extends Node
## Łączy osie czasu Dialogic z resztą gry.
##
## Kolejność scen układasz w edytorze Dialogic. Gra reaguje na zdarzenie
## „Signal” z tekstowym argumentem. Dostępne polecenia:
##
##   room <id>                          przejdź do pokoju (dialog trwa dalej)
##   arrive <pokój> <następna_oś>       swobodne zwiedzanie; gdy Frankie wejdzie do <pokój>, startuje <następna_oś>
##   explore <id> <następna_oś> <a,b,c> swobodne zwiedzanie; gdy zmienne a,b,c
##                                      będą true, sama startuje następna oś
##   explore <id> <oś> <a,b> leave      jak wyżej, ale następna oś startuje dopiero przy wyjściu z pokoju (drzwi / R)
##   explore <id> <oś> - leave:<pokój>  następna oś przy wyjściu z tego pokoju (- = bez zmiennych)
##   free                               swobodne zwiedzanie bez celu
##   title <tytuł>|<podtytuł>           plansza rozdziału
##   whos_left [Imię ...]               plansza "Who's left?" - sylwetki uczniów; wymienieni odpadają
##                                      teraz (skreślenie), wcześniej zmarli są już szarzy
##   freetime [tury] [następna_oś]      plansza FREE TIME; z turami: wolny czas z uczniami w holu
##                                      (prezenty, przyjaźń - game/data/gifts.gd), po ostatniej turze
##                                      startuje następna oś, np. freetime 3 ch1_02
##   toast <tekst>                      krótki komunikat na ekranie
##   present <id> [ile]                 daje prezent (lista: game/data/presents.gd) i pokazuje komunikat
##   coins <ile>                        daje Skull Coins do automatu z prezentami w sklepie (ujemne zabiera)
##   debate <id>                        Nonstop Debate (game/data/debates.gd); dialog czeka na właściwy strzał
##   trial shot <rodzaj>                 ujęcie następnej kwestii: pull push rush slide rise side (trial_hall.gd)
##   trial_prep                         ekran przed rozprawą (game/ui/trial_prep.gd); daj go przed "room trial_hall"
##   trial_session                      sama plansza CLASS TRIAL IN SESSION (trial_prep pokazuje ją na końcu)
##   trial insight [Imię]               ważne odkrycie: przejście na Frankie przed jej kwestią (trial_hall.gd)
##   trial wide [Imię]                  cała sala wyłania się z rozmycia, potem cięcie na osobę (trial_hall.gd)
##   question <id>                      pytanie na rozprawie, odpowiedzi na czas, wybór dowodu, miejsca na obrazku albo anagram (game/data/questions.gd); dialog czeka
##   closing <id>                       Closing Argument: komiks ze zbrodnią do ułożenia, potem odtworzenie z narracją (game/data/closing.gd); dialog czeka
##   fight <id>                         walka z ujawnionym culpritem w rytm muzyki (game/data/fights.gd); dialog czeka
##   where <id>                         WHO STOOD WHERE?: łamigłówka z planem miejsca (game/data/whereabouts.gd); dialog czeka
##   vote <id>                          VOTING TIME: głosowanie na sprawcę, wyniki i koło VERDICT (game/data/votes.gd); dialog czeka
##   results <nr>                       koniec rozprawy: wyniki każdej części, Report Card z oceną i monety (game/ui/trial_results.gd); dialog czeka
##   trial mistake                      błąd na procesie (zła odpowiedź) - mniej monet na koniec
##   trial reward [ile]                 koniec procesu: monety za wynik (domyślnie 10, -2 za błąd, +5 bez błędów)
##   music <ścieżka.ogg> / music stop [sek.]   muzyka w tle (stop 3 = wycisza przez 3 s);  music area   wraca muzyka zwiedzania (area_music)
##   room <id> <ścieżka muzyki>         przejście do pokoju z inną muzyką niż jego własna (jednorazowo)
##   hud off / hud on                   schowaj / pokaż ramkę: pasek z głośnikiem, rozdział i pora dnia
##   menu                               powrót do menu głównego
##   intro <Postać>                     plansza przedstawienia postaci (np. intro Clawdeen); od niej imię
##                                      postaci zamiast "???" (okienko, celownik, karty uczniów)
##   met <Postać>                       to samo bez planszy (np. met Monstromi)
##   offscreen <Postać> / offscreen off  kwestie tej postaci bez portretu (głos z głośników)
##   area_music <ścieżka> / area_music off   muzyka na całe zwiedzanie: pokoje nie zmieniają jej na swoją
##   cutscene <nazwa> / cutscene end    animowana scena (game/ui/cutscene.gd), zostaje pod dialogiem do "end"
##   sfx <slot>                         efekt dźwiękowy (sloty ustawiasz w przeglądarce: F9)
##   shake [siła] [czas]                wstrząs ekranu (np. shake 1.5 0.6), gra slot screen_shake
##   flash [kolor] [czas]               błysk ekranu (np. flash white 0.5 / flash #ff8a20 0.3)
##
## Te same polecenia działają W ŚRODKU TEKSTU, w chwili gdy tekst dojdzie do tego miejsca:
##   Frankie: No way...[signal=sfx dlg_shock] [signal=shake] It can't be!
## Żółte słowo z dźwiękiem:  [signal=sfx dlg_word][color=#ffd23f]pink thread[/color]
##
## SKRÓTY W TEKŚCIE KWESTII (działają też w edytorze Dialogic):
##   **słowo**        żółte słowo + dźwięk dlg_word
##   {shock} {surprise} {realize} {question} {angry} {nervous} {sad} {dread} {laugh} {impact} {jump}
##                    dźwięk dialogowy (slot dlg_*) dokładnie w tym miejscu tekstu
##   {shake} {shake 1.5}   wstrząs ekranu      {flash} {flash #ff8a20}  błysk
##   {p} {p 1.5}      pauza
##
## INSCENIZACJA (automatyczna, jak w Danganronpie):
##   - na ekranie jest zawsze jedna postać, na środku - ta, która mówi;
##     wystarczy kwestia "Clawdeen (angry): ..." i gra sama ją pokaże, a poprzednią schowa,
##   - Frankie nie pojawia się sama przy swoich kwestiach; jej myśli to zwykła narracja.
##     Jeśli ma być widoczna (np. gdy się przedstawia), dodaj kartę Join Frankie.
##   trial <polecenie>                  sala rozpraw: overview / focus <Postać> / pose <Postać> <mina> /
##                                      dead <Postać> / alive <Postać> / shake (game/rooms/trial_hall.gd)
##
## Przykład w osi czasu:  [signal arg="explore pool ch1_03 ch1.kaluza"]

enum Mode { MENU, DIALOG, FREE }
var _hanging := false      # trwa wspólny czas z uczniem (hang_out)

const GIFTS := preload("res://game/data/gifts.gd")
const REPORT_CARDS := preload("res://game/data/report_cards.gd")
const PRESENTS := preload("res://game/data/presents.gd")
const START_TIMELINE := "prolog_01"
## Demo: pokój startowy i zmienne ustawione od razu (np. otwarte ukryte przejścia).
const DEMO_START_ROOM := "entrance"
const DEMO_VARS := ["ch0.ogloszenie", "attic.secret_door"]

var mode := Mode.MENU
var explore_next := ""
var explore_vars := PackedStringArray()
var explore_leave := false     # następna scena dopiero przy wyjściu z pokoju (drzwi / R)
var explore_leave_room := ""   # ...i tylko z tego pokoju ("" = z dowolnego)
var _ft_banner_pending := false   # FREE TIME: plansza dopiero po zamknięciu okienka dialogu
var arrive_room := ""             # arrive: pokój, którego wejście uruchamia arrive_next
var arrive_next := ""
## Chwila wejścia w swobodne zwiedzanie: kliknięcie, które zamknęło dialog,
## nie może od razu kliknąć postaci lub hotspotu pod kursorem.
var _free_since_ms := 0


func _ready() -> void:
	# Odśwież spis osi czasu i postaci, żeby nowe pliki działały od razu,
	# także gdy edytor jeszcze nie zdążył ich zarejestrować.
	DialogicResourceUtil.update_directory("dtl")
	DialogicResourceUtil.update_directory("dch")
	Dialogic.signal_event.connect(_on_signal)
	Dialogic.text_signal.connect(_on_signal)     # [signal=...] w środku tekstu
	# postacie do stania w pokojach liczą się w tle od startu gry (menu, prolog), żeby pierwsze
	# wejście do pokoju pełnego ludzi nie stało sekundę na czarnym ekranie
	_prewarm_cast.call_deferred()
	GameState.ensure_vars.call_deferred()
	Dialogic.timeline_started.connect(_on_timeline_started)
	Dialogic.Portraits.character_joined.connect(_on_character_joined)
	Dialogic.timeline_ended.connect(_on_timeline_ended)
	Dialogic.Text.about_to_show_text.connect(_on_text)
	Dialogic.Text.speaker_updated.connect(_on_speaker)
	Dialogic.event_handled.connect(_on_event_handled)
	Router.room_changed.connect(_on_room_arrived)
	# dźwięk przeklikiwania dialogu (slot dlg_advance; pusty slot = cisza) - tylko gdy klik
	# naprawdę przechodzi do następnej kwestii: nie przy pomijaniu pisania, czekaniu ani wyborach
	Dialogic.Inputs.dialogic_action.connect(func():
		if Dialogic.current_timeline and not Dialogic.paused \
				and Dialogic.current_state == DialogicGameHandler.States.IDLE \
				and Dialogic.Inputs.manual_advance.is_enabled():
			Sfx.play("dlg_advance"))
	# głosy zawsze na szynie Voice (suwak "Voices"), także gdy karta Voice ma domyślne Master
	Dialogic.Voice.voiceline_started.connect(func(_i): Dialogic.Voice.set_bus("Voice"))
	# skróty {shock}, **słowo** itd. - przed zmiennymi Dialogic (kolejność 30)
	Dialogic.Text.text_modifiers.append({"method": modifier_shortcuts,
		"type": 0, "order": 20})        # 0 = TEXT_ONLY
	Dialogic.Text.parse_stack.clear()


func new_game() -> void:
	_reset_game()
	GameState.demo = false
	play(START_TIMELINE)


## DEMO: swobodne zwiedzanie całej szkoły od razu, bez prologu i bez blokad fabularnych.
func new_demo() -> void:
	_reset_game()
	GameState.demo = true
	for v in DEMO_VARS:
		GameState.set_var(v, true)
	GameState.coins = 30
	await Router.go_to(DEMO_START_ROOM)
	enter_free()
	Hud.toast("Demo mode: every room is open")


## Wspólny reset przed nową grą i demem.
func _reset_game() -> void:
	Dialogic.VAR.reset()
	Hud.refresh_chapter_badge()
	_offscreen = ""
	Router.area_music = null
	GameState.examined.clear()
	GameState.trial_absent.clear()
	GameState.presents.clear()
	GameState.coins = 0
	GameState.looks_toward_coin = 0
	GameState.skills_owned.clear()
	GameState.skills_set.clear()
	GameState.start_trial()
	GameState.free_time_left = 0
	GameState.free_time_next = ""
	GameState.backlog.clear()
	explore_next = ""
	explore_vars = PackedStringArray()
	explore_leave = false
	explore_leave_room = ""
	arrive_room = ""
	arrive_next = ""


## Uruchom oś czasu po nazwie (np. "ch1_01") albo po ścieżce res://.
func play(timeline: String, label := "") -> void:
	Dialogic.start(timeline, label)


func can_interact() -> bool:
	return (mode == Mode.FREE and not Hud.overlay_open()
			and Time.get_ticks_msec() - _free_since_ms > 250)


## Wznawia oś czasu od sygnału trial_prep (gra zapisana na ekranie przed rozprawą).
func resume_trial_prep(path: String) -> bool:
	var tl: DialogicTimeline = load(path) if ResourceLoader.exists(path) else null
	if tl == null:
		return false
	tl.process()
	for i in tl.events.size():
		if tl.events[i] is DialogicSignalEvent and str(tl.events[i].argument) == "trial_prep":
			Dialogic.paused = false
			Dialogic.start(path, i)
			return true
	return false


## Przejście w swobodne zwiedzanie (np. po wczytaniu gry).
func enter_free() -> void:
	mode = Mode.FREE
	_free_since_ms = Time.get_ticks_msec()
	Hud.set_frame_visible(true)
	Hud.set_free_roam(true)


func _on_text(info: Dictionary) -> void:
	var ch = info.get("character")
	var who := ""
	var id := ""
	if ch:
		id = String(ch.resource_path).get_file().get_basename()
		who = ch.display_name if ch.display_name != "" else id
		if not GameState.knows(id):
			who = "???"                     # przed przedstawieniem także w historii rozmów
	GameState.add_backlog(who, String(info.get("text", "")), id)


# ---------- "???" zamiast imienia, dopóki Frankie nie pozna postaci ----------

## Dialogic ustawia imię nad okienkiem zaraz po tym sygnale - podmiana w następnej klatce.
func _on_speaker(ch) -> void:
	_mask_name.call_deferred(ch)


func _mask_name(ch) -> void:
	if ch == null:
		return
	var id := String(ch.resource_path).get_file().get_basename()
	if GameState.knows(id):
		return
	for label in get_tree().get_nodes_in_group("dialogic_name_label"):
		label.text = "???"


## Frankie poznała postać: pełne imię po najechaniu, w okienku dialogu i na kartach uczniów.
func meet(id: String) -> void:
	if id == "":
		return
	GameState.examined["met/" + id] = true
	var ch = load("res://characters/%s.dch" % id) if ResourceLoader.exists("res://characters/%s.dch" % id) else null
	if ch == null:
		return
	for label in get_tree().get_nodes_in_group("dialogic_name_label"):
		if label.text == "???" and Dialogic.Text.speaker_identifier == ch.get_identifier():
			label.text = Dialogic.Text.get_character_name_parsed(ch)


func _process(_delta: float) -> void:
	if _cast_script:
		_cast_script.pump()


var _cast_script: Script = null


func _prewarm_cast() -> void:
	var sc = load("res://game/data/story_cast.gd")
	_cast_script = sc
	var pairs: Array = sc.all_cast_pairs()
	# do kolejki: _process -> pump() buduje po jednej minie na klatkę, bez zacinania gry i muzyki
	sc.prewarm(pairs, false)


## Pokój, w którym czeka obowiązkowa scena (start po wejściu albo po kliknięciu kogokolwiek):
## szybka podróż na mapie tam nie prowadzi, trzeba dojść samemu. "" = żaden.
func story_scene_room() -> String:
	if arrive_room != "":
		return arrive_room
	if GameState.is_true("ch1.d2_sniadanie"):
		return "creepateria"
	return ""


func _on_timeline_started() -> void:
	GameState.ensure_vars()
	mode = Mode.DIALOG
	Hud.set_frame_visible(true)
	Hud.set_free_roam(false)


func _on_timeline_ended() -> void:
	# koniec sceny: postacie wracają na swoje zwykłe miejsca
	if str(GameState.get_var("ch1.scena")) not in ["", "<null>"]:
		GameState.set_var("ch1.scena", "")
	if mode == Mode.MENU:
		return
	mode = Mode.FREE
	_free_since_ms = Time.get_ticks_msec()
	Hud.set_free_roam(true)
	if _ft_banner_pending:
		_ft_banner_pending = false
		_free_time_banner_later.call_deferred()
	_rule_music_later.call_deferred()
	if explore_next != "" and not explore_leave and GameState.all_true(explore_vars):
		var next := explore_next
		explore_next = ""
		play.call_deferred(next)


## "explore ... leave": gdy warunki spełnione, wyjście z pokoju (drzwi, R) zaczyna następną
## scenę zamiast przejścia. Gracz może do tego czasu spokojnie zbadać pokój.
func leave_handover() -> bool:
	if explore_next == "" or not explore_leave or mode != Mode.FREE:
		return false
	if explore_leave_room != "" and Router.current_room_id != explore_leave_room:
		return false
	if not GameState.all_true(explore_vars):
		return false
	var next := explore_next
	explore_next = ""
	explore_leave = false
	explore_leave_room = ""
	play.call_deferred(next)
	return true


## FREE TIME: plansza po tym, jak okienko dialogu zdąży zniknąć.
func _free_time_banner_later() -> void:
	await get_tree().create_timer(0.5).timeout
	if Dialogic.current_timeline == null:
		Hud.free_time_banner()


## arrive: wejście do wskazanego pokoju uruchamia następną scenę (gdy nic innego nie trwa).
func _on_room_arrived(room_id: String) -> void:
	if arrive_room == "" or room_id != arrive_room:
		return
	var next := arrive_next
	arrive_room = ""
	arrive_next = ""
	await get_tree().create_timer(0.4).timeout
	while Dialogic.current_timeline != null:
		await get_tree().create_timer(0.2).timeout
	play(next)


func _on_signal(arg: Variant) -> void:
	if typeof(arg) != TYPE_STRING:
		return
	var text := (arg as String).strip_edges()
	var parts := text.split(" ", false)
	if parts.is_empty():
		return
	var rest := text.substr(parts[0].length()).strip_edges()
	match parts[0]:
		"room":
			if parts.size() > 2 and parts[1] != Router.current_room_id:
				Router.next_music = load(parts[2])
			else:
				Router.keep_music = true    # przejście w trakcie dialogu: muzyka (albo cisza) z dialogu gra dalej
			_go_room(parts[1])
		"hud":
			if rest == "off":
				Hud.set_frame_visible(false)
			else:
				Hud.fade_frame_in()
		"explore":
			explore_next = parts[2] if parts.size() > 2 else ""
			explore_vars = PackedStringArray()
			if parts.size() > 3 and parts[3] != "-":
				explore_vars = parts[3].split(",", false)
			var lv := str(parts[4]) if parts.size() > 4 else ""
			explore_leave = lv == "leave" or lv.begins_with("leave:")
			explore_leave_room = lv.substr(6) if lv.begins_with("leave:") else ""
			_go_room(parts[1])
		"arrive":
			if parts.size() > 2:
				arrive_room = parts[1]
				arrive_next = parts[2]
		"free":
			explore_next = ""
		"debate":
			if parts.size() > 1:
				GameState.trial_seg_begin("debate")
				Hud.nonstop_debate(parts[1])
		"question":
			if parts.size() > 1:
				GameState.trial_seg_begin(_question_kind(parts[1]))
				Hud.trial_question(parts[1])
		"where":
			if parts.size() > 1:
				GameState.trial_seg_begin("where")
				Hud.whereabouts(parts[1])
		"fight":
			if parts.size() > 1:
				GameState.trial_seg_begin("fight")
				Hud.trial_fight(parts[1])
		"closing":
			if parts.size() > 1:
				GameState.trial_seg_begin("closing")
				Hud.closing_argument(parts[1])
		"vote":
			if parts.size() > 1:
				GameState.trial_seg_begin("vote")
				Hud.vote(parts[1])
		"results":
			GameState.trial_seg_end()
			Hud.trial_results(int(parts[1]) if parts.size() > 1 and parts[1].is_valid_int() else 1)
		"trial_prep":
			Hud.trial_prep()
		"trial_session":
			Hud.trial_session()
		"whos_left":
			# plansza "Who's left?": wymienieni teraz odpadają (i trafiają do zmarłych na rozprawie)
			Hud.whos_left(Array(parts.slice(1)))
		"freetime":
			if parts.size() > 1 and parts[1].is_valid_int():
				GameState.free_time_left = int(parts[1])
				GameState.free_time_next = parts[2] if parts.size() > 2 else ""
			if Dialogic.current_timeline != null:
				_ft_banner_pending = true        # pokaże się po końcu dialogu (_on_timeline_ended)
			else:
				Hud.free_time_banner()
		"investigation":
			Hud.investigation_banner()
		"clock":
			# prawdziwa godzina z komputera gracza (zegar na filmie w ch1_movie)
			var tm := Time.get_time_dict_from_system()
			GameState.set_var("ch1.film_clock", "%d:%02d" % [tm.hour, tm.minute])
		"title":
			var t := rest.split("|")
			Hud.chapter_card(t[0], t[1] if t.size() > 1 else "")
		"toast":
			Hud.toast(rest)
		"rules":
			# zasady z iCoffina przewijają się po kolei na pełnym ekranie (start rozdziału 1)
			Hud.show_rules()
		"time":
			# pora dnia w rogu HUD:  time day | time evening | time night
			Hud.set_time(rest.strip_edges())
		"life":
			# plansza DAILY LIFE / DEADLY LIFE:  life daily  albo  life deadly
			# z tytułem rozdziału (wtedy bez osobnej planszy "Chapter"):  life daily|Chapter 1|Tytuł
			var lp := rest.split("|")
			if lp.size() > 1:
				Hud.set_chapter_title(lp[1].strip_edges(), lp[2].strip_edges() if lp.size() > 2 else "")
			Hud.life_banner(lp[0].strip_edges())
		"chapter_end":
			# plansza END rozdziału i od razu "Who's left?":  chapter_end Lagoona Draculaura
			Hud.chapter_end(Array(rest.split(" ", false)))
		"item":
			# okienko z przedmiotem: id Kuli Prawdy, ścieżka obrazka albo "off"
			if rest == "off" or rest == "":
				Hud.hide_item()
			else:
				Hud.show_item(_item_texture(rest))
		"file":
			# Monstromi File o ofierze:  file <numer> <Imię>  albo  file off
			if rest == "situation":
				if is_instance_valid(_file_node):
					_file_node.show_situation()
			elif rest == "off":
				if is_instance_valid(_file_node):
					var f := _file_node
					_file_node = null
					f.close()
			elif parts.size() > 2:
				_open_file(int(parts[1]), parts[2], parts[3] if parts.size() > 3 else "")
		"bullet":
			# zdobycie Kuli Prawdy: ustawia kule.<id> i odpala animację
			if parts.size() > 1:
				var ev := _evidence(parts[1])
				Dialogic.VAR.set_variable("kule." + parts[1], true)
				Hud.obtain_bullet(ev.image if ev else null, ev.title if ev else parts[1])
		"coins":
			GameState.add_coins(int(parts[1]) if parts.size() > 1 else 1)
		"present":
			_give_present(parts[1] if parts.size() > 1 else "", int(parts[2]) if parts.size() > 2 else 1)
		"music":
			if rest == "area":                  # wraca muzyka zwiedzania (area_music)
				var back: AudioStream = Router.area_music
				var room := get_tree().current_scene
				if back == null and room and room.get("music") is AudioStream:
					back = room.get("music")       # bez muzyki zwiedzania: wraca muzyka pokoju
				if back:
					Hud.play_music(back, 1.2)
			elif rest.begins_with("stop"):     # music stop [sekundy wyciszania]
				Hud.play_music(null, float(rest.substr(4).strip_edges()) if rest.length() > 4 else 0.0)
			else:
				Hud.play_music(load(rest))
		"area_music":
			# muzyka zamiast własnej muzyki pokoi, dopóki nie "area_music off" (np. zwiedzanie w prologu)
			Router.area_music = null if rest in ["", "off"] else load(rest)
			if Router.area_music:
				Hud.play_music(Router.area_music)
		"met":
			meet(rest)
		"npc_exit":                     # postać stojąca w pokoju odskakuje i znika (np. Monstromi)
			var sc := get_tree().current_scene
			if sc and sc.has_method("npc_exit"):
				sc.npc_exit(rest)
		"npc_walk_off":                 # postać w pokoju odwraca się i odchodzi (jak na korytarzu)
			var sc2 := get_tree().current_scene
			if sc2 and sc2.has_method("npc_walk_off"):
				sc2.npc_walk_off(rest)
		"offscreen":
			_offscreen = "" if rest in ["", "off"] else rest
		"sfx":
			if parts.size() > 1:
				Sfx.play(parts[1])
		"shake":
			Hud.screen_shake(float(parts[1]) if parts.size() > 1 else 1.0,
				float(parts[2]) if parts.size() > 2 else 0.45)
		"flash":
			var col := Color.WHITE
			if parts.size() > 1:
				col = Color.from_string(parts[1], Color.WHITE)
			Hud.screen_flash(col, float(parts[2]) if parts.size() > 2 else 0.5)
		"intro":
			_show_intro(parts[1] if parts.size() > 1 else "")
		"cutscene":
			if parts.size() > 2 and parts[1] == "pose":
				if is_instance_valid(_cutscene_node):
					_cutscene_node.call("set_pose", parts[2])
			elif parts.size() > 2 and parts[1] == "banner":
				if is_instance_valid(_cutscene_node):
					Dialogic.paused = true
					await _cutscene_node.call("show_banner", parts[2])
					Dialogic.paused = false
			else:
				_cutscene(parts[1] if parts.size() > 1 else "end")
		"trial":
			if parts.size() > 1 and parts[1] == "mistake":
				GameState.trial_mistakes += 1
				return
			if parts.size() > 1 and parts[1] == "reward":
				GameState.trial_reward(int(parts[2]) if parts.size() > 2 else GameState.TRIAL_COINS)
				return
			if parts.size() > 2 and parts[1] in ["dead", "alive"]:
				if parts[1] == "dead":
					GameState.trial_absent[parts[2]] = true
				else:
					GameState.trial_absent.erase(parts[2])
			var scene := get_tree().current_scene
			if scene and scene.has_method("trial_command"):
				scene.call("trial_command", parts.slice(1))
		"prologue_end":
			# wersja dla graczy z samym prologiem (eksport z cechą "prologue"):
			# po planszy "Prologue End" od razu powrót do menu
			if OS.has_feature("prologue"):
				Dialogic.paused = true
				_prologue_end()
		"menu":
			mode = Mode.MENU
			Dialogic.end_timeline()
			Router.go_to_menu()
		_:
			push_warning("Flow: unknown signal command: " + text)


## Czy strzał w tę postać ma otworzyć wspólny czas zamiast zwykłej rozmowy.
func is_hangout_target(who: String) -> bool:
	return GameState.free_time_left > 0 and who in GIFTS.CAST


## Wolny czas z uczniem: pytanie, prezent, reakcja, wspólny czas, przyjaźń.
func hang_out(who: String) -> void:
	if _hanging:
		return
	_hanging = true
	await _hang_out(who)
	_hanging = false


## Pytanie przy drzwiach ucznia w czasie wolnym: "Should I spend time with ...?" (true = Yes).
func ask_knock(who: String) -> bool:
	GameState.set_var("ft.answer", "")
	await _play_and_wait("res://dialogs/system/knock_door.dtl", who)
	return GameState.get_var("ft.answer") == "yes"


## Po zapukaniu: pytanie już padło, uczeń wita się w drzwiach (etykieta "door") i od razu spędzamy czas.
func knock_hang_out(who: String) -> void:
	if _hanging:
		return
	_hanging = true
	await _hang_out(who, true)
	_hanging = false


func _hang_out(who: String, knocked := false) -> void:
	var t := GIFTS.timeline(who)
	if knocked:
		if GIFTS.has_label(who, "door"):
			await _play_and_wait(t, "door")
	else:
		# 1. dwie kwestie o niedawnych wydarzeniach i pytanie Yes / No (-> ft.answer);
		#    po Yes uczeń mówi jeszcze jedno zdanie
		GameState.set_var("ft.answer", "")
		await _play_and_wait(t, "greet")
		if GameState.get_var("ft.answer") != "yes":
			return
	# 2. czarne tło: co robimy razem, "we grew a little closer", powrót do sceny
	await _play_and_wait(t, "together")
	# 3. prezent; okay i lepiej = długa rozmowa i fragment przyjaźni
	var level := _friendship(who)
	var give := false
	if _owns_any_present():
		GameState.set_var("ft.answer", "")
		await _play_and_wait(t, "gift_ask")
		give = GameState.get_var("ft.answer") == "yes"
	if give:
		var present: String = await Hud.pick_present(who)
		if present != Hud.PICK_CANCEL and present != "":
			GameState.add_present(present, -1)
			var p := PRESENTS.find(present)
			GameState.set_var("ft.present", p[1] if not p.is_empty() else present)
			var r := GIFTS.rating(who, present)
			await _play_and_wait(t, r)
			if GIFTS.opens_hangout(r):
				var label := "talk%d" % (level + 1)
				if not GIFTS.has_label(who, label):
					label = "talk"
				await _play_and_wait(t, label)
				if level < REPORT_CARDS.MAX_LEVEL:
					GameState.set_var("friendship." + who, level + 1)
					await Hud.friendship_fragment(who, level, level + 1)
	await _after_free_time(who)


func _friendship(who: String) -> int:
	var v = GameState.get_var("friendship." + who)
	return clampi(int(v) if (v is int or v is float) else 0, 0, REPORT_CARDS.MAX_LEVEL)


## Po scenie: jeśli żadna nowa oś nie wystartowała, wraca muzyka wg pory dnia / czasu wolnego.
func _rule_music_later() -> void:
	await get_tree().process_frame
	if Dialogic.current_timeline == null and mode == Mode.FREE:
		Router.refresh_rule_music()


## Po evencie Free Time: Frankie wraca do swojego pokoju i myśli o tym, z kim spędziła czas.
## Zostały sloty: "What should I do now?" i znowu baner Free Time.
## Po pierwszym Free Time w grze (przed kolacją): zdanie o kolacji w Creepaterii.
const FT_AFTER := "res://dialogs/freetime/ft_after.dtl"
func _after_free_time(who: String) -> void:
	var first := GameState.free_time_next == "ch1_interlude_01"
	await Router.go_to("dorm_frankie", true)
	await _play_and_wait(FT_AFTER, who)
	if GameState.free_time_left > 1:
		_use_free_time()
		if GameState.is_true("ch1.ft2"):
			GameState.set_var("ch1.ft3", true)     # dzień 2, drugi slot: uczniowie zmieniają miejsca
		await _play_and_wait(FT_AFTER, "more")
		Hud.free_time_banner()
		return
	if first:
		await _play_and_wait(FT_AFTER, "dinner")
	_use_free_time()


func _use_free_time() -> void:
	GameState.free_time_left = maxi(GameState.free_time_left - 1, 0)
	if GameState.free_time_left > 0:
		return
	var next := GameState.free_time_next
	GameState.free_time_next = ""
	if next != "":
		play.call_deferred(next)       # po zamknięciu bieżącej osi czasu


func _owns_any_present() -> bool:
	for p in PRESENTS.LIST:
		if GameState.present_count(p[0]) > 0:
			return true
	return false


## Klawisz wyjścia z pokoju: R na klawiaturze, B na padzie (pad emuluje wtedy Esc).
## Sam Esc z klawiatury w pokoju otwiera menu pauzy, jak w korytarzu.
func is_leave_key(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		return true
	return Pad.active and event.is_action_pressed("ui_cancel")


## Pytanie "Would you like to leave the room?" w oknie dialogowym z wyborem Yes / No
## (jak pytanie o prezent). Oś czasu: dialogs/system/leave_room.dtl.
func ask_leave() -> bool:
	GameState.set_var("ft.answer", "")
	await _play_and_wait("res://dialogs/system/leave_room.dtl", "")
	return GameState.get_var("ft.answer") == "yes"


func _play_and_wait(timeline: String, label: String) -> void:
	play(timeline, label)
	await Dialogic.timeline_ended


func _give_present(id: String, amount: int) -> void:
	var present := PRESENTS.find(id)
	if present.is_empty():
		push_warning("Flow: no present with id \"%s\" in game/data/presents.gd" % id)
		return
	GameState.add_present(id, amount)
	if amount > 0:
		Hud.toast("New present: %s%s" % [present[1], " x%d" % amount if amount > 1 else ""])


func _show_intro(character_id: String) -> void:
	meet(character_id)
	# dialog stoi, dopóki plansza postaci nie zniknie
	Dialogic.paused = true
	# gitara z końcówki odcinka w wersji tej postaci (tools/intro_music.py) albo zwykła;
	# plansza trwa dokładnie tyle co ona
	var slot := "character_intro_" + character_id
	if not Sfx.map.has(slot):
		slot = "character_intro"
	var stream: AudioStream = Sfx.stream_for(slot)
	var card: CanvasLayer = preload("res://game/ui/character_intro.gd").new()
	get_tree().root.add_child(card)
	if stream:
		card.play(character_id, stream.get_length() + 1.0)   # sekunda dłużej niż gitara
	else:
		card.play(character_id)
	await card.started
	var sting := Sfx.play(slot)
	if sting:
		Hud.duck_music(true, 0.15)
	await card.finished
	if sting:
		Sfx.fade_out(sting, stream, 0.5)   # gra jeszcze tylko wtedy, gdy planszę pominięto
		Hud.duck_music(false, 1.0)
	Dialogic.paused = false


var _cutscene_node: CanvasLayer
var _file_node: CanvasLayer


func _open_file(num: int, victim: String, evidence_id := "") -> void:
	if is_instance_valid(_file_node):
		_file_node.queue_free()
	var f: CanvasLayer = preload("res://game/ui/monstromi_file.gd").new()
	_file_node = f
	get_tree().root.add_child(f)
	# pod oknem dialogu, jak przerywniki
	var layout = get_tree().get_meta("dialogic_layout_node", null)
	if is_instance_valid(layout) and layout.get_parent() == f.get_parent():
		f.layer = layout.get("layer") if layout.get("layer") != null else 1
		f.get_parent().move_child(f, layout.get_index())
	if not Dialogic.timeline_ended.is_connected(_close_file):
		Dialogic.timeline_ended.connect(_close_file)
	f.open(num, victim, evidence_id)


func _close_file() -> void:
	if is_instance_valid(_file_node):
		var f := _file_node
		_file_node = null
		f.close()


func _cutscene(scene_name: String) -> void:
	if scene_name == "end":
		if is_instance_valid(_cutscene_node):
			var c := _cutscene_node
			_cutscene_node = null
			await c.finish()
		return
	if is_instance_valid(_cutscene_node):
		_cutscene_node.queue_free()
	Dialogic.paused = true
	if Dialogic.has_subsystem("Text"):
		Dialogic.Text.hide_textbox(true)
	var c: CanvasLayer = preload("res://game/ui/cutscene.gd").new()
	_cutscene_node = c
	Hud.set_cutscene(true)
	c.tree_exited.connect(func(): Hud.set_cutscene(is_instance_valid(_cutscene_node) and _cutscene_node != c))
	get_tree().root.add_child(c)
	# pod oknem dialogu: ta sama warstwa co układ Dialogic, ale wcześniej w drzewie
	var layout = get_tree().get_meta("dialogic_layout_node", null)
	if is_instance_valid(layout) and layout.get_parent() == c.get_parent():
		c.layer = layout.get("layer") if layout.get("layer") != null else 1
		c.get_parent().move_child(c, layout.get_index())
	await c.play(scene_name)
	Dialogic.paused = false


func _go_room(room_id: String) -> void:
	if room_id == Router.current_room_id:
		return
	# Wstrzymaj dialog na czas przejścia, żeby tekst nie leciał w trakcie ściemniania.
	Dialogic.paused = true
	await Router.go_to(room_id)
	Dialogic.paused = false


# ---------- skróty w tekście ----------

const WORD_COLOR := "#ffd23f"
const DLG_SOUNDS := "shock|surprise|realize|question|angry|nervous|sad|dread|laugh|impact|jump"
var _re_word := RegEx.create_from_string(r"\*\*(.+?)\*\*")
var _re_sound := RegEx.create_from_string(r"\{(" + DLG_SOUNDS + r")\}")
var _re_shake := RegEx.create_from_string(r"\{shake((?: [0-9.]+){0,2})\}")
var _re_flash := RegEx.create_from_string(r"\{flash((?: \S+?){0,2})\}")
var _re_pause := RegEx.create_from_string(r"\{p(?: ([0-9.]+))?\}")
## {telepathy} na początku (albo w środku) kwestii: reszta tekstu to myśl przesłana
## telepatycznie przez Scarah - Nunito pochylona, lawendowa, z poświatą i lekką falą.
var _re_telepathy := RegEx.create_from_string(r"\{telepathy\}\s*(.*)$")
const TELEPATHY_OPEN := "[font=res://game/ui/dialog/font_telepathy.tres][color=#e6dbff][outline_size=10][outline_color=#9b6dff70][wave amp=10.0 freq=2.5 connected=1]"
const TELEPATHY_CLOSE := "[/wave][/outline_color][/outline_size][/color][/font]"


func modifier_shortcuts(text: String) -> String:
	if not ("{" in text or "**" in text):
		return text
	var tm := _re_telepathy.search(text)
	if tm:
		text = text.substr(0, tm.get_start()) + TELEPATHY_OPEN + tm.get_string(1) + TELEPATHY_CLOSE
	text = _re_word.sub(text, "[signal=sfx dlg_word][color=" + WORD_COLOR + "]$1[/color]", true)
	text = _re_sound.sub(text, "[signal=sfx dlg_$1]", true)
	for m in _re_shake.search_all(text):
		var args := m.get_string(1).strip_edges()
		text = text.replace(m.get_string(), "[signal=shake %s]" % (args if args != "" else "1"))
	for m in _re_flash.search_all(text):
		var args := m.get_string(1).strip_edges()
		text = text.replace(m.get_string(), "[signal=flash %s]" % (args if args != "" else "white 0.5"))
	for m in _re_pause.search_all(text):
		var t := m.get_string(1)
		text = text.replace(m.get_string(), "[pause=%s]" % (t if t != "" else "0.6"))
	return text


# ---------- inscenizacja: jedna postać na ekranie ----------

const PROTAGONIST := "Frankie"

## "offscreen <Postać>": jej kwestie bez portretu (np. głos z głośników), do "offscreen off".
var _offscreen := ""


func _on_event_handled(ev: DialogicEvent) -> void:
	if not Dialogic.has_subsystem("Portraits"):
		return
	# sala rozpraw ma własne postacie 3D - bez portretów Dialogic
	var scene := get_tree().current_scene
	if scene and scene.has_method("trial_command"):
		if not Dialogic.Portraits.get_joined_characters().is_empty():
			Dialogic.Portraits.leave_all_characters("Instant Out", 0.0, false)
		return
	# pełnoekranowa ilustracja: rozmowa toczy się na samym obrazku, bez sprite'ów
	# (czarne tło to nie ilustracja: Frankie przedstawia się na czerni)
	if Hud.cg_picture():
		if not Dialogic.Portraits.get_joined_characters().is_empty():
			Dialogic.Portraits.leave_all_characters("Instant Out", 0.0, false)
		return
	if ev is DialogicTextEvent:
		var ch: DialogicCharacter = ev.character
		if ch == null:
			return
		if _is_protagonist(ch):
			return            # Frankie nie wchodzi sama; zostaje tylko, jeśli dodano ją kartą Join
		if _offscreen != "" and ch.get_identifier() == _offscreen:
			return            # sam głos (np. ogłoszenie z głośników)
		if is_instance_valid(_cutscene_node) or ch.portraits.is_empty():
			return
		if scene and scene.has_method("stages") and scene.stages(ch.get_identifier()):
			# stoi w tym pokoju: mówi z miejsca (popup_room), bez portretu na środku
			if not Dialogic.Portraits.get_joined_characters().is_empty():
				Dialogic.Portraits.leave_all_characters("Instant Out", 0.0, false)
			return
		_stage_alone(ch, ev.portrait)
	elif ev is DialogicCharacterEvent and ev.action == DialogicCharacterEvent.Actions.JOIN:
		var ch: DialogicCharacter = ev.character
		if ch == null:
			return
		if not _is_protagonist(ch) and scene and scene.has_method("stages") and scene.stages(ch.get_identifier()):
			_leave_instant(ch)   # Dialogic już ją dołączył: stoi w pokoju, więc bez portretu
			return
		_stage_alone(ch, "")      # Join (także Frankie, np. przy jej przedstawieniu) = sama na środku


## Ktoś dołączył jako portret Dialogic, a stoi w pokoju/korytarzu: od razu bez portretu
## (Join czeka na koniec animacji wejścia, więc samo event_handled byłoby za późno).
func _on_character_joined(info: Dictionary) -> void:
	var ch: DialogicCharacter = info.get("character")
	if ch == null or _is_protagonist(ch):
		return
	var scene := get_tree().current_scene
	if scene and scene.has_method("stages") and scene.stages(ch.get_identifier()):
		# nie usuwamy w trakcie animacji wejścia (Join czeka na nią); tylko chowamy,
		# a po zakończeniu Joina gałąź JOIN w _on_event_handled zdejmuje portret
		var node = Dialogic.Portraits.character_nodes.get(ch.get_identifier())
		if node is CanvasItem:
			node.visible = false
			node.modulate.a = 0.0       # animacja wejścia rusza modulate, nie visible


## Czy na ekranie stoi portret Frankie (wtedy pokój za nią jest pusty).
## Na ekranie jest pytanie z wyborem (np. "Should I give X a present?"): wtedy bez rozmycia.
func asking() -> bool:
	if Dialogic.current_timeline == null or not Dialogic.has_subsystem("Choices"):
		return false
	var evs := Dialogic.current_timeline_events
	var i := Dialogic.current_event_idx
	if i < 0 or i >= evs.size():
		return false
	# także chwilę przed pytaniem (join, etykieta, głos): bez mignięcia rozmycia
	for j in range(i, mini(i + 6, evs.size())):
		if evs[j] is DialogicTextEvent or evs[j] is DialogicChoiceEvent:
			return Dialogic.Choices.is_question(j)
	return false


func frankie_on_screen() -> bool:
	for ch in Dialogic.Portraits.get_joined_characters():
		if _is_protagonist(ch):
			return true
	return false


func _is_protagonist(ch: DialogicCharacter) -> bool:
	return ch.get_identifier() == PROTAGONIST or ch.get_character_name() == PROTAGONIST


## Zostawia na ekranie tylko tę postać, na środku.
func _stage_alone(ch: DialogicCharacter, portrait: String) -> void:
	for other in Dialogic.Portraits.get_joined_characters():
		if other != ch:
			_leave_instant(other)
	if Dialogic.Portraits.is_character_joined(ch):
		var pos: String = Dialogic.Portraits.portraits.get(ch.get_identifier(), {}).get("position_id", "center")
		if pos != "center":
			Dialogic.Portraits.move_character(ch, "center", 0.0)
	else:
		if portrait == "":
			portrait = ch.default_portrait
		Dialogic.Portraits.join_character(ch, portrait, "center", false, 0, "", "Fade In", 0.2, false)


func _leave_instant(ch: DialogicCharacter) -> void:
	if Dialogic.Portraits.is_character_joined(ch):
		Dialogic.Portraits.leave_character(ch, "Instant Out", 0.0, false)


func _evidence(id: String) -> EvidenceItem:
	var path := GameState.EVIDENCE_DIR + id + ".tres"
	return load(path) as EvidenceItem if ResourceLoader.exists(path) else null


func _item_texture(what: String) -> Texture2D:
	if what.begins_with("res://"):
		return load(what) as Texture2D if ResourceLoader.exists(what) else null
	var ev := _evidence(what)
	return ev.image if ev else null


## Rodzaj pytania na rozprawie do ekranu wyników: anagram / spot / evidence / question.
func _question_kind(id: String) -> String:
	var q: Dictionary = preload("res://game/data/questions.gd").QUESTIONS.get(id, {})
	if q.has("word"):
		return "anagram"
	if q.has("spot"):
		return "spot"
	if q.has("evidence"):
		return "evidence"
	return "question"


## Koniec wersji z samym prologiem: zaraz po planszy "Prologue End" powrót do menu.
func _prologue_end() -> void:
	mode = Mode.MENU
	Dialogic.end_timeline()
	Dialogic.paused = false
	Router.go_to_menu()
