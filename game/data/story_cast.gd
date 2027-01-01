## Kto gdzie stoi w danym momencie fabuły (postacie do rozmowy poza holem).
##
## Klucz: id pokoju 3D (popup_room.gd) albo id korytarza na parterze (hall_west, hall_north,
## hall_east, hall_south - corridor_network.gd).
## Wpis:
##   who       imię postaci (plik characters/<who>.dch, sprite art/sprites/<KOD>/<KOD>_00_neutral.png)
##   at        pokój 3D: punkt między stopami w pikselach obrazka pokoju (art/rooms/<pokój>.png)
##   z, x      korytarz: metry wzdłuż korytarza (ujemne, od początku) i w poprzek (-3..3)
##   timeline  rozmowa po kliknięciu
##   again     etykieta w tej osi czasu dla kolejnych rozmów (domyślnie "again"; "" = od nowa)
##   show_if   kiedy stoi (składnia jak w show_if przedmiotów: "a&!b")
## Wysokość postaci liczy się sama z perspektywy pokoju (HEIGHTS niżej, w metrach).
## "scale" poprawia ją tam, gdzie obrazek pokoju jest rysowany z wyżej niż oczy (np. aula: 0.5).

const CAST := {
	# ---------- przed rozprawą: wszyscy w przedsionku sali rozpraw ----------
	"trial_foyer": [
		{"who": "Rochelle", "at": Vector2(1375, 1790), "timeline": "talk_rochelle"},
		{"who": "Ghoulia", "at": Vector2(950, 1790), "timeline": "talk_ghoulia"},
		{"who": "Toralei", "at": Vector2(3062, 1790), "timeline": "talk_toralei"},
		{"who": "Spectra", "at": Vector2(3575, 1790), "timeline": "talk_spectra"},
		{"who": "Operetta", "at": Vector2(350, 1890), "timeline": "talk_operetta"},
		{"who": "Jackson", "at": Vector2(1175, 1890), "timeline": "talk_jackson"},
		{"who": "Heath", "at": Vector2(1975, 1890), "timeline": "talk_heath"},
		{"who": "Scarah", "at": Vector2(2787, 1890), "timeline": "talk_scarah"},
		{"who": "Clawd", "at": Vector2(3675, 1890), "timeline": "talk_clawd"},
		{"who": "Clawdeen", "at": Vector2(775, 1990), "timeline": "talk_clawdeen"},
		{"who": "Cleo", "at": Vector2(1562, 1990), "timeline": "talk_cleo"},
		{"who": "Deuce", "at": Vector2(2375, 1990), "timeline": "talk_deuce"},
		{"who": "Draculaura", "at": Vector2(3225, 1990), "timeline": "talk_draculaura"},
		{"who": "Abbey", "at": Vector2(3850, 1990), "timeline": "talk_abbey"},
	],
	# ---------- PROLOG: wszyscy rozrzuceni po parterze ----------
	"biteology": [
		{"who": "Draculaura", "at": Vector2(2050, 1540), "timeline": "pro_dra_classroom", "show_if": "ch0.w_prologu&!ch0.wyjscie_z_klasy"},
	],
	"hall_south": [
		{"who": "Toralei", "scale": 1.12, "z": -14.0, "x": 1.5, "timeline": "pro_toralei", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},   # 1.72 m * 1.12 = 1.93 m
		{"who": "Rochelle", "scale": 1.12, "z": -10.0, "x": -1.3, "timeline": "ch1_d2_rochelle", "show_if": "ch1.d2_rano"},
		# ROZDZIAŁ 1, noc 1: Rochelle na patrolu
		{"who": "Rochelle", "scale": 1.12, "z": -6.0, "x": -1.3, "timeline": "ch1_n1_rochelle", "show_if": "ch1.n1_spacer"},
		{"who": "Toralei", "scale": 1.12, "z": -10.8, "x": 1.4, "timeline": "ch1_d2_rochelle", "show_if": "ch1.d2_rano"},
		# dzień 2, Free Time: Draculaura i Clawdeen przy szafkach, chipsy
		{"who": "Draculaura", "scale": 1.12, "z": -13.0, "x": 0.4, "show_if": "ch1.ft2&!ch1.ft3"},
		{"who": "Clawdeen", "scale": 1.12, "z": -13.2, "x": 1.5, "show_if": "ch1.ft2&!ch1.ft3"},
	],
	"hall_west": [
		# ROZDZIAŁ 1, noc 1: Toralei "nie czeka" na korytarzu
		{"who": "Toralei", "scale": 1.12, "z": -20.0, "x": 1.4, "timeline": "ch1_n1_toralei", "show_if": "ch1.n1_spacer"},
	],
	"hall_north": [
		{"who": "Jackson", "scale": 1.12, "z": -11.0, "x": -1.2, "timeline": "pro_jackson", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},   # 1.80 m * 1.12 = 2.0 m, wyższy od Frankie
		{"who": "Jackson", "scale": 1.12, "z": -11.0, "x": -1.2, "show_if": "ch1.ft1&!ch1.ft2"},
		# dzień 2 rano: Lagoona przy drzwiach do szatni / basenu
		{"who": "Lagoona", "scale": 1.12, "z": -19.5, "x": -1.3, "timeline": "ch1_d2_lagoona", "show_if": "ch1.d2_rano"},
		# dzień 2, Free Time: Lagoona sama przy drzwiach do basenu
		{"who": "Lagoona", "scale": 1.12, "z": -19.5, "x": -1.3, "show_if": "ch1.ft2&!ch1.ft3"},
		{"who": "Abbey", "scale": 1.12, "z": -19.8, "x": -0.2, "show_if": "ch1.ft2&!ch1.ft3"},
	],
	"casketball_court": [
		# dzień 2, Free Time slot 3 (drugi slot dnia): uczniowie przechodzą gdzie indziej
		{"who": "Clawd", "at": Vector2(1700, 1460), "show_if": "ch1.ft3"},
		{"who": "Draculaura", "at": Vector2(2060, 1520), "show_if": "ch1.ft3"},
		{"who": "Draculaura", "at": Vector2(2060, 1520), "scale": 0.75, "timeline": "res://dialogs/prolog/meet/pro_dra_corridor.dtl", "again": "", "show_if": "ch0.wyjscie_z_klasy&!ch0.zebranie"},   # idzie z Frankie
		{"who": "Clawd", "scale": 0.75, "at": Vector2(1700, 1460), "timeline": "pro_clawd", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
		{"who": "Clawdeen", "scale": 0.75, "at": Vector2(2420, 1440), "timeline": "pro_clawdeen", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
		{"who": "Clawd", "scale": 0.75, "at": Vector2(1700, 1460), "show_if": "ch1.ft1&!ch1.ft2"},
	],
	"pool": [
		# dzień 2, Free Time slot 3 (drugi slot dnia): uczniowie przechodzą gdzie indziej
		{"who": "Lagoona", "at": Vector2(1420, 1520), "show_if": "ch1.ft3"},
		{"who": "Abbey", "at": Vector2(1900, 1560), "show_if": "ch1.ft3"},
		{"who": "Draculaura", "at": Vector2(1900, 1560), "timeline": "res://dialogs/prolog/meet/pro_dra_corridor.dtl", "again": "", "show_if": "ch0.wyjscie_z_klasy&!ch0.zebranie"},   # idzie z Frankie
		{"who": "Lagoona", "at": Vector2(1420, 1520), "timeline": "pro_lagoona", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
	],
	"creepateria": [
		# dzień 2, Free Time slot 3 (drugi slot dnia): uczniowie przechodzą gdzie indziej
		{"who": "Toralei", "at": Vector2(2450, 1650), "show_if": "ch1.ft3"},
		# ROZDZIAŁ 1, po kolacji (interludium 1): zostaje tylko Deuce, musi pozmywać
		{"who": "Deuce", "at": Vector2(2250, 1550), "show_if": "@ch1_interlude_01_dishes"},
		{"who": "Deuce", "at": Vector2(2250, 1550), "timeline": "ch1_n1_deuce", "again": "", "show_if": "ch1.n1_spacer"},
		{"who": "Draculaura", "at": Vector2(2660, 1320), "timeline": "res://dialogs/prolog/meet/pro_dra_corridor.dtl", "again": "", "show_if": "ch0.wyjscie_z_klasy&!ch0.zebranie"},   # idzie z Frankie, tuż obok Abbey
		{"who": "Abbey", "at": Vector2(2380, 1290), "timeline": "pro_abbey", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
		{"who": "Heath", "at": Vector2(1960, 1470), "timeline": "pro_heath", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
		{"who": "Heath", "at": Vector2(1960, 1470), "show_if": "ch1.ft1&!ch1.ft3"},
		{"who": "Clawd", "at": Vector2(2330, 1480), "show_if": "ch1.ft2&!ch1.ft3"},
	],
	"kitchen": [
		{"who": "Draculaura", "at": Vector2(1450, 1640), "timeline": "res://dialogs/prolog/meet/pro_dra_corridor.dtl", "again": "", "show_if": "ch0.wyjscie_z_klasy&!ch0.zebranie"},   # idzie z Frankie, obok Deuce'a
		{"who": "Deuce", "at": Vector2(1230, 1700), "timeline": "pro_deuce", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
		{"who": "Deuce", "at": Vector2(1230, 1700), "show_if": "ch1.ft1&!ch1.n1_spacer"},
		# dzień 2, Free Time: Rochelle pilnuje kuchni
		{"who": "Rochelle", "at": Vector2(3300, 1750), "show_if": "ch1.ft2"},
	],
	"library": [
		{"who": "Draculaura", "at": Vector2(2250, 1800), "timeline": "res://dialogs/prolog/meet/pro_dra_corridor.dtl", "again": "", "show_if": "ch0.wyjscie_z_klasy&!ch0.zebranie"},   # idzie z Frankie
		{"who": "Ghoulia", "at": Vector2(2720, 1760), "timeline": "pro_ghoulia", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
		{"who": "Scarah", "at": Vector2(3220, 1700), "timeline": "pro_scarah", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
		{"who": "Ghoulia", "at": Vector2(2720, 1760), "show_if": "ch1.ft1&!ch1.ft3"},
		{"who": "Scarah", "at": Vector2(3220, 1700), "show_if": "ch1.ft1&!ch1.ft3"},
	],
	"projector_room": [
		# dzień 2, Free Time slot 3 (drugi slot dnia): uczniowie przechodzą gdzie indziej
		{"who": "Clawdeen", "at": Vector2(1300, 1200), "show_if": "ch1.ft3"},
		{"who": "Ghoulia", "at": Vector2(2250, 1650), "show_if": "ch1.ft3"},
		{"who": "Draculaura", "at": Vector2(2600, 1330), "timeline": "res://dialogs/prolog/meet/pro_dra_corridor.dtl", "again": "", "show_if": "ch0.wyjscie_z_klasy&!ch0.zebranie"},   # idzie z Frankie
		{"who": "Cleo", "at": Vector2(2060, 1240), "timeline": "pro_cleo", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
		{"who": "Cleo", "at": Vector2(2060, 1240), "show_if": "ch1.ft1&!ch1.ft2"},
	],
	"aula": [
		# dzień 2, Free Time slot 3 (drugi slot dnia): uczniowie przechodzą gdzie indziej
		{"who": "Heath", "at": Vector2(1160, 1440), "show_if": "ch1.ft3"},
		{"who": "Jackson", "at": Vector2(1980, 1830), "show_if": "ch1.ft3"},
		{"who": "Draculaura", "at": Vector2(1960, 1640), "scale": 0.6, "timeline": "res://dialogs/prolog/meet/pro_dra_corridor.dtl", "again": "", "show_if": "ch0.wyjscie_z_klasy&!ch0.zebranie"},   # idzie z Frankie
		{"who": "Operetta", "at": Vector2(2064, 1800), "scale": 0.6, "timeline": "pro_operetta", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
		# PROLOG, zebranie (prolog_02/03): wszyscy w auli, Monstromi na mównicy
		{"who": "Ghoulia", "at": Vector2(1960, 1600), "scale": 0.6, "show_if": "ch0.zebranie&ch0.w_prologu"},
		{"who": "Rochelle", "at": Vector2(2660, 1545), "scale": 0.6, "show_if": "ch0.zebranie&ch0.w_prologu"},
		{"who": "Jackson", "at": Vector2(1980, 1830), "scale": 0.6, "show_if": "ch0.zebranie&ch0.w_prologu"},
		{"who": "Cleo", "at": Vector2(2140, 1950), "scale": 0.6, "show_if": "ch0.zebranie&ch0.w_prologu"},
		{"who": "Draculaura", "at": Vector2(1180, 1560), "scale": 0.6, "show_if": "ch0.zebranie&ch0.w_prologu"},
		{"who": "Clawdeen", "at": Vector2(1820, 2190), "scale": 0.6, "show_if": "ch0.zebranie&ch0.w_prologu"},
		{"who": "Toralei", "at": Vector2(2900, 1560), "scale": 0.6, "show_if": "ch0.zebranie&ch0.w_prologu"},
		{"who": "Abbey", "at": Vector2(2870, 1690), "scale": 0.6, "show_if": "ch0.zebranie&ch0.w_prologu"},
		{"who": "Clawd", "at": Vector2(1620, 2080), "scale": 0.6, "show_if": "ch0.zebranie&ch0.w_prologu"},
		{"who": "Deuce", "at": Vector2(2930, 1440), "scale": 0.6, "show_if": "ch0.zebranie&ch0.w_prologu"},
		{"who": "Heath", "at": Vector2(1160, 1440), "scale": 0.6, "show_if": "ch0.zebranie&ch0.w_prologu"},
		{"who": "Operetta", "at": Vector2(2500, 2080), "scale": 0.6, "show_if": "ch0.zebranie&ch0.w_prologu"},
		{"who": "Lagoona", "at": Vector2(1215, 1690), "scale": 0.6, "show_if": "ch0.zebranie&ch0.w_prologu"},
		{"who": "Scarah", "at": Vector2(2320, 2190), "scale": 0.6, "show_if": "ch0.zebranie&ch0.w_prologu"},
		{"who": "Monstromi", "at": Vector2(1530, 1330), "scale": 0.6, "front": true, "show_if": "ch0.m_scena&ch0.w_prologu"},
		# ROZDZIAŁ 1, sceny 1-2 (zasady i karty uczniów): wszyscy stoją na podłodze auli (przejścia, przy ścianach)
		{"who": "Ghoulia", "at": Vector2(1960, 1600), "scale": 0.6, "show_if": "ch1.s_aula"},
		{"who": "Rochelle", "at": Vector2(2660, 1545), "scale": 0.6, "show_if": "ch1.s_aula"},
		{"who": "Jackson", "at": Vector2(1980, 1830), "scale": 0.6, "show_if": "ch1.s_aula"},
		{"who": "Cleo", "at": Vector2(2140, 1950), "scale": 0.6, "show_if": "ch1.s_aula"},
		{"who": "Draculaura", "at": Vector2(1180, 1560), "scale": 0.6, "show_if": "ch1.s_aula"},
		{"who": "Clawdeen", "at": Vector2(1820, 2190), "scale": 0.6, "show_if": "ch1.s_aula"},
		{"who": "Toralei", "at": Vector2(2900, 1560), "scale": 0.6, "show_if": "ch1.s_aula"},
		{"who": "Abbey", "at": Vector2(2870, 1690), "scale": 0.6, "show_if": "ch1.s_aula"},
		{"who": "Clawd", "at": Vector2(1620, 2080), "scale": 0.6, "show_if": "ch1.s_aula"},
		{"who": "Deuce", "at": Vector2(2930, 1440), "scale": 0.6, "show_if": "ch1.s_aula"},
		{"who": "Heath", "at": Vector2(1160, 1440), "scale": 0.6, "show_if": "ch1.s_aula"},
		{"who": "Operetta", "at": Vector2(2500, 2080), "scale": 0.6, "show_if": "ch1.s_aula"},
		{"who": "Lagoona", "at": Vector2(1215, 1690), "scale": 0.6, "show_if": "ch1.s_aula"},
		{"who": "Scarah", "at": Vector2(2320, 2190), "scale": 0.6, "show_if": "ch1.s_aula"},
		# ROZDZIAŁ 1, po scenie 2: kto jeszcze stoi w auli (krótkie rozmowy)
		{"who": "Operetta", "at": Vector2(2500, 2080), "scale": 0.6, "timeline": "ch1_aula_operetta", "show_if": "ch1.akademik"},
		{"who": "Ghoulia", "at": Vector2(1960, 1600), "scale": 0.6, "timeline": "ch1_aula_ghoulia", "show_if": "ch1.akademik"},
		{"who": "Heath", "at": Vector2(1160, 1440), "scale": 0.6, "timeline": "ch1_aula_heath", "show_if": "ch1.akademik"},
		{"who": "Jackson", "at": Vector2(1980, 1830), "scale": 0.6, "timeline": "ch1_aula_jackson", "show_if": "ch1.akademik"},
		{"who": "Cleo", "at": Vector2(2140, 1950), "scale": 0.6, "timeline": "ch1_aula_cleo", "show_if": "ch1.akademik"},
		{"who": "Rochelle", "at": Vector2(2660, 1545), "scale": 0.6, "timeline": "ch1_aula_rochelle", "show_if": "ch1.akademik"},
	],
	"entrance": [
		# dzień 2, Free Time slot 3 (drugi slot dnia): uczniowie przechodzą gdzie indziej
		{"who": "Cleo", "at": Vector2(2700, 1700), "show_if": "ch1.ft3"},
		{"who": "Draculaura", "at": Vector2(2380, 1600), "timeline": "res://dialogs/prolog/meet/pro_dra_corridor.dtl", "again": "", "show_if": "ch0.wyjscie_z_klasy&!ch0.zebranie"},   # idzie z Frankie
		{"who": "Rochelle", "at": Vector2(2880, 1660), "timeline": "pro_rochelle", "again": "", "show_if": "ch0.w_prologu&ch0.wyjscie_z_klasy&!ch0.zebranie"},
		{"who": "Rochelle", "at": Vector2(2880, 1660), "show_if": "ch1.ft1&!ch1.ft2"},
	],
	# ---------- ROZDZIAŁ 1, Free Time dnia 1 (scenariusz: domyślne miejsca) ----------
	"dorms": [
		{"who": "Draculaura", "scale": 1.12, "z": -6.0, "x": -1.4, "show_if": "ch1.ft1&!ch1.ft2"},
		{"who": "Clawdeen", "scale": 1.12, "z": -8.5, "x": 1.4, "show_if": "ch1.ft1&!ch1.ft2"},
		{"who": "Toralei", "scale": 1.12, "z": -11.0, "x": -1.0, "show_if": "ch1.ft1&!ch1.ft3"},
		# dzień 2, Free Time: Cleo i Jackson siedzą u siebie. Na korytarzu ich nie ma: klik w ich drzwi
		# -> "Should I spend time with...?" -> pukanie, drzwi się uchylają, postać staje obok drzwi
		{"who": "Cleo", "scale": 1.12, "z": -6.2, "x": 1.25, "behind_door": "dorm_cleo", "show_if": "ch1.ft2&!ch1.ft3"},
		{"who": "Jackson", "scale": 1.12, "z": -17.0, "x": 1.25, "behind_door": "dorm_jackson", "show_if": "ch1.ft2&!ch1.ft3"},
		# slot 3: Scarah u siebie (też za drzwiami: puknięcie i wychodzi)
		{"who": "Scarah", "scale": 1.12, "z": -24.2, "x": 1.25, "behind_door": "dorm_scarah", "show_if": "ch1.ft3"},
		# ROZDZIAŁ 1, dzień 2 rano (scena 9): rozmowy opcjonalne
		{"who": "Jackson", "scale": 1.12, "z": -7.0, "x": 1.3, "timeline": "ch1_d2_jackson", "show_if": "ch1.d2_rano"},
		# ROZDZIAŁ 1, noc 1 (scena 8): Cleo w drzwiach swojego pokoju (5), czeka na wszystkich
		# ... i stoi dalej w trakcie tej rozmowy (ch1.n1_spacer gaśnie na jej początku): ta sama postać,
		# więc kamera i ostrość zostają na niej od pierwszej klatki
		{"who": "Cleo", "scale": 1.12, "z": -7.2, "x": 1.2, "timeline": "ch1_night_01", "again": "", "show_if": "ch1.n1_spacer|@ch1_night_01_dorms"},
	],
	"locker_room": [
		{"who": "Lagoona", "at": Vector2(2700, 1900), "show_if": "ch1.ft1&!ch1.ft2"},
		{"who": "Abbey", "at": Vector2(1500, 1950), "show_if": "ch1.ft1&!ch1.ft2"},
	],
	"backstage": [
		{"who": "Operetta", "at": Vector2(1900, 1700), "show_if": "ch1.ft1"},
	],
}

## Wzrost postaci w metrach (razem z włosami, uszami i obcasami).
const HEIGHTS := {
	"Abbey": 1.86, "Clawd": 1.92, "Clawdeen": 1.72, "Cleo": 1.74, "Deuce": 1.86,
	"Draculaura": 1.45, "Frankie": 1.78, "Ghoulia": 1.66, "Heath": 1.82, "Holt": 1.84,
	"Jackson": 1.80, "Lagoona": 1.70, "Operetta": 1.74, "Rochelle": 1.60, "Scarah": 1.72,
	"Spectra": 1.72, "Toralei": 1.72, "Monstromi": 1.0,
}

const CODES := {"Abbey": "ABB", "Clawd": "CWD", "Clawdeen": "CLD", "Cleo": "CLE", "Deuce": "DEU",
		"Draculaura": "DRA", "Frankie": "FRA", "Ghoulia": "GHO", "Heath": "HEA", "Holt": "HOL",
		"Jackson": "JAC", "Lagoona": "LAG", "Operetta": "OPE", "Rochelle": "ROC", "Scarah": "SCA",
		"Spectra": "SPE", "Toralei": "TOR", "Monstromi": "MON"}


## Wspólne płótno sprite'ów stojących w pokoju: każda mina ma ten sam wzrost postaci
## i stopy na środku u dołu, więc można je podmieniać w trakcie rozmowy.
const STAGE_H := 1700
const STAGE_W := 1150
static var _stage_cache := {}


## Ścieżka całej sylwetki (art/sprites) dla miny z pliku postaci (characters/<who>.dch).
static func pose_path(who: String, pose: String) -> String:
	var code: String = CODES.get(who, "")
	var neutral := "res://art/sprites/%s/%s_00_neutral.png" % [code, code]
	if pose == "" or pose == "neutral" or not ResourceLoader.exists("res://characters/%s.dch" % who):
		return neutral
	var ch = load("res://characters/%s.dch" % who)
	var p: Dictionary = ch.portraits.get(pose, {})
	var img := str(p.get("export_overrides", {}).get("image", "")).replace("\"", "")
	if img == "":
		return neutral
	img = img.replace("/sprites_half/", "/sprites/")
	return img if ResourceLoader.exists(img) else neutral


## Sprite stojący w pokoju (cała sylwetka) w danej minie, na wspólnym płótnie.
static func stage_texture(who: String, pose := "") -> Texture2D:
	var path := pose_path(who, pose)
	if _stage_cache.has(path):
		return _stage_cache[path]
	if not _jobs.has(path):
		_queue.erase(path)
		_start_job(path)
	if not _jobs.has(path):
		return null
	return _finish_job(path)


## Buduje z góry (na wszystkich rdzeniach naraz) sprite'y do stania w pokoju: dla postaci
## wchodzących do pokoju (wait = true: od razu gotowe) albo dla min z dialogu, który właśnie
## rusza (wait = false: liczą się w tle, a stage_texture najwyżej dokończy czekanie).
## Bez tego każda postać kosztowała ok. 0,2 s po kolei (czarny ekran przy wejściu, ścinka
## przy pierwszej nowej minie w rozmowie).
static func prewarm(pairs: Array, wait := true) -> void:
	var paths: Array[String] = []
	for p in pairs:
		var path := pose_path(str(p[0]), str(p[1]) if p.size() > 1 else "")
		if not _stage_cache.has(path) and not _jobs.has(path) and path not in paths:
			paths.append(path)
	if not wait:
		# w tle: kolejka rozkładana po klatkach (pump), na niskim priorytecie - inaczej
		# wczytanie kilkudziesięciu min naraz zacina grę i muzykę (dźwięk "robotyczny")
		# nowsze prośby (miny bieżącej rozmowy) idą przed resztę obsady liczonej od startu gry
		for k in range(paths.size() - 1, -1, -1):
			_queue.erase(paths[k])
			_queue.push_front(paths[k])
		return
	for path in paths:
		_start_job(path, false)      # niski priorytet: połowa rdzeni zostaje dla dźwięku i gry
	for path in paths:
		if _jobs.has(path):
			_finish_job(path)


static var _queue: Array[String] = []      # miny do zbudowania w tle, po jednej na klatkę


## Co klatkę (Flow._process): zaczyna jedną minę z kolejki i kończy jedną gotową.
static func pump() -> void:
	if not _queue.is_empty() and _jobs.size() < 2:
		var path: String = _queue.pop_front()
		if not _stage_cache.has(path) and not _jobs.has(path):
			_start_job(path, false)
	finish_ready_job()


## Mina potrzebna od razu (stage_texture): jeśli czeka w kolejce, zdejmij ją z kolejki.
static func _unqueue(path: String) -> void:
	_queue.erase(path)


## Wszystkie postacie z obsady (z ich minami z wpisów): do zbudowania w tle zaraz po starcie gry,
## żeby pierwsze wejście do pokoju z postaciami nie czekało na nie na czarnym ekranie.
static func all_cast_pairs() -> Array:
	var out := []
	for table in [CAST, SCENES]:
		for room in table:
			for e in table[room]:
				var p := [str(e.get("who", "")), str(e.get("pose", ""))]
				if p not in out:
					out.append(p)
	return out


## Miny, których używa dany dialog (do prewarm(..., false) na jego starcie).
static func timeline_poses(tl: DialogicTimeline) -> Array:
	var out := []
	if tl == null:
		return out
	for ev in tl.events:
		if ev is DialogicTextEvent and ev.character != null:
			out.append([ev.character.get_identifier(), str(ev.portrait)])
		elif ev is DialogicCharacterEvent and ev.character != null:
			out.append([ev.character.get_identifier(), str(ev.portrait)])
	return out


static var _jobs := {}          # ścieżka -> [id zadania, wynik [obraz, prostokąt postaci]]


static func _start_job(path: String, urgent := true) -> void:
	var src := load(path) as Texture2D
	if src == null:
		return
	var img := src.get_image()        # odczyt tekstury: tylko w głównym wątku
	if img == null:
		return
	var out := []
	var id := WorkerThreadPool.add_task(_build_stage.bind(img, out), urgent, "stage " + path.get_file())
	_jobs[path] = [id, out]


## Kończy jedno zadanie, które już się policzyło w tle (bez czekania). false = żadne nie było gotowe.
static func finish_ready_job() -> bool:
	for path in _jobs:
		if WorkerThreadPool.is_task_completed(_jobs[path][0]):
			_finish_job(path)
			return true
	return false


static func _finish_job(path: String) -> Texture2D:
	var job: Array = _jobs[path]
	_jobs.erase(path)
	WorkerThreadPool.wait_for_task_completion(job[0])
	var out: Array = job[1]
	if out.is_empty():
		return null
	var tex := ImageTexture.create_from_image(out[0])
	tex.set_meta("figure", out[1])
	tex.set_meta("feet", out[2])
	_stage_cache[path] = tex
	return tex


## W wątku roboczym: przycina do postaci, skaluje do STAGE_H i stawia stopami na dole płótna.
static func _build_stage(img: Image, out: Array) -> void:
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var r := img.get_used_rect()
	var sub := img.get_region(r)
	var s := float(STAGE_H) / maxf(r.size.y, 1.0)
	var w := int(r.size.x * s)
	var h := STAGE_H
	if w > STAGE_W:
		h = int(h * float(STAGE_W) / w)
		w = STAGE_W
	w = maxi(w, 1)
	h = maxi(h, 1)
	sub.resize(w, h, Image.INTERPOLATE_LANCZOS)
	var canvas := Image.create(STAGE_W, STAGE_H, false, Image.FORMAT_RGBA8)
	var at := Vector2i((STAGE_W - w) / 2, STAGE_H - h)
	canvas.blit_rect(sub, Rect2i(Vector2i.ZERO, sub.get_size()), at)
	out.append(canvas)
	out.append(Rect2i(at, Vector2i(w, h)))
	# szerokość stóp (dolne 5% sylwetki): do cienia pod postacią, bez czytania tekstury z karty graficznej
	var x0 := STAGE_W
	var x1 := 0
	for y in range(maxi(STAGE_H - 1 - int(STAGE_H * 0.05), 0), STAGE_H, 2):
		for x in range(at.x, at.x + w, 3):
			if canvas.get_pixel(x, y).a > 0.5:
				x0 = mini(x0, x)
				x1 = maxi(x1, x)
	out.append(float(x1 - x0) if x1 > x0 else STAGE_W * 0.4)


## Sprite postaci do stania w pokoju.
static func texture(who: String) -> Texture2D:
	var code: String = CODES.get(who, "")
	return load("res://art/sprites/%s/%s_00_neutral.png" % [code, code]) as Texture2D


## Prostokąt samej postaci w teksturze (bez przezroczystych brzegów).
static func figure_rect(tex: Texture2D) -> Rect2i:
	if tex.has_meta("figure"):
		return tex.get_meta("figure")
	var img := tex.get_image()
	if img == null:
		return Rect2i(Vector2i.ZERO, Vector2i(tex.get_size()))
	if img.is_compressed():
		img.decompress()
	return img.get_used_rect()


## Rozdział 1: kto stoi w pokoju podczas danej sceny (ch1.scena = "<plik>_<pokój>").
## Gdy scena trwa, w pokoju stoją tylko te postacie (reszta wpisów z CAST jest schowana).
const SCENES := {
	"locker_room": [
		# scena przy basenie (dzień 1): każdy stoi tylko wtedy, kiedy jest w scenie
		{"who": "Abbey", "at": Vector2(2000, 1750), "show_if": "@ch1_daily_02_locker_room|@ch1_daily_02_heath|@ch1_daily_02_lagoona|@ch1_daily_02_end"},
		{"who": "Heath", "at": Vector2(2900, 1650), "show_if": "@ch1_daily_02_heath|@ch1_daily_02_end"},
		{"who": "Lagoona", "at": Vector2(3550, 1950), "show_if": "@ch1_daily_02_lagoona"},
		{"who": "Scarah", "at": Vector2(3550, 1950), "show_if": "@ch1_daily_02_scarah"},
		{"who": "Lagoona", "at": Vector2(2000, 1750), "show_if": "@ch1_day2_04_locker_room"},
		{"who": "Draculaura", "at": Vector2(2900, 1650), "show_if": "@ch1_day2_04_locker_room"},
	],
	"kitchen": [
		{"who": "Deuce", "at": Vector2(2700, 1500), "show_if": "@ch1_interlude_01_kitchen"},
		{"who": "Heath", "at": Vector2(1230, 1700), "show_if": "@ch1_interlude_01_kitchen"},
		{"who": "Deuce", "at": Vector2(2700, 1500), "show_if": "@ch1_day2_05_kitchen"},
		{"who": "Rochelle", "at": Vector2(1230, 1700), "show_if": "@ch1_day2_05_kitchen"},
		{"who": "Draculaura", "at": Vector2(2950, 1700), "show_if": "@ch1_day2_05_kitchen"},
		{"who": "Ghoulia", "at": Vector2(1450, 1640), "show_if": "@ch1_day2_05_kitchen"},
		{"who": "Operetta", "at": Vector2(2550, 1800), "show_if": "@ch1_day2_05_kitchen"},
		{"who": "Clawdeen", "at": Vector2(1300, 1450), "show_if": "@ch1_day2_05_kitchen"},
		{"who": "Heath", "at": Vector2(2650, 1250), "show_if": "@ch1_day2_05_kitchen"},
		{"who": "Clawd", "at": Vector2(3000, 1350), "show_if": "@ch1_day2_05_kitchen"},
		{"who": "Jackson", "at": Vector2(1100, 1900), "show_if": "@ch1_day2_05_kitchen"},
	],
	"creepateria": [
		{"who": "Toralei", "at": Vector2(3460, 1620), "show_if": "@ch1_interlude_01_creepateria*"},
		{"who": "Heath", "at": Vector2(1000, 1450), "show_if": "@ch1_interlude_01_creepateria*"},
		{"who": "Draculaura", "at": Vector2(1400, 1450), "show_if": "@ch1_interlude_01_creepateria*"},
		{"who": "Clawdeen", "at": Vector2(3100, 1720), "show_if": "@ch1_interlude_01_creepateria*"},
		{"who": "Rochelle", "at": Vector2(560, 1450), "show_if": "@ch1_interlude_01_creepateria_knock"},
		{"who": "Cleo", "at": Vector2(2130, 1450), "show_if": "@ch1_interlude_01_creepateria*"},
		{"who": "Lagoona", "at": Vector2(1800, 1720), "show_if": "@ch1_interlude_01_creepateria*"},
		{"who": "Operetta", "at": Vector2(2450, 1700), "show_if": "@ch1_interlude_01_creepateria*"},
		{"who": "Abbey", "at": Vector2(2795, 1200), "show_if": "@ch1_interlude_01_creepateria*"},
		{"who": "Clawd", "at": Vector2(1200, 1180), "show_if": "@ch1_interlude_01_creepateria*"},
		{"who": "Deuce", "at": Vector2(825, 1180), "show_if": "@ch1_interlude_01_creepateria*"},
		{"who": "Jackson", "at": Vector2(1570, 1180), "show_if": "@ch1_interlude_01_creepateria*"},
		{"who": "Ghoulia", "at": Vector2(2655, 1180), "show_if": "@ch1_interlude_01_creepateria*"},
		{"who": "Scarah", "at": Vector2(3350, 1180), "show_if": "@ch1_interlude_01_creepateria*"},
		{"who": "Heath", "at": Vector2(1000, 1450), "timeline": "ch1_day2_02", "again": "", "show_if": "@ch1_day2_02_creepateria|ch1.d2_sniadanie"},
		{"who": "Clawdeen", "at": Vector2(3100, 1720), "timeline": "ch1_day2_02", "again": "", "show_if": "@ch1_day2_02_creepateria|ch1.d2_sniadanie"},
		{"who": "Deuce", "at": Vector2(825, 1180), "timeline": "ch1_day2_02", "again": "", "show_if": "@ch1_day2_02_creepateria|ch1.d2_sniadanie"},
		{"who": "Cleo", "at": Vector2(2130, 1450), "timeline": "ch1_day2_02", "again": "", "show_if": "@ch1_day2_02_creepateria|ch1.d2_sniadanie"},
		{"who": "Rochelle", "at": Vector2(560, 1450), "timeline": "ch1_day2_02", "again": "", "show_if": "@ch1_day2_02_creepateria|ch1.d2_sniadanie"},
		{"who": "Clawd", "at": Vector2(1300, 1180), "timeline": "ch1_day2_02", "again": "", "show_if": "@ch1_day2_02_creepateria|ch1.d2_sniadanie"},
		{"who": "Abbey", "at": Vector2(2795, 1200), "timeline": "ch1_day2_02", "again": "", "show_if": "@ch1_day2_02_creepateria|ch1.d2_sniadanie"},
		{"who": "Draculaura", "at": Vector2(1400, 1450), "timeline": "ch1_day2_02", "again": "", "show_if": "@ch1_day2_02_creepateria|ch1.d2_sniadanie"},
		{"who": "Operetta", "at": Vector2(2450, 1700), "timeline": "ch1_day2_02", "again": "", "show_if": "@ch1_day2_02_creepateria|ch1.d2_sniadanie"},
		{"who": "Lagoona", "at": Vector2(1800, 1720), "timeline": "ch1_day2_02", "again": "", "show_if": "@ch1_day2_02_creepateria|ch1.d2_sniadanie"},
		{"who": "Jackson", "at": Vector2(1570, 1180), "timeline": "ch1_day2_02", "again": "", "show_if": "@ch1_day2_02_creepateria|ch1.d2_sniadanie"},
		{"who": "Toralei", "at": Vector2(3460, 1620), "timeline": "ch1_day2_02", "again": "", "show_if": "@ch1_day2_02_creepateria|ch1.d2_sniadanie"},
		{"who": "Ghoulia", "at": Vector2(2655, 1180), "timeline": "ch1_day2_02", "again": "", "show_if": "@ch1_day2_02_creepateria|ch1.d2_sniadanie"},
		{"who": "Scarah", "at": Vector2(3350, 1180), "timeline": "ch1_day2_02", "again": "", "show_if": "@ch1_day2_02_creepateria|ch1.d2_sniadanie"},
		{"who": "Ghoulia", "at": Vector2(1880, 2000), "show_if": "@ch1_day2_05_creepateria"},
		{"who": "Heath", "at": Vector2(1950, 1300), "show_if": "@ch1_day2_05_creepateria"},
		{"who": "Draculaura", "at": Vector2(2000, 1500), "show_if": "@ch1_day2_05_creepateria"},
		{"who": "Cleo", "at": Vector2(2850, 1550), "show_if": "@ch1_day2_05_creepateria"},
		{"who": "Clawd", "at": Vector2(1700, 1600), "show_if": "@ch1_day2_05_creepateria"},
		{"who": "Toralei", "at": Vector2(2450, 1650), "show_if": "@ch1_day2_05_creepateria"},
		{"who": "Clawdeen", "at": Vector2(2150, 1750), "show_if": "@ch1_day2_05_creepateria"},
		{"who": "Operetta", "at": Vector2(2750, 1800), "show_if": "@ch1_day2_05_creepateria"},
		{"who": "Lagoona", "at": Vector2(1500, 1800), "show_if": "@ch1_day2_05_creepateria"},
		{"who": "Abbey", "at": Vector2(2700, 1250), "show_if": "@ch1_day2_05_creepateria"},
	],
	"entrance": [
		{"who": "Cleo", "at": Vector2(2700, 1700), "show_if": "@ch1_scene_11a_entrance|@ch1_scene_11a_entrance_m"},
		{"who": "Monstromi", "at": Vector2(2150, 1960), "front": true, "show_if": "@ch1_scene_11a_entrance_m"},
		{"who": "Monstromi", "at": Vector2(2150, 1960), "front": true, "show_if": "@ch1_interlude_02_entrance_m"},
		{"who": "Clawd", "at": Vector2(2600, 1700), "show_if": "@ch1_interlude_02_entrance|@ch1_interlude_02_entrance_m|@ch1_interlude_02_entrance_b"},
		{"who": "Rochelle", "at": Vector2(1600, 1700), "show_if": "@ch1_interlude_02_entrance|@ch1_interlude_02_entrance_m|@ch1_interlude_02_entrance_b"},
		{"who": "Toralei", "at": Vector2(3000, 1760), "show_if": "@ch1_interlude_02_entrance|@ch1_interlude_02_entrance_m"},
		{"who": "Clawdeen", "at": Vector2(1250, 1760), "show_if": "@ch1_interlude_02_entrance|@ch1_interlude_02_entrance_m|@ch1_interlude_02_entrance_b"},
		{"who": "Operetta", "at": Vector2(3560, 1900), "show_if": "@ch1_interlude_02_entrance|@ch1_interlude_02_entrance_m|@ch1_interlude_02_entrance_b"},
		{"who": "Abbey", "at": Vector2(850, 1900), "show_if": "@ch1_interlude_02_entrance|@ch1_interlude_02_entrance_m|@ch1_interlude_02_entrance_b"},
		{"who": "Heath", "at": Vector2(3350, 1700), "show_if": "@ch1_interlude_02_entrance|@ch1_interlude_02_entrance_m|@ch1_interlude_02_entrance_b"},
		{"who": "Cleo", "at": Vector2(2700, 1700), "show_if": "@ch1_interlude_06a_entrance"},
		{"who": "Draculaura", "at": Vector2(2700, 1700), "show_if": "@ch1_movie_entrance"},
		{"who": "Heath", "at": Vector2(1400, 1700), "show_if": "@ch1_movie_entrance"},
		{"who": "Clawdeen", "at": Vector2(3050, 1800), "show_if": "@ch1_movie_entrance"},
		{"who": "Abbey", "at": Vector2(800, 1760), "show_if": "@ch1_movie_entrance"},
	],
	"dorms": [
		{"who": "Clawdeen", "scale": 1.12, "z": -5.0, "x": 1.2, "show_if": "@ch1_day2_03_dorms"},
		{"who": "Ghoulia", "scale": 1.12, "z": -5.6, "x": -1.2, "show_if": "@ch1_day2_03_dorms"},
		{"who": "Lagoona", "scale": 1.12, "z": -0.3, "x": 0.7, "show_if": "@ch1_day2_03_dorms_b"},
		{"who": "Draculaura", "scale": 1.12, "z": -0.5, "x": -0.7, "show_if": "@ch1_day2_03_dorms_b"},
		{"who": "Toralei", "scale": 1.12, "z": -5.0, "x": 1.2, "show_if": "@ch1_scene_21a_dorms"},
	],
	"biteology": [
		{"who": "Draculaura", "at": Vector2(2050, 1540), "show_if": "@ch1_day2_04_biteology"},
		{"who": "Lagoona", "at": Vector2(2450, 1500), "show_if": "@ch1_day2_04_biteology"},
	],
	"hall_north": [
	],
	"hall_south": [
		{"who": "Operetta", "scale": 1.12, "z": -6.0, "x": -1.3, "show_if": "@ch1_day2_04_hall_south"},
		{"who": "Lagoona", "scale": 1.12, "z": -8.6, "x": 1.5, "show_if": "@ch1_day2_04_hall_walk|@ch1_day2_04_hall_south"},
	],
	"aula": [
		{"who": "Operetta", "at": Vector2(2500, 2080), "scale": 0.6, "show_if": "@ch1_day2_05_aula"},
		{"who": "Scarah", "at": Vector2(2320, 1960), "scale": 0.6, "pose": "mind_read", "show_if": "@ch1_interlude_04_aula"},
		# Interlude 5 (próba): wszyscy w auli; mówiący (Operetta, Abbey, Cleo, Ghoulia) z przodu, reszta w głębi
		{"who": "Operetta", "at": Vector2(2500, 2080), "scale": 0.6, "show_if": "@ch1_interlude_05_aula"},
		{"who": "Abbey", "at": Vector2(1620, 2080), "scale": 0.6, "show_if": "@ch1_interlude_05_aula"},
		{"who": "Cleo", "at": Vector2(2140, 1950), "scale": 0.6, "show_if": "@ch1_interlude_05_aula"},
		{"who": "Ghoulia", "at": Vector2(1980, 1830), "scale": 0.6, "show_if": "@ch1_interlude_05_aula"},
		{"who": "Clawdeen", "at": Vector2(1820, 2190), "scale": 0.6, "show_if": "@ch1_interlude_05_aula"},
		{"who": "Scarah", "at": Vector2(2320, 2190), "scale": 0.6, "show_if": "@ch1_interlude_05_aula"},
		{"who": "Jackson", "at": Vector2(1960, 1600), "scale": 0.6, "show_if": "@ch1_interlude_05_aula"},
		{"who": "Rochelle", "at": Vector2(2660, 1545), "scale": 0.6, "show_if": "@ch1_interlude_05_aula"},
		{"who": "Draculaura", "at": Vector2(1180, 1560), "scale": 0.6, "show_if": "@ch1_interlude_05_aula"},
		{"who": "Toralei", "at": Vector2(2900, 1560), "scale": 0.6, "show_if": "@ch1_interlude_05_aula"},
		{"who": "Clawd", "at": Vector2(2870, 1690), "scale": 0.6, "show_if": "@ch1_interlude_05_aula"},
		{"who": "Deuce", "at": Vector2(2930, 1440), "scale": 0.6, "show_if": "@ch1_interlude_05_aula"},
		{"who": "Heath", "at": Vector2(1160, 1440), "scale": 0.6, "show_if": "@ch1_interlude_05_aula"},
		{"who": "Lagoona", "at": Vector2(1215, 1690), "scale": 0.6, "show_if": "@ch1_interlude_05_aula"},
	],
	"backstage": [
		{"who": "Operetta", "at": Vector2(1900, 1650), "show_if": "@ch1_day2_05_backstage"},
		{"who": "Lagoona", "at": Vector2(2450, 1700), "show_if": "@ch1_day2_05_backstage"},
		{"who": "Toralei", "at": Vector2(1400, 1800), "show_if": "@ch1_day2_05_backstage"},
		{"who": "Draculaura", "at": Vector2(2750, 1950), "show_if": "@ch1_day2_05_backstage"},
		{"who": "Abbey", "at": Vector2(2100, 2050), "show_if": "@ch1_day2_05_backstage"},
	],
	"hall_west": [
	],
	"projector_room": [
		{"who": "Toralei", "at": Vector2(1970, 1180), "show_if": "@ch1_movie_projector_room"},
		{"who": "Heath", "at": Vector2(2355, 1180), "show_if": "@ch1_movie_projector_room"},
		{"who": "Deuce", "at": Vector2(1590, 1180), "show_if": "@ch1_movie_projector_room"},
		{"who": "Clawd", "at": Vector2(1390, 1380), "show_if": "@ch1_movie_projector_room"},
		{"who": "Ghoulia", "at": Vector2(2200, 1380), "show_if": "@ch1_movie_projector_room"},
		{"who": "Abbey", "at": Vector2(1060, 1180), "show_if": "@ch1_movie_projector_room"},
		{"who": "Operetta", "at": Vector2(2690, 1180), "show_if": "@ch1_movie_projector_room"},
		{"who": "Jackson", "at": Vector2(1790, 1380), "show_if": "@ch1_movie_projector_room"},
	],
	"bathrooms": [
		{"who": "Clawdeen", "at": Vector2(1900, 1600), "show_if": "@ch1_02_bathrooms"},
		{"who": "Draculaura", "at": Vector2(1500, 1700), "show_if": "@ch1_02_bathrooms"},
	],
}


static func for_room(id: String) -> Array:
	return CAST.get(id, []) + SCENES.get(id, [])
