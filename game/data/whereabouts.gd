extends RefCounted
## WHO STOOD WHERE?: spokojna łamigłówka na rozprawie (jak Murdoku). Ekran: game/ui/whereabouts.gd.
## Start w osi czasu Dialogic:  [signal arg="where <id>"]   Dialog czeka, aż plansza będzie ułożona.
##
## Na rzucie miejsca z góry gracz ustawia skulette uczniów. Zasady: w każdym rzędzie i w każdej kolumnie
## stoi dokładnie jedna osoba; nie można stać na meblach (OBJECTS niżej). Wskazówki z zeznań leżą z boku.
## Zegar liczy czas na całą planszę. Zła plansza przy "Confirm": ktoś zwraca uwagę, Frankie traci kawałek serca,
## a jedna źle postawiona osoba wraca na tackę.
##
## Pola planszy:
##   "title"      podpis pod tytułem (kiedy to było)
##   "time"       sekundy na całą planszę (domyślnie 300); koniec czasu liczy się jak pomyłka
##   "regions"    rzędy planszy, każda litera to jedno pomieszczenie
##   "rooms"      litera -> {"name": nazwa, "floor": rodzaj podłogi: tiles | wood | checker | argyle | carpet}
##   "objects"    [[rząd, kolumna, rodzaj]]; rodzaje i to, czy można na nich stać: OBJECTS niżej
##   "people"     kto stoi na planszy; "?" = nieznana osoba (ciemna skulette ze znakiem zapytania)
##   "clues"      wskazówki: {"who": czyja skulette, "text": treść, "rule": [...]}; rule (opcjonalnie)
##                pozwala zaznaczyć spełnioną wskazówkę różowym szwem:
##                  ["on", kto, rodzaj]          stoi na tym obiekcie
##                  ["in", kto, litera]           stoi w tym pomieszczeniu
##                  ["beside", kto, rodzaj]       stoi obok obiektu (także po skosie)
##                  ["in_beside", kto, litera, rodzaj]
##   "solution"   kto -> [rząd, kolumna]
##   "wrong_who"  kto zwraca uwagę przy złej planszy (domyślnie Ghoulia); "wrong" = co mówi
##   "reveal"     [rząd, kolumna, podpis]: pole pokazane na koniec (np. kratka wentylacji)

## Rodzaj obiektu -> {"stand": czy można na nim stać, "name": podpis w dymku}
const OBJECTS := {
	"vent": {"stand": true, "name": "Vent grate"},
	"basin": {"stand": true, "name": "Drained pool"},
	"post": {"stand": false, "name": "Post #4"},
	"lockers": {"stand": false, "name": "Coffin lockers"},
	"bench": {"stand": true, "name": "Bench"},
	"pooldoor": {"stand": true, "name": "Pool door"},
	"stove": {"stand": false, "name": "Stove"},
	"fridge": {"stand": false, "name": "Fridge"},
	"counter": {"stand": false, "name": "Counter"},
	"table": {"stand": false, "name": "Table"},
	"doors": {"stand": true, "name": "Main doors"},
}

const BOARDS := {
	# rozdział 1 (łatwa, 5x5, pięć osób): gdzie kto był, kiedy zginęła Lagoona; jedyne wolne miejsce to kratka wentylacji
	"ch1_pool": {
		"title": "The night Lagoona died, around 2 AM",
		"time": 300,
		"regions": ["PPPLL", "PPPLL", "HHHHH", "KKKKE", "KKKKE"],
		"rooms": {
			"P": {"name": "Pool", "floor": "tiles"},
			"L": {"name": "Locker Room", "floor": "carpet"},
			"H": {"name": "Hallway", "floor": "wood"},
			"K": {"name": "Kitchen", "floor": "checker"},
			"E": {"name": "Entrance", "floor": "argyle"},
		},
		"objects": [[0, 0, "vent"], [0, 2, "post"], [1, 1, "basin"], [1, 2, "basin"],
				[0, 3, "lockers"], [0, 4, "lockers"], [1, 3, "bench"], [1, 4, "bench"],
				[2, 1, "pooldoor"], [3, 0, "table"], [4, 0, "counter"], [4, 1, "counter"], [4, 2, "fridge"],
				[4, 3, "stove"], [4, 4, "doors"]],
		"people": ["Abbey", "Lagoona", "Heath", "Spectra", "?"],
		"clues": [
			{"who": "Abbey", "text": "I stood guard right in front of the pool door. Nobody got past me.",
				"rule": ["on", "Abbey", "pooldoor"]},
			{"who": "Lagoona", "text": "Report: Lagoona was down in the drained pool, visiting her frogs.",
				"rule": ["on", "Lagoona", "basin"]},
			{"who": "Heath", "text": "I was in the kitchen, right by the stove. Midnight snack, okay?",
				"rule": ["in_beside", "Heath", "K", "stove"]},
			{"who": "Spectra", "text": "I was floating at the main doors. You see everything from there~",
				"rule": ["on", "Spectra", "doors"]},
			{"who": "?", "text": "Someone else was there that night too... but where?"},
		],
		"solution": {"Abbey": [2, 1], "Lagoona": [1, 2], "Heath": [3, 3], "Spectra": [4, 4], "?": [0, 0]},
		"wrong_who": "Ghoulia",
		"wrong": "Something doesn't add up, Frankie. Check who's standing where again.",
		"reveal": [0, 0, "THE VENT!"],
	},
}
