extends RefCounted
## Closing Argument: odtworzenie zbrodni w komiksie pod koniec rozprawy (ekran: game/ui/closing_argument.gd).
## Start w osi czasu Dialogic:  [signal arg="closing <id>"]   (np. closing ch1)
##
## Przebieg: strony komiksu z pustymi kadrami -> gracz wstawia do każdego pustego kadru właściwy
## obrazek z puli (STOCK) -> gdy wszystkie są na miejscu, komiks odtwarza się kadr po kadrze
## z narracją Frankie -> dialog idzie dalej.
##
## Pola:
##   "time"     sekundy na cały komiks (domyślnie 420); koniec czasu = pomyłka i czas od nowa
##   "wrong_who"  (opcjonalnie) kto komentuje pomyłki, domyślnie Ghoulia
##   "music"    (opcjonalnie) muzyka na czas układania (game/data/trial_music.gd)
##   "pieces"   obrazki: {id: {"text": podpis w puli, "image": ścieżka (opcjonalnie)}}
##              bez "image" obrazek to  res://art/trial/closing/<id komiksu>/<id obrazka>.png
##              (wystarczy wrzucić plik o tej nazwie; dopóki go nie ma, kadr ma zastępczy podpis)
##   "decoys"   (opcjonalnie) id obrazków-zmyłek: są w puli, ale nie pasują nigdzie
##   "wrong"    (opcjonalnie) komentarze do złych obrazków: {id obrazka: [kto, co mówi]}
##   "pages"    strony komiksu; każda to {"panels": [kadr, ...]}
##
## Kadr:
##   "rect"       miejsce na stronie: Rect2(x, y, szer, wys) w ułamkach strony 0..1
##   "piece"      id obrazka, który tu pasuje
##   "ask"        (opcjonalnie) pytanie: kadr jest pusty i gracz musi go wypełnić;
##                bez "ask" kadr jest od początku narysowany
##   "narration"  kwestie narracji przy odtwarzaniu tego kadru (lista)
##
## "reveal" (opcjonalnie): scena po odtworzeniu, jak w Danganronpie: Frankie i winowajca w dwóch kadrach.
##   "pose"     sprite winowajcy (od głowy do pasa), "shadow": "female" albo "male" (anonimowa postać
##              z czerwonymi oczami przed odsłonięciem: art/trial/closing/culprit_<shadow>.png),
##   "frankie"  sprite Frankie, "line" + "name": kwestia Frankie (dwie linijki)

const CLOSING := {
	"ch1": {
		"time": 420,
		"wrong_who": "Ghoulia",
		"pieces": {
			"motive": {"text": "The family videos"},
			"castle": {"text": "Villagers storm Dracula's castle"},
			"frogs": {"text": "Lagoona visits her frogs"},
			"abbey": {"text": "Abbey guards the door"},
			"bat_vent": {"text": "A bat slips through the vent"},
			"pipe": {"text": "The pool cleaning pipe"},
			"fridge": {"text": "Juice from the kitchen fridge"},
			"puddle": {"text": "A puddle of red juice"},
			"culprit": {"text": "Draculaura"},
			"spectra": {"text": "Spectra's calm smile"},
			"heath": {"text": "Heath sneaks into the pool"},
			"polish": {"text": "A bottle of nail polish"},
		},
		"decoys": ["spectra", "heath", "polish", "abbey"],
		"wrong": {
			"spectra": ["Clawdeen", "Spectra again? She was creepy, sure, but she wasn't anywhere near the pool."],
			"heath": ["Cleo", "We threw Heath out of the pool days ago. Do keep up, Frankie."],
			"polish": ["Clawdeen", "Nail polish? That much of it? Frankie, be serious."],
			"abbey": ["Abbey", "Abbey stood at that door all night. Nobody walked past Abbey."],
		},
		"pages": [
			{"panels": [
				{"rect": Rect2(0.0, 0.0, 0.42, 0.52), "piece": "motive",
					"narration": ["It all began when Monstromi handed each of us a video about our families.",
						"Every single one was a threat. And one of them pushed somebody over the edge."]},
				{"rect": Rect2(0.44, 0.0, 0.56, 0.52), "piece": "castle",
					"ask": "Which video was it that the culprit just couldn't bear to watch come true?",
					"narration": ["In the culprit's video, angry villagers smoked Dracula out of his castle in broad daylight.",
						"To save her father, the culprit decided she had to graduate. No matter the cost."]},
				{"rect": Rect2(0.0, 0.54, 0.56, 0.46), "piece": "frogs",
					"ask": "Who went down to the drained pool alone that night?",
					"narration": ["That night, Lagoona went down to the drained pool, like she always did, to visit her frogs."]},
				{"rect": Rect2(0.58, 0.54, 0.42, 0.46), "piece": "bat_vent",
					"ask": "Abbey guarded the only door. So how did the culprit get into the pool room?",
					"narration": ["Abbey was guarding the only door, so nobody could just walk in.",
						"But the culprit didn't walk. For the very first time in her life, she turned into a bat...",
						"...and flew in through the vent that carries the damp air out of the pool."]},
			]},
			{"panels": [
				{"rect": Rect2(0.0, 0.0, 0.36, 1.0), "piece": "pipe",
					"ask": "What did the culprit strike Lagoona with?",
					"narration": ["Down at the bottom of the empty pool, she grabbed the metal pipe from the cleaning equipment.",
						"One blow to the head. That was all it took."]},
				{"rect": Rect2(0.38, 0.0, 0.62, 0.48), "piece": "fridge",
					"ask": "The culprit brought something with her to fake the blood. Where did it come from?",
					"narration": ["But Lagoona's blood is green, and the culprit knew how that would look.",
						"So she had brought bottles of monster beet juice from the kitchen fridge."]},
				{"rect": Rect2(0.38, 0.5, 0.3, 0.5), "piece": "puddle",
					"narration": ["She poured the juice out next to the body, so we would all see a red puddle and stop thinking."]},
				{"rect": Rect2(0.7, 0.5, 0.3, 0.5), "piece": "culprit",
					"ask": "And the monster who did all of this is...",
					"narration": ["And the monster who did all of this is..."]},
			]},
		],
		# scena na koniec odtworzenia: Frankie i winowajca w dwóch kadrach (sylwetki -> odsłonięcie -> rozpad)
		"reveal": {
			"pose": "res://art/sprites_half/DRA/DRA_00_neutral.png",
			"shadow": "female",                                  # anonimowa postać przed odsłonięciem
			"frankie": "res://art/sprites_half/FRA/FRA_02_objection.png",
			"line": "That's the truth behind your lies...",
			"name": "Draculaura!",
		},
	},
}
