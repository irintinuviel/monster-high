extends RefCounted
## Ekran przed rozprawą (game/ui/trial_prep.gd, sygnał: trial_prep). Klucz = numer rozdziału.
##   "title"   tytuł rozdziału
##   "text"    jedno zdanie o sprawie; za długie przewija się samo
##   "back"    obrazek miejsca
##   "victim"  obrazek ofiary (opcjonalnie); oba są barwione na różowo

const TRIALS := {
	"01": {
		"title": "First Bite, Last Sunrise",
		"text": "Nobody wanted to believe it could really happen. Then Lagoona Blue was found by the pool... and one of us did it.",
		"back": "res://art/rooms/pool.png",
		"victim": "res://art/sprites/LAG/LAG_00_neutral.png",
	},
}
