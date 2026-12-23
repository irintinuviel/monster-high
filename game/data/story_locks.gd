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
	# PROLOG: przebudzenie w Biteology - najpierw rozmowa z Draculaurą
	{"if": "ch0.w_prologu&!ch0.wyjscie_z_klasy", "timeline": "pro_bite_door", "allow": ["biteology"]},
	# PROLOG: tylko parter; akademik, katakumby i piętra dopiero po ceremonii
	{"if": "ch0.w_prologu", "timeline": "pro_locked",
		"allow": ["entrance", "hall_west", "hall_north", "hall_east", "hall_south", "biteology",
			"aula", "backstage", "library", "projector_room", "creepateria", "kitchen", "toilets",
			"casketball_court", "locker_room", "pool", "bathrooms"]},
	# PROLOG po ceremonii (do nocy): sklep i katakumby dalej zamknięte
	{"if": "ch0.zebranie&!ch0.noc", "rooms": ["school_shop", "catacombs", "old_crypt", "concert_hall", "storage"]},
]
