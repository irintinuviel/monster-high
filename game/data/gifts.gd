## Wolny czas (Free Time) i prezenty dla uczniów - jak w Danganronpie.
##
## Każdy uczeń ma gusta: prezent może KOCHAĆ (love), LUBIĆ (like), być mu OBOJĘTNY (okay),
## NIE LUBIĆ (dislike) albo NIENAWIDZIĆ (hate). Czego nie ma na liście ucznia = okay.
## Prezenty: game/data/presents.gd (tam też id). PREFS niżej jest generowane z
## scenariusze/PREZENTY.md przez  python tools/presents_sync.py  - edytuj tamten plik.
##
## Spędzanie czasu (w trakcie Free Time strzał w ucznia w holu, Entrance Hall):
##   1. uczeń mówi dwa zdania o niedawnych wydarzeniach, pytanie "Should I spend time with X?"
##      (Yes / No; No = nic, tura zostaje), po Yes uczeń mówi jeszcze jedno zdanie
##   2. czarne tło: co robimy razem i "I feel like we grew a little closer together.", powrót do sceny
##   3. pytanie "Should I give X a present?" (tylko gdy gracz ma prezenty) i wybór prezentu
##   4. reakcja na prezent; love / like / okay = kolejny event i fragment przyjaźni
##      (+1 kawałek serca w Report Card); dislike / hate albo bez prezentu = koniec,
##      a tura i tak przepada
## Każde "Tak" na pierwsze pytanie zużywa jedną turę wolnego czasu.
##
## Dialogi: dialogs/freetime/ft_<imię małymi literami>.dtl, etykiety:
##   greet                             dwa zdania, pytanie Yes / No ({ft.answer}), kwestia po Yes
##   together                          wspólny czas na czarnym tle
##   gift_ask                          pytanie o prezent Yes / No
##   love, like, okay, dislike, hate   reakcja na prezent ({ft.present} = nazwa prezentu)
##   talk1, talk2, ...                 długa rozmowa po dobrym prezencie na danym poziomie (1 = pierwszy)
##   talk                              gdy nie ma etykiety na dany poziom
##
## Start wolnego czasu w osi czasu:  [signal arg="freetime 3 ch1_02"]
##   (plansza FREE TIME, 3 tury, po ostatniej startuje oś ch1_02)

const RATINGS := ["love", "like", "okay", "dislike", "hate"]

## Kto może spędzać wolny czas (postacie z holu; bez Frankie, Spectry i Holta).
const CAST := ["Abbey", "Clawd", "Clawdeen", "Cleo", "Deuce", "Draculaura", "Ghoulia", "Heath",
		"Jackson", "Lagoona", "Operetta", "Rochelle", "Scarah", "Toralei"]

