extends RefCounted
## Walka z culpritem w rytm muzyki - COFFIN CLASH (ekran: game/ui/trial_fight.gd).
## Start w osi czasu Dialogic, gdy culprit jest już ujawniony:  [signal arg="fight <id>"]
## Dialog czeka do wygranej i idzie dalej od następnej linijki.
##
## Pola walki:
##   "who"      culprit (imię na pasku)
##   "music"    nazwa z game/data/trial_music.gd; utwór musi mieć tempo w TEMPO (tam jest opis)
##   "time"     sekundy na całą walkę (domyślnie 420)
##   "armor"    (opcjonalnie) zbroja culprita, odpada po kawałku:
##              "bit"   mała rzecz krążąca dookoła postaci    znika po 1. etapie
##              "wing"  skrzydło (prawe, lewe to lustro)      znika po 2. etapie
##              "mask"  maska na oczach                       pęka po 3. etapie
##              "wing_root" punkt skrzydła przy łopatce (px obrazka), "wing_tilt" obrót w stopniach,
##              "wing_scale" wielkość
##              "eyes"  środek oczu na sprite'ach [x, y], "mask_w" szerokość maski (px sprite'a),
##              "mask_tilt" przechył głowy w stopniach
##   Obrazki wycina z zielonego tła tools/fight_cut.py; wysokość sprite'a = cała postać.
##   "stages"   etapy po kolei, każdy:
##      "sprite"  obrazek culprita        "voice"  (opcjonalnie) okrzyk, gdy etap się kończy
##      "hp"      ile wytrzyma (trafienie = 1, CRITICAL = 1.5, dłuższa seria i OVERCHARGE biją mocniej)
##      "step"    co ile uderzeń muzyki przylatuje kolejne słowo      "flight"  ile uderzeń leci
##      "lines"   kwestie culprita, lecą w kółko, aż etap się skończy:
##                {"dir": "left", "words": [...]}             wszystkie słowa z jednej strony
##                {"dirs": ["up", "left", ...], "words": []}  każde słowo na inny przycisk
##                {"hold": "zdanie", "beats": 4}              przytrzymać i puścić w rytm
##   "final"    FINAL STITCH: "question" - ostatnia wymówka, "answer" - 4 kawałki odpowiedzi po kolei,
##              "sprite" - culprit bez maski, "down" - culprit po przegranej, "voice" - jego okrzyk

const ART := "res://art/ui/trial/fight/"

const FIGHTS := {
	"ch1": {
		"who": "Draculaura",
		"music": "clash",
		"time": 420.0,
		"armor": {"wing": ART + "dra_wing.png", "bit": ART + "dra_bat.png", "mask": ART + "dra_mask.png",
			"wing_root": [39, 860], "wing_tilt": 38.0, "wing_scale": 0.72,
			"eyes": [338, 182], "mask_w": 300, "mask_tilt": -19.0},
		"stages": [
			{"sprite": ART + "dra_evil.png", "hp": 18.0, "step": 2, "flight": 7,
				"voice": "res://audio/voice/DRA/DRA_DAMNIT.wav",
				"lines": [
					{"dir": "left", "words": ["I", "would", "never!"]},
					{"dir": "right", "words": ["Lagoona", "is my", "friend!"]},
					{"dir": "left", "words": ["Abbey", "guarded", "the door!"]},
					{"dir": "right", "words": ["Nobody", "could", "get in!"]},
				]},
			{"sprite": ART + "dra_evil.png", "hp": 26.0, "step": 1, "flight": 6,
				"voice": "res://audio/voice/DRA/DRA_ANGRY.wav",
				"lines": [
					{"dir": "up", "words": ["I can't", "even", "look", "at blood!"]},
					{"dir": "down", "words": ["So how", "could it", "be", "me?!"]},
					{"hold": "You have to believe me!", "beats": 4},
					{"dir": "up", "words": ["Somebody", "else", "was", "there!"]},
					{"dir": "down", "words": ["You're", "making", "this", "up!"]},
				]},
			{"sprite": ART + "dra_evil.png", "hp": 42.0, "step": 1, "flight": 6,
				"voice": "res://audio/voice/DRA/DRA_PANIC.wav",
				"lines": [
					{"dirs": ["left", "left", "left", "down"], "words": ["Please", "just", "stop", "it!"]},
					{"dirs": ["right", "right", "right", "up"], "words": ["I", "didn't", "do", "this!"]},
					{"hold": "I'm not like that!", "beats": 4},
					{"dirs": ["up", "up", "left", "left", "right"], "words": ["Stop", "staring", "at me", "like", "that!"]},
					{"dirs": ["down", "down", "right", "up"], "words": ["You", "can't", "prove", "it!"]},
				]},
		],
		"final": {
			"sprite": ART + "dra_evil.png", "down": ART + "dra_defeat.png",
			"question": "Abbey was guarding the only door!\nSo how could I get in?!",
			"answer": ["THROUGH", "THE VENT", "AS", "A BAT"],
			"voice": "res://audio/voice/DRA/DRA_SAD.wav",
		},
	},
}
