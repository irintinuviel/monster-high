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
##   4. reakcja na prezent; love / like / okay = długa rozmowa, potem fragment przyjaźni
##      (+1 kawałek serca w Report Card); dislike / hate albo bez prezentu = koniec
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
	"Abbey": {"love": ["snow_globe", "ice_skates", "mammoth_plush", "lagoona_frog_charm"], "like": ["bone_chess", "ice_pop", "tartan_scarf", "fluffy_earmuffs", "mountain_tea", "clawd_jacket"], "dislike": ["lace_parasol", "pop_cd", "fur_dryer"], "hate": ["hot_sauce", "space_heater"]},
	"Clawd": {"love": ["raw_steak", "casketball", "bone_dumbbells"], "like": ["heart_locket", "cool_shades", "monster_cookbook", "coffin_bento"], "dislike": ["sewing_kit", "squeaky_bone", "flea_shampoo"], "hate": ["garlic_knots", "dog_treats"]},
	"Clawdeen": {"love": ["fashion_sketchbook", "sewing_kit", "designer_clawbag", "clawd_jacket"], "like": ["raw_steak", "golden_scarab", "fur_dryer", "claw_polish", "gossip_mag", "lagoona_frog_charm", "operetta_pick"], "dislike": ["pocket_rulebook", "yarn_ball", "monstromi_keychain"], "hate": ["squeaky_bone", "rhinestone_collar"]},
	"Cleo": {"love": ["golden_scarab", "linen_wraps", "jeweled_tiara"], "like": ["hand_mirror", "sphinx_figurine", "gossip_mag", "perfume", "lip_gloss", "lagoona_frog_charm"], "dislike": ["surf_wax", "casketball", "desert_sand"], "hate": ["dried_fish", "feeder_mice"]},
	"Deuce": {"love": ["casketball", "monster_cookbook", "snake_shampoo", "clawd_jacket"], "like": ["raw_steak", "hot_sauce", "cool_shades", "chef_apron", "feeder_mice", "lagoona_frog_charm"], "dislike": ["pocket_rulebook", "fluffy_earmuffs", "sheet_music"], "hate": ["hand_mirror", "laser_pointer"]},
	"Draculaura": {"love": ["lace_parasol", "heart_locket", "bat_plushie"], "like": ["pop_cd", "black_rose", "vegan_cupcakes", "sunscreen", "pink_bow"], "dislike": ["hand_mirror", "dried_fish", "feeder_mice"], "hate": ["garlic_knots", "raw_steak"]},
	"Ghoulia": {"love": ["dead_fast_comic", "bone_chess", "graphing_calculator"], "like": ["chemistry_set", "pocket_rulebook", "brain_muffins", "owl_quill", "crossword_book", "lagoona_frog_charm"], "dislike": ["casketball", "pop_cd", "gossip_mag"], "hate": ["hot_sauce", "bone_dumbbells"]},
	"Heath": {"love": ["hot_sauce", "box_of_matches", "firecrackers", "lagoona_frog_charm"], "like": ["garlic_knots", "casketball", "cool_shades", "space_heater", "clawd_jacket", "operetta_pick"], "dislike": ["snow_globe", "pocket_rulebook", "pink_bow"], "hate": ["ice_pop", "water_pistol"]},
	"Jackson": {"love": ["chemistry_set", "argyle_bow_tie", "noise_headphones", "operetta_pick"], "like": ["dead_fast_comic", "bone_chess", "monster_cookbook", "lavender_tea", "crossword_book", "clawd_jacket"], "dislike": ["casketball", "rockabilly_vinyl", "drumsticks"], "hate": ["pop_cd", "firecrackers"]},
	"Lagoona": {"love": ["surf_wax", "frog_plushie", "seaweed_salad"], "like": ["ice_pop", "cool_shades", "water_pistol", "singing_seashell", "coral_bracelet"], "dislike": ["hot_sauce", "fluffy_earmuffs", "fur_dryer"], "hate": ["dried_fish", "desert_sand"]},
	"Operetta": {"love": ["rockabilly_vinyl", "black_rose", "vintage_microphone"], "like": ["sewing_kit", "hot_sauce", "drumsticks", "porcelain_mask", "sheet_music"], "dislike": ["lace_parasol", "pocket_rulebook", "candy_hearts"], "hate": ["pop_cd", "bagpipes"]},
	"Rochelle": {"love": ["scaris_guide", "pocket_rulebook", "stone_polish"], "like": ["heart_locket", "black_rose", "eekffel_model", "crossword_book"], "dislike": ["yarn_ball", "firecrackers", "gossip_mag"], "hate": ["surf_wax", "pigeon_feed"]},
	"Scarah": {"love": ["tartan_scarf", "fluffy_earmuffs", "shortbread_tin"], "like": ["bone_chess", "scaris_guide", "black_rose", "bagpipes", "lavender_tea"], "dislike": ["garlic_knots", "casketball", "firecrackers"], "hate": ["pop_cd", "gossip_mag"]},
	"Toralei": {"love": ["dried_fish", "yarn_ball", "catnip_pouch"], "like": ["golden_scarab", "cool_shades", "laser_pointer", "rhinestone_collar", "monstromi_keychain", "operetta_pick"], "dislike": ["surf_wax", "frog_plushie", "water_pistol"], "hate": ["pocket_rulebook", "flea_shampoo"]},
}


## Ocena prezentu przez ucznia: "love", "like", "okay", "dislike" albo "hate".
static func rating(who: String, present_id: String) -> String:
	var p: Dictionary = PREFS.get(who, {})
	for r in ["love", "like", "dislike", "hate"]:
		if present_id in p.get(r, []):
			return r
	return "okay"


## Czy reakcja otwiera wspólny czas (okay i lepiej).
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
