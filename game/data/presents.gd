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
	["angel_food_cake", "Angel Food Cake", "So light that you have to hold it down."],
	["bag_of_fries", "Bag of Fries", "Still warm. Nobody knows where they came from, and nobody's asking."],
	["bag_of_marshmallows", "Bag of Marshmallows", "Best toasted. Second best eaten in the dark before anybody notices."],
	["bottle_of_hot_sauce", "Bottle of Hot Sauce", "The label is mostly warnings."],
	["box_of_sushi", "Box of Sushi", "Twelve pieces. It comes with a very small plastic hedge."],
	["bunch_of_grapes", "Bunch of Grapes", "Peeling them is extra."],
	["extra_hot_wings", "Extra-Hot Wings", "They come with a form that you have to sign."],
	["flask_of_coddie", "Flask of Coddie", "A thick, warm stew. It smells of somebody else's grandmother."],
	["fried_peanut_butter_and_banana_sandwich", "Fried Peanut Butter and Banana Sandwich", "It's a lot. It knows that it's a lot."],
	["hard_rock_candy", "Hard Rock Candy", "Harder than it sounds. It chipped the bowl."],
	["instant_noodles", "Instant Noodles", "Ready in three minutes. Sorry about it for thirty."],
	["jar_of_olives", "Jar of Olives", "Green ones, with the stones in. They look back at you."],
	["macaroni_and_cheese", "Macaroni and Cheese", "A yellow hug in a box."],
	["pot_of_herbal_tea", "Pot of Herbal Tea", "Mint, mostly. It's good for nerves, and for having something to hold."],
	["rare_steak", "Rare Steak", "Very rare. It's only been told about the fire."],
	["tin_of_anchovies", "Tin of Anchovies", "Small, salty and opened with a key."],
	["vanilla_milkshake", "Vanilla Milkshake", "Thick enough to stand the straw up in."],
	["yak_cheese", "Yak Cheese", "It's travelled a long way, and it would like you to know that."],
	["coconut_conditioner", "Coconut Conditioner", "Smells like a holiday that somebody else went on."],
	["fashion_magazine", "Fashion Magazine", "\"Forty Looks for Under Forty Moans.\" Most of the pages are adverts for bags."],
	["flea_collar", "Flea Collar", "Adjustable. That doesn't help."],
	["frilly_parasol", "Frilly Parasol", "Black lace, pink ribbon. Keeps off the sun and most conversations."],
	["gold_bangle", "Gold Bangle", "Heavy, shiny and slightly too big for anybody modest."],
	["hair_dryer", "Hair Dryer", "Three settings: warm, hot and desert."],
	["pocket_mirror", "Pocket Mirror", "Small and round. It only tells the truth."],
	["seaweed_hand_cream", "Seaweed Hand Cream", "For very dry skin. Smells like low tide, in a good way."],
	["second_hand_sweater", "Second-Hand Sweater", "Soft at the elbows. Somebody's sewn a name into it, and it isn't yours."],
	["spare_sunglasses", "Spare Sunglasses", "You can never have only one pair."],
	["spool_of_gold_thread", "Spool of Gold Thread", "Fine as hair, and strong enough to hang a door on."],
	["velvet_hair_bow", "Velvet Hair Bow", "Very soft and very, very pink."],
	["any_accent_in_a_day", "\"Any Accent in a Day\"", "Chapter one: \"How to Offend Six Countries before Lunch\"."],
	["book_of_chat_up_lines", "Book of Chat-Up Lines", "Two hundred pages. None of them has ever worked."],
	["book_of_folk_tales", "Book of Folk Tales", "Everybody in it was warned, and nobody listened."],
	["book_of_unsolved_puzzles", "Book of Unsolved Puzzles", "There aren't any answers in the back. There's only an apology."],
	["chemistry_set", "Chemistry Set", "Ages twelve and up. Eyebrows not included."],
	["deadfast_comic", "Deadfast Comic", "The world's fastest zombie, in his slowest issue so far."],
	["fact_or_fib", "\"Fact or Fib?\"", "Five hundred questions. It's very smug about the answers."],
	["fountain_pen", "Fountain Pen", "Blue ink. It makes everything that you write look like you meant it."],
	["fractions_for_beginners", "\"Fractions for Beginners\"", "With a smiling pizza on the cover."],
	["geometry_set", "Geometry Set", "A ruler, a compass and a protractor. All the angles are covered."],
	["school_rulebook", "School Rulebook", "Four hundred pages. Page one: \"No running.\" Page two: \"No, really.\""],
	["somebodys_lost_diary", "Somebody's Lost Diary", "It's got a little lock. The lock's open. That isn't your fault."],
	["typewriter_ribbon", "Typewriter Ribbon", "Black and red. Every word on it has already been typed once."],
	["vegan_cookbook", "Vegan Cookbook", "\"Ninety-Nine Things to Do with a Beetroot.\""],
	["world_atlas", "World Atlas", "Some of the countries have been coloured in by hand."],
	["blank_music_book", "Blank Music Book", "Empty lines from cover to cover. It's waiting."],
	["easy_listening_album", "Easy Listening Album", "Forty minutes of nothing in particular, on a saxophone."],
	["pair_of_earmuffs", "Pair of Earmuffs", "Fluffy, green and wonderfully quiet inside."],
	["party_mixtape", "Party Mixtape", "The label says \"LOUD SIDE\" on both sides."],
	["theatre_mask", "Theatre Mask", "Half of it's laughing. The other half's missing."],
	["vintage_record", "Vintage Record", "It crackles before every song, as if it was clearing its throat."],
	["wireless_speaker", "Wireless Speaker", "Small enough for a pocket, loud enough for a complaint."],
	["ball_of_string", "Ball of String", "It's string. In a ball. It's oddly hard to look away."],
	["casketball", "Casketball", "Regulation size. It's been signed by nobody famous."],
	["dodgeball", "Dodgeball", "It's only fun for the person holding it."],
	["firecrackers", "Firecrackers", "\"Light, throw, run.\" Somebody's underlined \"run\"."],
	["fortune_cards", "Fortune Cards", "Every card in the pack looks a bit like bad news."],
	["second_place_medal", "Second-Place Medal", "Silver. It's very nice. Everybody says so, in that voice."],
	["snowboard_wax", "Snowboard Wax", "Smells of pine and broken bones."],
	["squeaky_dog_toy", "Squeaky Dog Toy", "A rubber bone. It goes \"eep\"."],
	["surprise_party_kit", "Surprise Party Kit", "Hats, streamers and a banner that says \"GOTCHA!\""],
	["swimming_goggles", "Swimming Goggles", "They leave a ring round your eyes for two days."],
	["tennis_ball", "Tennis Ball", "Very green and very bouncy. Your hand wants to throw it."],
	["bag_of_birdseed", "Bag of Birdseed", "\"Attracts up to two hundred pigeons.\" It's written like a promise."],
	["blackout_sleep_mask", "Blackout Sleep Mask", "Not one bit of light gets in. Not one."],
	["chisel_set", "Chisel Set", "Six sizes, from \"eyebrow\" to \"cathedral\"."],
	["chlorine_tablets", "Chlorine Tablets", "Keeps a pool perfectly clean, and perfectly empty."],
	["electric_blanket", "Electric Blanket", "Goes up to nine. Nobody's ever needed nine."],
	["good_vegetable_peeler", "Good Vegetable Peeler", "A serious tool for serious potatoes."],
	["interesting_rock", "Interesting Rock", "It's more interesting on the other side."],
	["length_of_chain", "Length of Chain", "Two metres, iron. It rattles even when nobody's touching it."],
	["piece_of_sea_glass", "Piece of Sea Glass", "Somebody's broken bottle, forgiven by the sea."],
	["pocket_fire_extinguisher", "Pocket Fire Extinguisher", "Fits in any bag. Good for exactly one fire."],
	["safety_whistle", "Safety Whistle", "Loud, shiny and approved by a committee."],
	["scented_candle", "Scented Candle", "Lotus and honey. Burns for eleven hours."],
	["six_pack_rings", "Six-Pack Rings", "Plastic. It'll still be here when everybody else has gone."],
	["smoke_alarm", "Smoke Alarm", "It's already flashing. It's probably fine."],
	["snow_globe", "Snow Globe", "A tiny mountain. Shake it, and it's Tuesday there."],
	["stopped_watch", "Stopped Watch", "It says ten past four. It's been saying that for years."],
	["sunlamp", "Sunlamp", "\"All the joy of noon, at any hour!\""],
	["worlds_okayest_chef_apron", "\"World's Okayest Chef\" Apron", "With a frill. The frill isn't optional."],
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
