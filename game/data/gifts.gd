## Wolny czas (Free Time) i prezenty dla uczniów - jak w Danganronpie.
##
## Każdy uczeń ma gusta: prezent może KOCHAĆ (love), LUBIĆ (like), być mu OBOJĘTNY (okay),
## NIE LUBIĆ (dislike) albo NIENAWIDZIĆ (hate). Czego nie ma na liście ucznia = okay.
## Prezenty: game/data/presents.gd (tam też id).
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
	"Abbey": {"love": ["snow_globe", "ice_pop"], "like": ["fluffy_earmuffs", "bone_chess", "tartan_scarf"],
		"dislike": ["lace_parasol", "pop_cd"], "hate": ["hot_sauce"]},
	"Clawd": {"love": ["raw_steak", "casketball"], "like": ["monster_cookbook", "cool_shades", "heart_locket"],
		"dislike": ["squeaky_bone", "sewing_kit"], "hate": ["garlic_knots"]},
	"Clawdeen": {"love": ["fashion_sketchbook", "sewing_kit"], "like": ["raw_steak", "cool_shades", "golden_scarab"],
		"dislike": ["pocket_rulebook", "yarn_ball"], "hate": ["squeaky_bone"]},
	"Cleo": {"love": ["golden_scarab", "linen_wraps"], "like": ["hand_mirror", "heart_locket", "black_rose"],
		"dislike": ["surf_wax", "casketball"], "hate": ["dried_fish"]},
	"Deuce": {"love": ["casketball", "monster_cookbook"], "like": ["cool_shades", "raw_steak", "hot_sauce"],
		"dislike": ["fluffy_earmuffs", "pocket_rulebook"], "hate": ["hand_mirror"]},
	"Draculaura": {"love": ["lace_parasol", "heart_locket"], "like": ["black_rose", "pop_cd", "frog_plushie"],
		"dislike": ["hand_mirror", "dried_fish"], "hate": ["garlic_knots", "raw_steak"]},
	"Ghoulia": {"love": ["dead_fast_comic", "bone_chess"], "like": ["chemistry_set", "pocket_rulebook", "cool_shades"],
		"dislike": ["pop_cd", "casketball"], "hate": ["hot_sauce"]},
	"Heath": {"love": ["hot_sauce", "casketball"], "like": ["cool_shades", "garlic_knots", "monster_cookbook"],
		"dislike": ["snow_globe", "pocket_rulebook"], "hate": ["ice_pop"]},
	"Jackson": {"love": ["chemistry_set", "bone_chess"], "like": ["dead_fast_comic", "monster_cookbook", "fluffy_earmuffs"],
		"dislike": ["rockabilly_vinyl", "casketball"], "hate": ["pop_cd"]},
	"Lagoona": {"love": ["frog_plushie", "surf_wax"], "like": ["ice_pop", "cool_shades", "monster_cookbook"],
		"dislike": ["hot_sauce", "fluffy_earmuffs"], "hate": ["dried_fish"]},
	"Operetta": {"love": ["rockabilly_vinyl", "black_rose"], "like": ["cool_shades", "hot_sauce", "sewing_kit"],
		"dislike": ["lace_parasol", "pocket_rulebook"], "hate": ["pop_cd"]},
	"Rochelle": {"love": ["scaris_guide", "pocket_rulebook"], "like": ["heart_locket", "bone_chess", "black_rose"],
		"dislike": ["yarn_ball", "hot_sauce"], "hate": ["surf_wax"]},
	"Scarah": {"love": ["tartan_scarf", "fluffy_earmuffs"], "like": ["black_rose", "bone_chess", "scaris_guide"],
		"dislike": ["casketball", "garlic_knots"], "hate": ["pop_cd"]},
	"Toralei": {"love": ["dried_fish", "yarn_ball"], "like": ["golden_scarab", "cool_shades", "squeaky_bone"],
		"dislike": ["surf_wax", "frog_plushie"], "hate": ["pocket_rulebook"]},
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