const PREFS := {
	"Abbey": {"love": ["yak_cheese", "snowboard_wax", "snow_globe", "lagoona_frog_charm"], "like": ["box_of_sushi", "geometry_set", "interesting_rock", "safety_whistle", "clawd_jacket"], "dislike": ["bottle_of_hot_sauce", "book_of_chat_up_lines", "theatre_mask"], "hate": ["hair_dryer", "electric_blanket"]},
	"Clawd": {"love": ["rare_steak", "casketball", "tennis_ball"], "like": ["bag_of_fries", "fried_peanut_butter_and_banana_sandwich", "coconut_conditioner", "squeaky_dog_toy"], "dislike": ["vegan_cookbook", "second_place_medal", "smoke_alarm"], "hate": ["flea_collar", "fractions_for_beginners"]},
	"Clawdeen": {"love": ["rare_steak", "fashion_magazine", "spool_of_gold_thread", "clawd_jacket"], "like": ["coconut_conditioner", "gold_bangle", "hair_dryer", "velvet_hair_bow", "lagoona_frog_charm", "operetta_pick"], "dislike": ["vegan_cookbook", "tennis_ball", "safety_whistle"], "hate": ["flea_collar", "second_hand_sweater"]},
	"Cleo": {"love": ["bunch_of_grapes", "gold_bangle", "scented_candle"], "like": ["fashion_magazine", "pocket_mirror", "spool_of_gold_thread", "geometry_set", "lagoona_frog_charm"], "dislike": ["instant_noodles", "second_hand_sweater", "book_of_chat_up_lines"], "hate": ["second_place_medal", "blackout_sleep_mask"]},
	"Deuce": {"love": ["jar_of_olives", "spare_sunglasses", "good_vegetable_peeler", "clawd_jacket"], "like": ["bottle_of_hot_sauce", "vegan_cookbook", "casketball", "chisel_set", "lagoona_frog_charm"], "dislike": ["school_rulebook", "squeaky_dog_toy", "worlds_okayest_chef_apron"], "hate": ["instant_noodles", "pocket_mirror"]},
	"Draculaura": {"love": ["frilly_parasol", "velvet_hair_bow", "vegan_cookbook"], "like": ["bunch_of_grapes", "spare_sunglasses", "surprise_party_kit", "scented_candle"], "dislike": ["box_of_sushi", "pocket_mirror", "world_atlas"], "hate": ["rare_steak", "sunlamp"]},
	"Ghoulia": {"love": ["bag_of_fries", "book_of_unsolved_puzzles", "deadfast_comic"], "like": ["chemistry_set", "fact_or_fib", "geometry_set", "world_atlas", "lagoona_frog_charm"], "dislike": ["dodgeball", "fortune_cards", "smoke_alarm"], "hate": ["surprise_party_kit", "stopped_watch"]},
	"Heath": {"love": ["bag_of_marshmallows", "bottle_of_hot_sauce", "book_of_chat_up_lines", "lagoona_frog_charm"], "like": ["pocket_mirror", "firecrackers", "snowboard_wax", "worlds_okayest_chef_apron", "clawd_jacket", "operetta_pick"], "dislike": ["geometry_set", "swimming_goggles", "scented_candle"], "hate": ["pocket_fire_extinguisher", "smoke_alarm"]},
	"Jackson": {"love": ["macaroni_and_cheese", "chemistry_set", "fountain_pen", "operetta_pick"], "like": ["second_hand_sweater", "book_of_unsolved_puzzles", "deadfast_comic", "casketball", "clawd_jacket"], "dislike": ["vintage_record", "dodgeball", "stopped_watch"], "hate": ["party_mixtape", "wireless_speaker"]},
	"Lagoona": {"love": ["box_of_sushi", "seaweed_hand_cream", "piece_of_sea_glass"], "like": ["pot_of_herbal_tea", "frilly_parasol", "swimming_goggles", "bag_of_birdseed"], "dislike": ["hair_dryer", "interesting_rock", "sunlamp"], "hate": ["chlorine_tablets", "six_pack_rings"]},
	"Operetta": {"love": ["fried_peanut_butter_and_banana_sandwich", "blank_music_book", "vintage_record"], "like": ["hair_dryer", "spare_sunglasses", "party_mixtape", "theatre_mask"], "dislike": ["any_accent_in_a_day", "chemistry_set", "pair_of_earmuffs"], "hate": ["school_rulebook", "easy_listening_album"]},
	"Rochelle": {"love": ["hard_rock_candy", "chisel_set", "safety_whistle"], "like": ["school_rulebook", "interesting_rock", "pocket_fire_extinguisher", "smoke_alarm"], "dislike": ["somebodys_lost_diary", "surprise_party_kit", "swimming_goggles"], "hate": ["firecrackers", "bag_of_birdseed"]},
	"Scarah": {"love": ["flask_of_coddie", "book_of_folk_tales", "pair_of_earmuffs"], "like": ["pot_of_herbal_tea", "blank_music_book", "blackout_sleep_mask", "piece_of_sea_glass"], "dislike": ["somebodys_lost_diary", "wireless_speaker", "safety_whistle"], "hate": ["any_accent_in_a_day", "fortune_cards"]},
	"Toralei": {"love": ["tin_of_anchovies", "ball_of_string", "electric_blanket"], "like": ["vanilla_milkshake", "somebodys_lost_diary", "theatre_mask", "blackout_sleep_mask", "operetta_pick"], "dislike": ["geometry_set", "tennis_ball", "safety_whistle"], "hate": ["flea_collar", "squeaky_dog_toy"]},
	"Spectra": {"love": ["angel_food_cake", "somebodys_lost_diary", "typewriter_ribbon"], "like": ["book_of_folk_tales", "fountain_pen", "fortune_cards", "scented_candle"], "dislike": ["gold_bangle", "geometry_set", "dodgeball"], "hate": ["fact_or_fib", "length_of_chain"]},
	"Holt": {"love": ["extra_hot_wings", "party_mixtape", "wireless_speaker"], "like": ["bottle_of_hot_sauce", "vintage_record", "firecrackers", "length_of_chain"], "dislike": ["second_hand_sweater", "fountain_pen", "school_rulebook"], "hate": ["easy_listening_album", "pair_of_earmuffs"]},
}


## Ocena prezentu przez ucznia: "love", "like", "okay", "dislike" albo "hate".
static func rating(who: String, present_id: String) -> String:
	var p: Dictionary = PREFS.get(who, {})
	for r in ["love", "like", "dislike", "hate"]:
		if present_id in p.get(r, []):
			return r
	return "okay"


## Czy reakcja otwiera event (okay i lepiej). Nie lubi / nienawidzi: bez eventu
## i bez fragmentu przyjaźni, a tura wolnego czasu i tak przepada.
static func opens_hangout(r: String) -> bool:
	return r in ["love", "like", "okay"]


static func timeline(who: String) -> String:
	return "ft_" + who.to_lower()


static func timeline_path(who: String) -> String:
	return "res://dialogs/freetime/%s.dtl" % timeline(who)


## Czy oś czasu ucznia ma daną etykietę (np. hang2).
static func has_label(who: String, label: String) -> bool:
	var f := FileAccess.open(timeline_path(who), FileAccess.READ)
	if f == null:
		return false
	for line in f.get_as_text().split("\n"):
		if line.strip_edges() == "label " + label:
			return true
	return false
