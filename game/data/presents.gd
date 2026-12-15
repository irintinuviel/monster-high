## Prezenty (aplikacja Presents w iCoffinie).
## ŹRÓDŁO: scenariusze/PREZENTY.md - edytuj tamten plik i uruchom  python tools/presents_sync.py
## (przepisuje listę poniżej i gusta w gifts.gd; ręczne zmiany tutaj zostaną nadpisane).
##
##   ["id", "Name in the menu", "Description shown on the right."],
##   ["id", "Name", "Description", 2],   <- prezent specjalny z końca rozdziału 2 (nie wypada z automatu)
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

## Lista. Gusta uczniów (kto co kocha / lubi / nie lubi / nienawidzi): game/data/gifts.gd.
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
	["coffin_bento", "Coffin Bento Box", "A lunchbox shaped like a little coffin, packed with rice, veggies and one very surprised sausage."],
	["bat_plushie", "Bat Plushie", "A pink velvet bat with felt fangs and floppy wings. Squeeze it and it squeaks 'Fangs!'"],
	["vegan_cupcakes", "Vegan Scream Cupcakes", "Six frosted cupcakes, no eggs, no butter, no blood. Sprinkles shaped like tiny hearts."],
	["sunscreen", "SPF 1000 Sunscreen", "The strongest sunblock money can buy. Smells like coconut and survival."],
	["flea_shampoo", "Flea Shampoo", "Medicated shampoo for pets with itchy fur. An insult in a bottle, depending on who you give it to."],
	["designer_clawbag", "Designer Clawbag", "A limited-edition handbag with claw-mark stitching and a fur trim. Totally fierce."],
	["fur_dryer", "Fur Dryer 3000", "A turbo hair dryer with a diffuser for thick manes. Three heat settings: warm, hot, howling."],
	["claw_polish", "Claw Polish Set", "Twelve shades of nail polish, from Midnight Plum to Full Moon Silver. Chip-proof."],
	["sphinx_figurine", "Sphinx Figurine", "A small sandstone sphinx. It looks like it knows a riddle you can't answer."],
	["desert_sand", "Jar of Desert Sand", "A glass jar of fine golden sand from the dunes. Gets absolutely everywhere."],
	["jeweled_tiara", "Jeweled Tiara", "A golden tiara set with lapis and turquoise. Only for the most royal of heads."],
	["snake_shampoo", "Scale-Shine Shampoo", "Shampoo for hair that hisses back. Leaves scales glossy and snakes in a good mood."],
	["chef_apron", "Chef's Apron", "A black apron with 'Kiss the Cook (if you dare)' printed in green."],
	["feeder_mice", "Box of Feeder Mice", "A small box of frozen mice. A treat for snakes, a horror for nearly everyone else."],
	["brain_muffins", "Brain Muffins", "Pink, squishy, strawberry-filled muffins shaped like brains. Food for thought."],
	["owl_quill", "Owl Feather Quill", "A writing quill made from a soft grey owl feather, with a silver nib."],
	["graphing_calculator", "Graphing Calculator", "The newest model, with 3D plotting and a coffin-black case. Nerd royalty."],
	["box_of_matches", "Box of Matches", "A big box of long kitchen matches. One strike and things get interesting."],
	["firecrackers", "Firecrackers", "A string of red firecrackers. Loud, bright, and definitely against the school rules."],
	["water_pistol", "Water Pistol", "A neon green water blaster with a huge tank. Summer in your hands."],
	["argyle_bow_tie", "Argyle Bow Tie", "A neat bow tie in a brown-and-teal argyle pattern. Smart, sensible, slightly dorky."],
	["noise_headphones", "Noise-Cancelling Headphones", "Big padded headphones that block out every sound. Perfect for studying. Or for keeping things calm."],
	["drumsticks", "Drumsticks", "A pair of hickory drumsticks with scorch marks on the tips. Someone played hard."],
	["seaweed_salad", "Seaweed Salad", "Fresh, salty, crunchy seaweed with sesame seeds. Tastes like the ocean."],
	["singing_seashell", "Singing Seashell", "A pearly conch. Hold it to your ear and you'll hear the waves... and someone humming."],
	["coral_bracelet", "Coral Bracelet", "A bracelet of sea glass and coral-colored beads, made from washed-up treasures."],
	["vintage_microphone", "Vintage Microphone", "A chrome microphone straight out of the fifties. Needs a big voice."],
	["porcelain_mask", "Porcelain Half Mask", "A delicate white half mask with gold trim, made for the opera."],
	["sheet_music", "Sheet Music", "A thick stack of handwritten sheet music. Some of the notes are dramatically underlined."],
	["stone_polish", "Granite Polish", "Premium polish for stone surfaces. Keeps granite glossy and chip-free."],
	["eekffel_model", "Eek-ffel Tower Model", "A metal model of Scaris's most famous landmark, complete with tiny bats."],
	["pigeon_feed", "Bag of Pigeon Feed", "A sack of seeds that attracts pigeons. Lots and lots of pigeons."],
	["bagpipes", "Bagpipes", "A full set of bagpipes in clan tartan. Some say they sound like a wail."],
	["shortbread_tin", "Shortbread Tin", "A tartan tin of buttery Scottish shortbread. Crumbly and perfect with tea."],
	["lavender_tea", "Lavender Tea", "A box of calming lavender tea. For quiet evenings and quieter minds."],
	["catnip_pouch", "Catnip Pouch", "A little velvet pouch stuffed with premium catnip. Use responsibly."],
	["laser_pointer", "Laser Pointer", "A tiny pen that shoots a red dot. Some monsters cannot resist chasing it."],
	["rhinestone_collar", "Rhinestone Collar", "A glittering collar with a bell. Fashion statement or pet accessory? Depends who's wearing it."],
	["ice_skates", "Ice Skates", "White skates with silver blades, sharp enough to carve the iciest pond."],
	["mammoth_plush", "Woolly Mammoth Plush", "A shaggy little mammoth with tiny tusks. Very huggable, very fluffy."],
	["mountain_tea", "Mountain Herb Tea", "Bitter herbal tea from the high peaks. Warms you up from the inside."],
	["space_heater", "Space Heater", "A portable heater that turns any room into a sauna in minutes."],
	["bone_dumbbells", "Bone Dumbbells", "A pair of heavy dumbbells shaped like bones. No pain, no gain."],
	["dog_treats", "Dog Treats", "A bag of bacon-flavored biscuits for good boys. A very bad present for some."],
	["pink_bow", "Pink Hair Bow", "A big satin bow in bubblegum pink. Adds a little sweetness to any look."],
	["candy_hearts", "Candy Hearts", "Chalky little heart candies with messages like 'BOO MINE' and 'FANG YOU'."],
	["monstromi_keychain", "Monstromi Keychain", "A tiny stitched Monstromi on a keyring. Its button eyes seem to follow you."],
	["gossip_mag", "Monster Gossip Mag", "This week: shocking secrets, scandalous breakups and the season's hottest looks."],
	["perfume", "Scream de Nuit Perfume", "A crystal bottle of perfume with notes of black orchid and midnight jasmine."],
	["crossword_book", "Crossword Book", "Two hundred fiendishly hard crosswords. Pen not pencil, for the brave."],
	["glow_stars", "Glow-in-the-Dark Stars", "Stick-on stars that glow green at night. Your ceiling, now with a sky."],
	["lip_gloss", "Glitter Lip Gloss", "Shimmery lip gloss in Graveyard Pink. Sparkles even in the dark."],
	["music_box", "Haunted Music Box", "A wind-up box with a tiny dancing skeleton. The tune plays a little off-key."],
	["lagoona_frog_charm", "Lagoona's Frog Charm", "A little green frog charm Lagoona kept clipped to her bag. It still smells faintly of chlorine.", 1],
	["clawd_jacket", "Clawd's Varsity Jacket", "A worn casketball jacket, far too big for anyone else. The pockets are full of gum wrappers.", 2],
	["operetta_pick", "Operetta's Guitar Pick", "A black guitar pick with a tiny skull. She never played a song without it.", 3],
	["special_ch4", "???", "(do uzupełnienia - pamiątka z rozdziału 4)", 4],
	["special_ch5", "???", "(do uzupełnienia - pamiątka z rozdziału 5)", 5],
	["special_ch6", "???", "(do uzupełnienia - pamiątka z rozdziału 6)", 6],
	["special_ch7", "???", "(do uzupełnienia - pamiątka z rozdziału 7)", 7],
]


static func find(id: String) -> Array:
	for p in LIST:
		if p[0] == id:
			return p
	return []


static func image(id: String) -> Texture2D:
	var path := IMAGE_DIR + id + ".png"
	return load(path) if ResourceLoader.exists(path) else null
