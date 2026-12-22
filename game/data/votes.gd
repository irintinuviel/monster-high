extends RefCounted
## Głosowanie na końcu rozprawy (game/ui/vote.gd). Start: sygnał "vote <id>" w osi czasu (Hud.vote).
##
## Pola głosowania:
##   title      podpis pod tabliczką VOTING TIME (odręcznie)
##   culprit    kto jest sprawcą; tylko głos na tę osobę jest dobry
##   absent     kto nie głosuje i nie ma go na kole (zmarli w tym rozdziale); dochodzą osoby
##              z GameState.trial_absent (zmarli z wcześniejszych rozpraw)
##   stray      głosy innych niż na sprawcę: {"kto głosuje": "na kogo"}; reszta głosuje na sprawcę
##   time       sekundy na oddanie głosu (domyślnie 30); koniec czasu = pomyłka
##   wrong_who  kto komentuje zły głos albo koniec czasu
##   wrong      co mówi przy złym głosie
##   music      nastrój muzyki z Hud.trial_music (puste = bez zmiany)

const VOTES := {
	"ch1": {
		"title": "Who attacked Lagoona?",
		"culprit": "Draculaura",
		"absent": ["Lagoona"],
		"stray": {},
		"time": 30,
		"wrong_who": "Clawdeen",
		"wrong": "Frankie, are you serious?! After everything we just worked out? Vote for the right ghoul!",
	},
}
