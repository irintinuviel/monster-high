## Pokoje zamknięte na danym etapie fabuły (drzwi w korytarzach, przejścia w pokojach 3D,
## schody i mapa). W trybie demo (GameState.demo) wszystko jest zawsze otwarte.
##
## Wpis:
##   if        kiedy reguła działa (składnia jak show_if: "a&!b")
##   allow     tylko te pokoje są wtedy otwarte (reszta zamknięta)  - albo -
##   rooms     te pokoje są wtedy zamknięte
##   timeline  co Frankie mówi przy zamkniętych drzwiach (pusta = zwykłe "door_locked")
## Pierwsza pasująca reguła wygrywa.

const LOCKS := [
	# ROZDZIAŁ 1, noc 1 (scena 8): po kolacji Frankie sama wraca do akademika, Cleo czeka pod drzwiami
	{"if": "ch1.n1_spacer", "timeline": "ch1_n1_locked",
		"allow": ["kitchen", "creepateria", "entrance", "hall_west", "hall_north", "hall_east",
			"hall_south", "dorms"]},
	# ROZDZIAŁ 1, po scenie 2: Frankie idzie sama z auli do swojego pokoju w akademiku
	{"if": "ch1.akademik", "timeline": "ch1_go_dorm_locked",
		"allow": ["aula", "hall_west", "hall_north", "hall_east", "hall_south", "dorms",
			"dorm_frankie"]},
	# ROZDZIAŁ 1, dzień 2 rano (scena 9): tylko korytarze, pokój Frankie i Creepateria
	{"if": "ch1.d2_rano", "timeline": "ch1_d2_locked",
		"allow": ["entrance", "hall_west", "hall_north", "hall_east", "hall_south", "dorms",
			"dorm_frankie", "creepateria"]},
	# PROLOG: przebudzenie w Biteology - najpierw rozmowa z Draculaurą
	{"if": "ch0.w_prologu&!ch0.wyjscie_z_klasy", "timeline": "pro_bite_door", "allow": ["biteology"]},
	# PROLOG: tylko parter; akademik, katakumby i piętra dopiero po ceremonii
	{"if": "ch0.w_prologu", "timeline": "pro_locked",
		"allow": ["entrance", "hall_west", "hall_north", "hall_east", "hall_south", "biteology",
			"aula", "backstage", "library", "projector_room", "creepateria", "kitchen", "toilets",
			"casketball_court", "locker_room", "pool", "bathrooms"]},
	# PROLOG po ceremonii (do nocy): sklep i katakumby dalej zamknięte
	{"if": "ch0.zebranie&!ch0.noc&ch0.w_prologu", "rooms": ["school_shop", "catacombs", "old_crypt", "concert_hall", "storage"]},
]


## Zawsze zamknięte (przed regułami LOCKS): piętro 2, strych i katakumby
## przez cały prolog i rozdział 1. Nie działają żadne schody. Zdjąć, gdy powstanie rozdział 2.
const HARD_LOCKS := [
	{"if": "", "timeline": "floors_locked",
		"rooms": ["hall_2f", "hall_2f_east", "hall_2f_north", "hall_2f_south", "art_class", "clawculus",
			"dead_languages", "egyptology", "greenhouse", "headmistress_office", "infirmary",
			"mad_science", "recreation_room", "teachers_lounge",
			"attic", "camera_room", "monstromi_spares",
			"catacombs", "old_crypt", "concert_hall", "storage", "trial_hall", "trial_foyer"]},
]


## Komentarze Frankie przy drzwiach pokoi (zamiast zwykłego "Locked").
## Wpis: if (jak wyżej), prefix (tylko drzwi do pokoi o takim początku id), timeline,
## a etykieta w niej = id pokoju za drzwiami (np. dorm_abbey).
const DOOR_NOTES := [
	{"if": "ch1.n1_spacer", "prefix": "dorm_", "timeline": "ch1_n1_doors"},
]
