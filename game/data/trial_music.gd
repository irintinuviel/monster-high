extends RefCounted
## Muzyka na rozprawie. Zmienia się sama:
##   ekran przygotowań -> "prep", wejście na salę -> "dawn", debata -> "heat", anagram -> "anagram", walka z culpritem -> "clash",
##   ważne odkrycie (trial insight) -> "breakthrough", przegrana -> "despair".
## Trafienie w debacie i ułożony anagram uciszają muzykę, a po BREAK! / COMPLETE! wraca temat rozmowy.
## Ręcznie w osi czasu:  [signal arg="trial music <nazwa>"]   albo   trial music stop
## Własna muzyka jednej debaty, pytania albo anagramu: pole "music" w debates.gd / questions.gd.
##   nazwa -> [plik, sekunda, w której kończy się muzyka (dalej jest wyciszenie i cisza)]
## W tej sekundzie utwór płynnie przechodzi w swój początek.

const DIR := "res://audio/music/trial/"
const MOODS := {
	"prep": [DIR + "underground_trial.mp3", 101.0],
	# tematy rozmowy: ostatni z nich wraca po debatach
	"dawn": ["res://audio/music/1-08.-Class-Trial-Dawn-Edition-Vol3.mp3", 299.0],      # początek rozprawy
	"sun": [DIR + "class_trial_sun.mp3", 267.5],                                       # zbliżamy się do prawdy
	"resurrection": [DIR + "class_trial_resurrection.mp3", 167.0],                     # zwrot akcji, końcówka
	# próby
	"heat": ["res://audio/music/1-14.-V3-Argument-_Turn-Up-the-Heat_.mp3", 287.0],
	"break": [DIR + "argument_break.mp3", 163.0],
	"hope": [DIR + "argument_hope_vs_despair.mp3", 196.5],
	"anagram": [DIR + "anagram_net.mp3", 138.0],
	"clash": [DIR + "hyper_new_aa.mp3", 230.0],                                        # walka z culpritem
	"closing": [DIR + "closing_argument.mp3", 320.0],                                  # podsumowanie zbrodni
	# chwile
	"breakthrough": [DIR + "new_world_order.mp3", 250.5],
	"monstromi": [DIR + "monstromi_lesson.mp3", 217.5],
	"despair": [DIR + "despair_searching.mp3", 253.0],
}
const TALK := ["dawn", "sun", "resurrection"]


## Tempo utworów, przy których można walczyć (game/ui/trial_fight.gd):
## [uderzenia na minutę, sekunda pierwszego uderzenia] - zmierzone z plików.
const TEMPO := {
	"clash": [150.0, 0.384],
	"hope": [145.01, 0.201],
	"break": [135.01, 0.330],
	"breakthrough": [162.006, 0.138],
	"closing": [162.002, 0.307],
}


## Gdzie kończy się muzyka w tym pliku; 0 = zwykły utwór.
static func end_of(path: String) -> float:
	for m in MOODS.values():
		if m[0] == path:
			return m[1]
	return 0.0
