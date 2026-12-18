extends RefCounted
## Pytania na rozprawie (ekran: game/ui/trial_question.gd).
## Start w osi czasu Dialogic:  [signal arg="question <id>"]
## Dialog czeka na dobrą odpowiedź; następna kwestia w osi czasu to reakcja Frankie.
##
## Pola pytania:
##   "text"       pytanie (myśl Frankie, błękitny tekst w okienku)
##   "time"       (opcjonalnie) sekundy na odpowiedź, domyślnie 20
##   "wrong_who"  (opcjonalnie) kto komentuje pomyłki, domyślnie Ghoulia
##   "music"      (opcjonalnie) inna muzyka na czas pytania (game/data/trial_music.gd)
##   "answers"    2-5 odpowiedzi, każda:
##       "text"       treść
##       "right"      true przy dobrej odpowiedzi (może być kilka)
##       "wrong"      (opcjonalnie) co ktoś mówi po wybraniu tej złej odpowiedzi
##       "wrong_who"  (opcjonalnie) kto to mówi
##
## WYBÓR DOWODU (ekran: game/ui/trial_evidence.gd) - zamiast "answers":
##   "evidence"   id właściwej Kuli Prawdy (game/data/kule) albo lista kilku dobrych
##   "time"       domyślnie 60
##   "wrong"      (opcjonalnie) komentarze do złych dowodów: {id_kuli: [kto, co mówi]}
##   Na liście są wszystkie zdobyte Kule; Signal jest ten sam: question <id>
##
## SPOT SELECTION (ekran: game/ui/trial_spot.gd) - wskazanie miejsca na obrazku pokoju:
##   "room"       pokój (room_id); tło i miejsca biorą się z jego sceny w game/rooms
##   "spot"       właściwe miejsce: label hotspotu (np. "Fridge") albo lista kilku dobrych
##   "wrong"      (opcjonalnie) komentarze do złych miejsc: {label hotspotu: [kto, co mówi]}
##   "time"       domyślnie 30
##   Zamiast "room" może być "image" (ścieżka do obrazka), a "spot" to wtedy Rect2 w jego pikselach.
##
## ANAGRAM "Scrambled Stitches" (ekran: game/ui/trial_anagram.gd) - litery zbierane po kolei:
##   "word"       słowo do ułożenia (litery A-Z, może mieć spacje)
##   "extra"      (opcjonalnie) dodatkowe litery-zmyłki, np. "SK"
##   "time"       domyślnie 300
##   Zła litera zabiera kawałek serca, ale zebrane litery zostają.
##
## Zła odpowiedź albo koniec czasu: Frankie traci kawałek serca i pytanie zaczyna się od nowa.

const QUESTIONS := {
	"ch1_puddle": {
		"text": "The red puddle by the pool looked like blood, but it was really...",
		"answers": [
			{"text": "Nail polish", "wrong_who": "Clawdeen",
				"wrong": "Nail polish? That much of it? Frankie, be serious."},
			{"text": "Beet juice", "right": true},
			{"text": "Lagoona's blood", "wrong_who": "Ghoulia",
				"wrong": "Incorrect. Lagoona's blood is green, not red."},
		],
	},
	"ch1_iron": {
		"text": "That was no ordinary juice. What was it absolutely full of?",
		"word": "IRON",
	},
	"ch1_juice_source": {
		"text": "That juice had to come from somewhere. Which clue proves where?",
		"evidence": "ch1_butelki",
		"wrong": {
			"ch1_raport": ["Cleo", "Monstromi's report does not say a word about juice, Frankie."],
			"ch1_sok": ["Ghoulia", "That is the puddle itself. We need to know what the juice was in."],
		},
	},
	"ch1_bottles_from": {
		"text": "Where in the kitchen were the juice bottles kept?",
		"room": "kitchen",
		"spot": "Fridge",
		"wrong_who": "Cleo",
		"wrong": {
			"Trash Can": ["Ghoulia", "You found the bottles in the trash can by the pool, not in this one."],
			"Stove": ["Toralei", "Juice on the stove? What are you making, Sparky, soup?"],
			"Microwaves": ["Toralei", "Cold juice in a microwave? Remind me never to eat at your place."],
		},
	},
}

## Komentarze, gdy skończy się czas: [kto, co mówi].
const TIME_UP_LINES := [
	["Toralei", "Tick-tock, Sparky. Cat got your tongue?"],
	["Cleo", "We do not have all eternity, Frankie. Well, I do. But still."],
]
