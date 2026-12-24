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

## Pozostała muzyka z audio/music: sekunda, w której utwór zaczyna cichnąć.
## Tam płynnie przechodzi w swój początek, więc gra w kółko bez wyciszenia i ciszy na końcu.
## Nowy utwór: plik do audio/music, w Godocie Import -> Loop, i tu jego sekunda (bez wpisu: pętla od końca pliku).
const LOOPS := {
	"1-03.-Rise-of-the-Ultimates.mp3": 226.3,
	"1-04.-EXISAL-TRIBE.mp3": 266.6,
	"1-05-Beautiful-Death.ogg": 327.4,
	"1-07.-Monstromi-After-Class.mp3": 163.7,
	"1-07.-Our-Class-Trial.mp3": 101.7,
	"1-07.-Re-Beautiful-Morning.ogg": 175.8,
	"1-08.-Class-Trial-Dawn-Edition-Vol3.mp3": 297.4,
	"1-09-100-Mile-Junk-Food-Dash.ogg": 249.3,
	"1-09.-Homicide.ogg": 265.7,
	"1-10.-Become-Friends.mp3": 247.7,
	"1-10.-Class-Trial-Resurrection-Edition.mp3": 243.8,
	"1-11.-Nightmare-in-the-Locker.mp3": 223.5,
	"1-12.-Beautiful-Lie.mp3": 251.5,
	"1-13.-Dead-Body-Found-A.mp3": 14.4,
	"1-14.-V3-Argument-_Turn-Up-the-Heat_.mp3": 287.9,
	"1-16.-Living-in-a-Lazy-Parallel-World.mp3": 230.5,
	"1-18.-Cool-Morning.mp3": 187.4,
	"2-03.-Finding-Peace-Party.mp3": 230.7,
	"2-08.-Hope-Searching.mp3": 494.1,
	"2-09.-Argument-Cross-Sword.mp3": 164.6,
	"2-13.-Heartless-Journey.mp3": 134.3,
	"2-17.-Wonderful-Story.mp3": 146.0,
}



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
	return LOOPS.get(path.get_file(), 0.0)
