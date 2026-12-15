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

## Lista startowa. Gusta uczniów (kto co kocha / lubi / nie lubi / nienawidzi): game/data/gifts.gd.
static var LIST: Array = [
	["lace_parasol", "Lace Parasol", "A frilly black-and-pink parasol. Keeps the sun off pale skin, in style."],
	["heart_locket", "Heart Locket", "A pink heart-shaped locket with a tiny bat engraved on the lid."],
	["garlic_knots", "Garlic Knots", "Buttery, extra-garlicky bread knots. Smells amazing. To most monsters."],
	["raw_steak", "Raw Steak", "A thick, juicy cut wrapped in butcher paper. Big appetites only."],
	["fashion_sketchbook", "Fashion Sketchbook", "A sketchbook full of blank figures, waiting for the next fierce design."],
	["sewing_kit", "Sewing Kit", "Needles, thread and pins in a coffin-shaped tin. Stitches for every occasion."],
	["golden_scarab", "Golden Scarab Brooch", "A glittering scarab of real gold. Fit for royalty, or someone who thinks she is."],
	["linen_wraps", "Fresh Linen Wraps", "Soft, bleached linen bandages. Five thousand years of tradition, freshly ironed."],
	["hand_mirror", "Hand Mirror", "An ornate silver hand mirror. Not everyone sees something in it."],
	["surf_wax", "Surfboard Wax", "A bar of coconut-scented wax, so your board grips the waves."],
	["frog_plushie", "Frog Plushie", "A squishy green frog wearing a tiny crown. Ribbit."],
	["dried_fish", "Dried Fish Snack", "A crunchy bag of dried sardines. Cats go wild for these."],
	["dead_fast_comic", "Dead Fast Comic", "A rare first issue of the zombie superhero comic. Mint condition."],
	["bone_chess", "Bone Chess Set", "A chess set carved from... it's best not to ask."],
	["snow_globe", "Snow Globe", "A snowy mountain peak in a glass dome. Shake it for a blizzard."],
	["ice_pop", "Ice Pop", "A frozen blue raspberry ice pop. Melts fast in warm hands."],
	["hot_sauce", "Ghost Pepper Hot Sauce", "So spicy it's measured in screams. Handle with fireproof gloves."],
	["casketball", "Casketball", "A regulation casketball, still waiting for its first slam dunk."],
	["cool_shades", "Cool Shades", "Mirrored sunglasses. Look cool and keep your stare to yourself."],
	["monster_cookbook", "Monster Cookbook", "A hundred recipes for picky eaters with fangs, tentacles and claws."],
	["chemistry_set", "Chemistry Set", "Beakers, burners and bubbling flasks. Some assembly required."],
	["rockabilly_vinyl", "Rockabilly Vinyl", "A scratched old record full of twangy guitar and stomping bass."],
	["pop_cd", "Bubblegum Pop CD", "The catchiest, sweetest, most sugary pop hits of the year. On repeat."],
	["scaris_guide", "Scaris Travel Guide", "A guidebook to the City of Frights, full of gothic rooftops and cafes."],
	["pocket_rulebook", "Pocket Rulebook", "A tiny book of school rules, with plenty of room for footnotes."],
	["tartan_scarf", "Tartan Scarf", "A warm wool scarf in a green-and-black clan plaid."],
	["fluffy_earmuffs", "Fluffy Earmuffs", "Big, soft, fluffy earmuffs. The whole world goes quiet."],
	["yarn_ball", "Ball of Yarn", "A big ball of fluffy pink yarn. Very tempting to bat at."],
	["squeaky_bone", "Squeaky Bone Toy", "A rubber bone that squeaks. Made for dogs. Definitely not for werewolves."],
	["black_rose", "Black Rose", "A single velvety black rose. Romantic, and a little bit gloomy."],
]


static func find(id: String) -> Array:
	for p in LIST:
		if p[0] == id:
			return p
	return []


static func image(id: String) -> Texture2D:
	var path := IMAGE_DIR + id + ".png"
	return load(path) if ResourceLoader.exists(path) else null
