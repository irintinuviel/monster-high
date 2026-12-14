## Prezenty (aplikacja Presents w iCoffinie). Dopisuj tutaj, po jednym w linii:
##
##   ["id", "Name in the menu", "Description shown on the right."],
##
## Kolejność na liście = numer w menu (001, 002...). Obrazek: art/presents/<id>.png
## (najlepiej kwadrat z przezroczystym tłem, np. 512x512); bez pliku widać ikonę prezentu.
##
## Danie prezentu graczowi w osi czasu:   [signal arg="present <id>"]     (jedna sztuka)
##                                        [signal arg="present <id> 3"]   (trzy)
##                                        [signal arg="present <id> -1"]  (zabranie jednej)
## Liczba posiadanych sztuk zapisuje się razem z grą (GameState.presents).

## Ile pozycji ma lista. Numery bez wpisu poniżej pokazują się jako "???".
const SLOTS := 90
const IMAGE_DIR := "res://art/presents/"

static var LIST: Array = [
	# ["purple_lipstick", "Purple Lipstick", "Never fades, never smudges, never asks questions."],
]


static func find(id: String) -> Array:
	for p in LIST:
		if p[0] == id:
			return p
	return []


static func image(id: String) -> Texture2D:
	var path := IMAGE_DIR + id + ".png"
	return load(path) if ResourceLoader.exists(path) else null
