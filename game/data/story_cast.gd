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
		{"who": "Rochelle", "z": -10.0, "x": -1.3, "timeline": "ch1_d2_rochelle", "show_if": "ch1.d2_rano"},
		# ROZDZIAŁ 1, noc 1: Rochelle na patrolu
		{"who": "Rochelle", "z": -6.0, "x": -1.3, "timeline": "ch1_n1_rochelle", "show_if": "ch1.n1_spacer"},
		{"who": "Toralei", "scale": 1.12, "z": -10.8, "x": 1.4, "timeline": "ch1_d2_rochelle", "show_if": "ch1.d2_rano"},
		# dzień 2, Free Time: Draculaura i Clawdeen przy szafkach, chipsy
		{"who": "Draculaura", "z": -12.0, "x": 1.5, "show_if": "ch1.ft2"},
		{"who": "Clawdeen", "z": -13.2, "x": 1.5, "show_if": "ch1.ft2"},
	],
	"hall_west": [
		# ROZDZIAŁ 1, noc 1: Toralei "nie czeka" na korytarzu
		{"who": "Toralei", "scale": 1.12, "z": -20.0, "x": 1.4, "timeline": "ch1_n1_toralei", "show_if": "ch1.n1_spacer"},
	],
	"hall_north": [
		{"who": "Jackson", "scale": 1.12, "z": -11.0, "x": -1.2, "timeline": "pro_jackson", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},   # 1.80 m * 1.12 = 2.0 m, wyższy od Frankie
		{"who": "Jackson", "scale": 1.12, "z": -11.0, "x": -1.2, "show_if": "ch1.ft1"},
		# dzień 2 rano: Lagoona przy drzwiach do szatni / basenu
		{"who": "Lagoona", "z": -19.5, "x": -1.3, "timeline": "ch1_d2_lagoona", "show_if": "ch1.d2_rano"},
		# dzień 2, Free Time: Lagoona sama przy drzwiach do basenu
		{"who": "Lagoona", "z": -19.5, "x": -1.3, "show_if": "ch1.ft2"},
	],
	"casketball_court": [
		{"who": "Draculaura", "at": Vector2(2060, 1520), "scale": 0.75, "timeline": "res://dialogs/prolog/meet/pro_dra_corridor.dtl", "again": "", "show_if": "ch0.wyjscie_z_klasy&!ch0.zebranie"},   # idzie z Frankie
		{"who": "Clawd", "scale": 0.75, "at": Vector2(1700, 1460), "timeline": "pro_clawd", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
		{"who": "Clawdeen", "scale": 0.75, "at": Vector2(2420, 1440), "timeline": "pro_clawdeen", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
		{"who": "Clawd", "scale": 0.75, "at": Vector2(1700, 1460), "show_if": "ch1.ft1&!ch1.ft2"},
	],
	"pool": [
		{"who": "Draculaura", "at": Vector2(1900, 1560), "timeline": "res://dialogs/prolog/meet/pro_dra_corridor.dtl", "again": "", "show_if": "ch0.wyjscie_z_klasy&!ch0.zebranie"},   # idzie z Frankie
		{"who": "Lagoona", "at": Vector2(1420, 1520), "timeline": "pro_lagoona", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
	],
	"creepateria": [
		{"who": "Draculaura", "at": Vector2(2660, 1320), "timeline": "res://dialogs/prolog/meet/pro_dra_corridor.dtl", "again": "", "show_if": "ch0.wyjscie_z_klasy&!ch0.zebranie"},   # idzie z Frankie, tuż obok Abbey
		{"who": "Abbey", "at": Vector2(2380, 1290), "timeline": "pro_abbey", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
		{"who": "Heath", "at": Vector2(1960, 1470), "timeline": "pro_heath", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
		{"who": "Heath", "at": Vector2(1960, 1470), "show_if": "ch1.ft1"},
	],
	"kitchen": [
		{"who": "Draculaura", "at": Vector2(1450, 1640), "timeline": "res://dialogs/prolog/meet/pro_dra_corridor.dtl", "again": "", "show_if": "ch0.wyjscie_z_klasy&!ch0.zebranie"},   # idzie z Frankie, obok Deuce'a
		{"who": "Deuce", "at": Vector2(1230, 1700), "timeline": "pro_deuce", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
		{"who": "Deuce", "at": Vector2(1230, 1700), "show_if": "ch1.ft1&!ch1.n1_spacer"},
		# ROZDZIAŁ 1, noc 1: Deuce zostaje przy garach
		{"who": "Deuce", "at": Vector2(1230, 1700), "timeline": "ch1_n1_deuce", "again": "", "show_if": "ch1.n1_spacer"},
		# dzień 2, Free Time: Clawd nosi rzeczy jedną ręką, Rochelle pilnuje drzwi do kuchni
		{"who": "Clawd", "at": Vector2(2300, 1700), "show_if": "ch1.ft2"},
		{"who": "Rochelle", "at": Vector2(3300, 1750), "show_if": "ch1.ft2"},
	],
	"library": [
		{"who": "Draculaura", "at": Vector2(2250, 1800), "timeline": "res://dialogs/prolog/meet/pro_dra_corridor.dtl", "again": "", "show_if": "ch0.wyjscie_z_klasy&!ch0.zebranie"},   # idzie z Frankie
		{"who": "Ghoulia", "at": Vector2(2720, 1760), "timeline": "pro_ghoulia", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
		{"who": "Scarah", "at": Vector2(3220, 1700), "timeline": "pro_scarah", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
		{"who": "Ghoulia", "at": Vector2(2720, 1760), "show_if": "ch1.ft1"},
		{"who": "Scarah", "at": Vector2(3220, 1700), "show_if": "ch1.ft1"},
	],
	"projector_room": [
		{"who": "Draculaura", "at": Vector2(2600, 1330), "timeline": "res://dialogs/prolog/meet/pro_dra_corridor.dtl", "again": "", "show_if": "ch0.wyjscie_z_klasy&!ch0.zebranie"},   # idzie z Frankie
		{"who": "Cleo", "at": Vector2(2060, 1240), "timeline": "pro_cleo", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
		{"who": "Cleo", "at": Vector2(2060, 1240), "show_if": "ch1.ft1"},
	],
	"aula": [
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
		{"who": "Draculaura", "at": Vector2(2380, 1600), "timeline": "res://dialogs/prolog/meet/pro_dra_corridor.dtl", "again": "", "show_if": "ch0.wyjscie_z_klasy&!ch0.zebranie"},   # idzie z Frankie
		{"who": "Rochelle", "at": Vector2(2880, 1660), "timeline": "pro_rochelle", "again": "", "show_if": "ch0.w_prologu&ch0.wyjscie_z_klasy&!ch0.zebranie"},
		{"who": "Rochelle", "at": Vector2(2880, 1660), "show_if": "ch1.ft1&!ch1.ft2"},
	],
	# ---------- ROZDZIAŁ 1, Free Time dnia 1 (scenariusz: domyślne miejsca) ----------
	"dorms": [
		{"who": "Draculaura", "z": -6.0, "x": -1.4, "show_if": "ch1.ft1&!ch1.ft2"},
		{"who": "Clawdeen", "z": -8.5, "x": 1.4, "show_if": "ch1.ft1&!ch1.ft2"},
		{"who": "Toralei", "scale": 1.12, "z": -11.0, "x": -1.0, "show_if": "ch1.ft1"},
		# ROZDZIAŁ 1, dzień 2 rano (scena 9): rozmowy opcjonalne
		{"who": "Jackson", "scale": 1.12, "z": -7.0, "x": 1.3, "timeline": "ch1_d2_jackson", "show_if": "ch1.d2_rano"},
		# ROZDZIAŁ 1, noc 1 (scena 8): Cleo w drzwiach swojego pokoju (5), czeka na wszystkich
		{"who": "Cleo", "z": -7.2, "x": 1.2, "timeline": "ch1_night_01", "again": "", "show_if": "ch1.n1_spacer"},
	],
	"locker_room": [
		{"who": "Lagoona", "at": Vector2(2700, 1900), "show_if": "ch1.ft1&!ch1.ft2"},
		{"who": "Abbey", "at": Vector2(1500, 1950), "show_if": "ch1.ft1"},
	],
	"backstage": [
		{"who": "Operetta", "at": Vector2(1900, 1700), "show_if": "ch1.ft1"},
	],
}

## Wzrost postaci w metrach (razem z włosami, uszami i obcasami).
const HEIGHTS := {
	"Abbey": 1.86, "Clawd": 1.92, "Clawdeen": 1.80, "Cleo": 1.74, "Deuce": 1.86,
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
	var src := load(path) as Texture2D
	if src == null:
		return null
	var img := src.get_image()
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
	sub.resize(maxi(w, 1), maxi(h, 1), Image.INTERPOLATE_LANCZOS)
	var canvas := Image.create(STAGE_W, STAGE_H, false, Image.FORMAT_RGBA8)
	canvas.blit_rect(sub, Rect2i(Vector2i.ZERO, sub.get_size()), Vector2i((STAGE_W - w) / 2, STAGE_H - h))
	var tex := ImageTexture.create_from_image(canvas)
	_stage_cache[path] = tex
	return tex


## Sprite postaci do stania w pokoju.
static func texture(who: String) -> Texture2D:
	var code: String = CODES.get(who, "")
	return load("res://art/sprites/%s/%s_00_neutral.png" % [code, code]) as Texture2D


## Prostokąt samej postaci w teksturze (bez przezroczystych brzegów).
static func figure_rect(tex: Texture2D) -> Rect2i:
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
		{"who": "Abbey", "at": Vector2(2000, 1750), "show_if": "@ch1_daily_02_locker_room"},
		{"who": "Heath", "at": Vector2(2900, 1650), "show_if": "@ch1_daily_02_locker_room"},
		{"who": "Lagoona", "at": Vector2(2300, 1900), "show_if": "@ch1_daily_02_locker_room"},
		{"who": "Scarah", "at": Vector2(1700, 1950), "show_if": "@ch1_daily_02_locker_room"},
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
		{"who": "Toralei", "at": Vector2(2800, 1130), "show_if": "@ch1_interlude_01_creepateria*"},
		{"who": "Heath", "at": Vector2(1150, 1400), "show_if": "@ch1_interlude_01_creepateria*"},
		{"who": "Draculaura", "at": Vector2(1700, 1540), "show_if": "@ch1_interlude_01_creepateria*"},
		{"who": "Clawdeen", "at": Vector2(3000, 1700), "show_if": "@ch1_interlude_01_creepateria*"},
		{"who": "Rochelle", "at": Vector2(780, 1440), "show_if": "@ch1_interlude_01_creepateria_knock"},
		{"who": "Cleo", "at": Vector2(2250, 1450), "show_if": "@ch1_interlude_01_creepateria*"},
		{"who": "Lagoona", "at": Vector2(1950, 1720), "show_if": "@ch1_interlude_01_creepateria*"},
		{"who": "Operetta", "at": Vector2(2600, 1650), "show_if": "@ch1_interlude_01_creepateria*"},
		{"who": "Abbey", "at": Vector2(3400, 1700), "show_if": "@ch1_interlude_01_creepateria*"},
		{"who": "Clawd", "at": Vector2(1450, 1330), "show_if": "@ch1_interlude_01_creepateria*"},
		{"who": "Heath", "at": Vector2(2300, 1400), "show_if": "@ch1_day2_02_creepateria"},
		{"who": "Clawdeen", "at": Vector2(2600, 1350), "show_if": "@ch1_day2_02_creepateria"},
		{"who": "Deuce", "at": Vector2(2000, 1500), "show_if": "@ch1_day2_02_creepateria"},
		{"who": "Cleo", "at": Vector2(2850, 1550), "show_if": "@ch1_day2_02_creepateria"},
		{"who": "Rochelle", "at": Vector2(1700, 1600), "show_if": "@ch1_day2_02_creepateria"},
		{"who": "Clawd", "at": Vector2(2450, 1650), "show_if": "@ch1_day2_02_creepateria"},
		{"who": "Abbey", "at": Vector2(2150, 1750), "show_if": "@ch1_day2_02_creepateria"},
		{"who": "Draculaura", "at": Vector2(2750, 1800), "show_if": "@ch1_day2_02_creepateria"},
		{"who": "Operetta", "at": Vector2(1500, 1800), "show_if": "@ch1_day2_02_creepateria"},
		{"who": "Lagoona", "at": Vector2(2200, 1200), "show_if": "@ch1_day2_02_creepateria"},
		{"who": "Jackson", "at": Vector2(2500, 1150), "show_if": "@ch1_day2_02_creepateria"},
		{"who": "Toralei", "at": Vector2(1850, 1900), "show_if": "@ch1_day2_02_creepateria"},
		{"who": "Ghoulia", "at": Vector2(2700, 1150), "show_if": "@ch1_day2_02_creepateria"},
		{"who": "Scarah", "at": Vector2(1300, 1500), "show_if": "@ch1_day2_02_creepateria"},
		{"who": "Ghoulia", "at": Vector2(2300, 1400), "show_if": "@ch1_day2_05_creepateria"},
		{"who": "Heath", "at": Vector2(2600, 1350), "show_if": "@ch1_day2_05_creepateria"},
		{"who": "Draculaura", "at": Vector2(2000, 1500), "show_if": "@ch1_day2_05_creepateria"},
		{"who": "Cleo", "at": Vector2(2850, 1550), "show_if": "@ch1_day2_05_creepateria"},
		{"who": "Clawd", "at": Vector2(1700, 1600), "show_if": "@ch1_day2_05_creepateria"},
		{"who": "Toralei", "at": Vector2(2450, 1650), "show_if": "@ch1_day2_05_creepateria"},
		{"who": "Clawdeen", "at": Vector2(2150, 1750), "show_if": "@ch1_day2_05_creepateria"},
		{"who": "Operetta", "at": Vector2(2750, 1800), "show_if": "@ch1_day2_05_creepateria"},
		{"who": "Lagoona", "at": Vector2(1500, 1800), "show_if": "@ch1_day2_05_creepateria"},
		{"who": "Abbey", "at": Vector2(2200, 1200), "show_if": "@ch1_day2_05_creepateria"},
		{"who": "Scarah", "at": Vector2(2300, 1400), "show_if": "@ch1_interlude_04_creepateria"},
	],
	"entrance": [
		{"who": "Cleo", "at": Vector2(2700, 1700), "show_if": "@ch1_day2_02_entrance"},
		{"who": "Clawd", "at": Vector2(2700, 1700), "show_if": "@ch1_interlude_02_entrance"},
		{"who": "Rochelle", "at": Vector2(1400, 1700), "show_if": "@ch1_interlude_02_entrance"},
		{"who": "Toralei", "at": Vector2(3050, 1800), "show_if": "@ch1_interlude_02_entrance"},
		{"who": "Clawdeen", "at": Vector2(1100, 1800), "show_if": "@ch1_interlude_02_entrance"},
		{"who": "Cleo", "at": Vector2(2850, 2000), "show_if": "@ch1_interlude_02_entrance"},
		{"who": "Abbey", "at": Vector2(1250, 2000), "show_if": "@ch1_interlude_02_entrance"},
		{"who": "Heath", "at": Vector2(3300, 1650), "show_if": "@ch1_interlude_02_entrance"},
		{"who": "Cleo", "at": Vector2(2700, 1700), "show_if": "@ch1_interlude_06a_entrance"},
		{"who": "Draculaura", "at": Vector2(2700, 1700), "show_if": "@ch1_movie_entrance"},
		{"who": "Heath", "at": Vector2(1400, 1700), "show_if": "@ch1_movie_entrance"},
		{"who": "Clawdeen", "at": Vector2(3050, 1800), "show_if": "@ch1_movie_entrance"},
		{"who": "Abbey", "at": Vector2(1100, 1800), "show_if": "@ch1_movie_entrance"},
	],
	"dorms": [
		{"who": "Clawdeen", "z": -5.0, "x": 1.2, "show_if": "@ch1_day2_03_dorms"},
		{"who": "Ghoulia", "z": -5.6, "x": -1.2, "show_if": "@ch1_day2_03_dorms"},
		{"who": "Toralei", "scale": 1.12, "z": -5.0, "x": 1.2, "show_if": "@ch1_scene_21a_dorms"},
	],
	"biteology": [
		{"who": "Draculaura", "at": Vector2(2050, 1540), "show_if": "@ch1_day2_04_biteology"},
		{"who": "Lagoona", "at": Vector2(2450, 1500), "show_if": "@ch1_day2_04_biteology"},
	],
	"hall_north": [
		{"who": "Lagoona", "z": -5.0, "x": 1.2, "show_if": "@ch1_day2_04_hall_north"},
	],
	"hall_south": [
		{"who": "Operetta", "z": -5.0, "x": -1.2, "show_if": "@ch1_day2_04_hall_south"},
		{"who": "Lagoona", "z": -5.6, "x": 1.2, "show_if": "@ch1_day2_04_hall_south"},
	],
	"aula": [
		{"who": "Operetta", "at": Vector2(2500, 2080), "scale": 0.6, "show_if": "@ch1_day2_05_aula"},
		{"who": "Operetta", "at": Vector2(2500, 2080), "scale": 0.6, "show_if": "@ch1_interlude_05_aula"},
		{"who": "Abbey", "at": Vector2(2660, 1545), "scale": 0.6, "show_if": "@ch1_interlude_05_aula"},
		{"who": "Cleo", "at": Vector2(2140, 1950), "scale": 0.6, "show_if": "@ch1_interlude_05_aula"},
	],
	"backstage": [
		{"who": "Operetta", "at": Vector2(1900, 1650), "show_if": "@ch1_day2_05_backstage"},
		{"who": "Lagoona", "at": Vector2(2450, 1700), "show_if": "@ch1_day2_05_backstage"},
		{"who": "Toralei", "at": Vector2(1400, 1800), "show_if": "@ch1_day2_05_backstage"},
		{"who": "Draculaura", "at": Vector2(2750, 1950), "show_if": "@ch1_day2_05_backstage"},
		{"who": "Abbey", "at": Vector2(2100, 2050), "show_if": "@ch1_day2_05_backstage"},
	],
	"hall_west": [
		{"who": "Draculaura", "z": -5.0, "x": 1.2, "show_if": "@ch1_interlude_03_hall_west"},
		{"who": "Clawd", "z": -5.6, "x": -1.2, "show_if": "@ch1_interlude_03_hall_west"},
	],
	"projector_room": [
		{"who": "Toralei", "at": Vector2(2060, 1240), "show_if": "@ch1_movie_projector_room"},
		{"who": "Heath", "at": Vector2(2400, 1200), "show_if": "@ch1_movie_projector_room"},
		{"who": "Deuce", "at": Vector2(1700, 1200), "show_if": "@ch1_movie_projector_room"},
		{"who": "Clawd", "at": Vector2(1950, 1500), "show_if": "@ch1_movie_projector_room"},
		{"who": "Ghoulia", "at": Vector2(2250, 1650), "show_if": "@ch1_movie_projector_room"},
		{"who": "Abbey", "at": Vector2(1300, 1200), "show_if": "@ch1_movie_projector_room"},
		{"who": "Operetta", "at": Vector2(2650, 1150), "show_if": "@ch1_movie_projector_room"},
		{"who": "Jackson", "at": Vector2(1850, 1800), "show_if": "@ch1_movie_projector_room"},
	],
	"bathrooms": [
		{"who": "Clawdeen", "at": Vector2(1900, 1600), "show_if": "@ch1_02_bathrooms"},
		{"who": "Draculaura", "at": Vector2(1500, 1700), "show_if": "@ch1_02_bathrooms"},
	],
}


static func for_room(id: String) -> Array:
	return CAST.get(id, []) + SCENES.get(id, [])
