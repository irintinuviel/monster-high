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
	],
	"hall_north": [
		{"who": "Jackson", "scale": 1.12, "z": -11.0, "x": -1.2, "timeline": "pro_jackson", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},   # 1.80 m * 1.12 = 2.0 m, wyższy od Frankie
	],
	"casketball_court": [
		{"who": "Clawd", "scale": 0.75, "at": Vector2(1700, 1460), "timeline": "pro_clawd", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
		{"who": "Clawdeen", "scale": 0.75, "at": Vector2(2420, 1440), "timeline": "pro_clawdeen", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
	],
	"pool": [
		{"who": "Lagoona", "at": Vector2(1420, 1520), "timeline": "pro_lagoona", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
	],
	"creepateria": [
		{"who": "Abbey", "at": Vector2(2380, 1290), "timeline": "pro_abbey", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
		{"who": "Heath", "at": Vector2(1960, 1430), "timeline": "pro_heath", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
	],
	"kitchen": [
		{"who": "Deuce", "at": Vector2(1230, 1700), "timeline": "pro_deuce", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
	],
	"library": [
		{"who": "Ghoulia", "at": Vector2(2720, 1760), "timeline": "pro_ghoulia", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
		{"who": "Scarah", "at": Vector2(3220, 1700), "timeline": "pro_scarah", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
	],
	"projector_room": [
		{"who": "Cleo", "at": Vector2(2060, 1240), "timeline": "pro_cleo", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
	],
	"aula": [
		{"who": "Operetta", "at": Vector2(2064, 1800), "scale": 0.6, "timeline": "pro_operetta", "again": "", "show_if": "ch0.w_prologu&!ch0.zebranie"},
	],
	"entrance": [
		{"who": "Rochelle", "at": Vector2(2880, 1660), "timeline": "pro_rochelle", "again": "", "show_if": "ch0.w_prologu&ch0.wyjscie_z_klasy&!ch0.zebranie"},
	],
}

## Wzrost postaci w metrach (razem z włosami, uszami i obcasami).
const HEIGHTS := {
	"Abbey": 1.86, "Clawd": 1.92, "Clawdeen": 1.80, "Cleo": 1.74, "Deuce": 1.86,
	"Draculaura": 1.62, "Frankie": 1.78, "Ghoulia": 1.66, "Heath": 1.82, "Holt": 1.84,
	"Jackson": 1.80, "Lagoona": 1.70, "Operetta": 1.74, "Rochelle": 1.60, "Scarah": 1.72,
	"Spectra": 1.72, "Toralei": 1.72,
}

const CODES := {"Abbey": "ABB", "Clawd": "CWD", "Clawdeen": "CLD", "Cleo": "CLE", "Deuce": "DEU",
		"Draculaura": "DRA", "Frankie": "FRA", "Ghoulia": "GHO", "Heath": "HEA", "Holt": "HOL",
		"Jackson": "JAC", "Lagoona": "LAG", "Operetta": "OPE", "Rochelle": "ROC", "Scarah": "SCA",
		"Spectra": "SPE", "Toralei": "TOR"}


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
