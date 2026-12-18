extends RefCounted
## Umiejętności na rozprawę (ekran: game/ui/trial_prep.gd > Skills).
## Kupuje się je za Friendship Fragments: jeden za każdy poziom przyjaźni zdobyty w Free Time.
## Kupiona zostaje na zawsze, ale działa dopiero założona; założone zajmują razem najwyżej SLOTS.
##   id          sprawdzane w kodzie przez GameState.has_skill("<id>")
##   cost        cena we fragmentach i zarazem liczba zajętych miejsc

const SLOTS := 6

const LIST := [
	{"id": "extra_heart", "name": "Extra Stitches", "cost": 2,
		"text": "Frankie starts the trial with one more heart.\nWorks in every part of the Class Trial."},
	{"id": "mend", "name": "Sew It Up", "cost": 3,
		"text": "Every right answer mends half a heart.\nWorks in every part of the Class Trial."},
	{"id": "lucky", "name": "Lucky Bolt", "cost": 1,
		"text": "The first mistake of the trial does not hurt.\nWorks in every part of the Class Trial."},
	{"id": "time", "name": "Slow Clock", "cost": 1,
		"text": "30% more time on every clock.\nWorks in debates, questions and Spot Selection."},
	{"id": "focus_long", "name": "Deep Breath", "cost": 2,
		"text": "Focus runs out more slowly.\nWorks in Nonstop Debates and anagrams."},
	{"id": "focus_fast", "name": "Fully Charged", "cost": 2,
		"text": "Focus comes back twice as fast.\nWorks in Nonstop Debates and anagrams."},
	{"id": "steady", "name": "Steady Hands", "cost": 1,
		"text": "The crosshair drifts much less when you hold it still.\nWorks in Nonstop Debates."},
	{"id": "reload", "name": "Quick Draw", "cost": 2,
		"text": "Less waiting between two Truth Bullets.\nWorks in Nonstop Debates."},
]


static func find(id: String) -> Dictionary:
	for s in LIST:
		if s.id == id:
			return s
	return {}
