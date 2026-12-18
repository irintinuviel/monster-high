extends RefCounted
## Nonstop Debate: wypowiedzi uczniów i ich słabe punkty (ekran: game/ui/nonstop_debate.gd).
## Start w osi czasu Dialogic:  [signal arg="debate <id>"]
## Dialog czeka, aż gracz trafi właściwą Kulą Prawdy we właściwy punkt, potem idzie dalej
## (kolejne kwestie w osi czasu to reakcja Frankie na trafienie).
##
## Pola debaty:
##   "time"        sekundy na całą debatę (domyślnie 300); gdy się skończą, winną zostaje Frankie
##   "type"        "counter" = pomarańczowe słabe punkty (No, that's wrong!)
##                 "agree"   = niebieskie punkty zgody (I agree!)
##   "music"       (opcjonalnie) muzyka: heat (domyślnie), break, hope... (game/data/trial_music.gd)
##   "bullets"     id Kul Prawdy załadowanych na tę debatę (game/data/kule/*.tres)
##   "statements"  wypowiedzi w kolejności; po ostatniej debata zaczyna się od nowa
##
## Pola wypowiedzi:
##   "who"         kto mówi (kamera jedzie na jego mównicę)
##   "pose"        mina (opcjonalnie, nazwa portretu postaci)
##   "text"        tekst; <słowa> = punkt do strzelania (wabik - każda Kula to błąd)
##                 <słowa|id_kuli> = właściwy punkt i właściwa Kula (kilka Kul: <słowa|a,b>)
##                 <a:słowa> / <c:słowa> = punkt zgody / sprzeciwu wbrew typowi debaty
##   "noise"       (opcjonalnie) różowy szept, który osłania słaby punkt: najpierw trzeba go zestrzelić (+2 s)
##   "wrong"       (opcjonalnie) co mówi ta osoba, gdy Frankie strzeli tu źle
##   "wrong_who"   (opcjonalnie) kto inny ma to powiedzieć
##
## Gdy Frankie się pomyli: mówiący zwraca jej uwagę, Frankie odpowiada, ekran się trzęsie
## i traci kawałek serca (GameState.trial_hp). Debata zaczyna się od pierwszej wypowiedzi.

const DEBATES := {
	"ch1_intro": {
		"type": "counter",
		"bullets": ["ch1_raport", "ch1_sok", "ch1_butelki"],
		"statements": [
			{"who": "Clawdeen", "pose": "angry",
				"text": "Somebody in this circle did it, and I say we start with <whoever was near the pool>!",
				"noise": "It wasn't me!"},
			{"who": "Deuce", "pose": "defensive",
				"text": "Whoa, whoa! Why is everybody looking at me?!"},
			{"who": "Cleo", "pose": "haughty",
				"text": "Because you <practically live in the locker room> next to it, Deuce."},
			{"who": "Draculaura", "pose": "nervous",
				"text": "Please, everyone... we have to stay calm!"},
			{"who": "Toralei", "pose": "smirk",
				"text": "Calm? Purr-lease. This is the most fun I've had all week."},
			{"who": "Ghoulia", "pose": "thinking",
				"text": "<Nobody has an alibi yet>. Guessing won't change that.",
				"noise": "Is she right...?"},
			{"who": "Lagoona",
				"text": "Ghoulia's right, mates! We've got to look at the evidence first!"},
			{"who": "Heath",
				"text": "Uh... <do we even HAVE any evidence|ch1_raport>?",
				"noise": "Seriously, Heath?",
				"wrong": "Huh? I asked if we have evidence, Frankie. That's not an answer."},
		],
	},
	# druga debata rozdziału 1: niebieskie punkty zgody
	"ch1_agree": {
		"type": "agree",
		"music": "break",
		"bullets": ["ch1_raport", "ch1_sok", "ch1_butelki"],
		"statements": [
			{"who": "Heath",
				"text": "Okay, so what happened to her? <Maybe she drowned>?",
				"wrong": "Wait, you're agreeing with me? Even I don't think that makes sense."},
			{"who": "Toralei", "pose": "smirk",
				"text": "Please. <She slipped and fell>. Case closed, can we go now?"},
			{"who": "Draculaura", "pose": "nervous",
				"text": "Don't talk about her like that..."},
			{"who": "Ghoulia", "pose": "thinking",
				"text": "She did not drown. <The cause of death was a head injury|ch1_raport>.",
				"noise": "That's awful..."},
			{"who": "Clawdeen", "pose": "serious",
				"text": "Then <somebody must have seen something>. Start talking!"},
		],
	},
	# przykład debaty z niebieskimi punktami zgody (oś czasu dialogs/trial/trial_demo.dtl)
	"demo_agree": {
		"type": "agree",
		"bullets": ["ch1_raport", "ch1_sok", "ch1_butelki"],
		"statements": [
			{"who": "Clawdeen", "pose": "serious",
				"text": "Whatever happened, it happened <somewhere near the pool>."},
			{"who": "Ghoulia", "pose": "thinking",
				"text": "<Two bottles of iron juice|ch1_butelki> are missing from the kitchen."},
			{"who": "Heath",
				"text": "Maybe <somebody was just really thirsty>?"},
			{"who": "Cleo", "pose": "haughty",
				"text": "Don't be absurd. <Nobody even drinks that stuff>."},
		],
	},
}

## Co mówi osoba, w której punkt Frankie strzeliła źle (gdy wypowiedź nie ma pola "wrong").
const WRONG_LINES := [
	"Huh? That makes no sense, Frankie.",
	"What does that have to do with anything?",
	"Frankie... that's not even close.",
	"Wait, how is that supposed to prove anything?",
]

## Odpowiedź Frankie po błędzie (wtedy ekran się trzęsie i traci kawałek serca).
## Myśli Frankie, gdy wszystkie wypowiedzi przeleciały bez trafienia (debata stoi do kliknięcia).
const THINK_LINES := [
	"Hmm... I need to think this through again.",
	"Something in there doesn't add up. Let me listen one more time.",
	"I missed it... Come on, Frankie, focus!",
]

## Scena po utracie wszystkich serc albo po końcu czasu: [kto, mina, nagranie, tekst] albo [kto, mina, nagranie, "vote", tekst].
const DEFEAT_LINES := [
	["Monstromi", "laugh", "res://audio/voice/MON/MON_PUHUHU_6.wav",
		"Puhuhu... Would you look at that! Not a single monster in this room believes you anymore, Frankie!"],
	["Monstromi", "amused", "res://audio/voice/MON/MON_NOW_THEN.wav",
		"Everyone's already decided YOU did it. So why drag this out? Let's skip straight to the vote!"],
	["Monstromi", "cheer", "", "vote",
		"And the monster with the most votes is... Frankie Stein! Wasn't that easy?"],
	["Monstromi", "scary", "res://audio/voice/MON/MON_BZZZZT.wav",
		"Buuut... bzzzt! Wrong answer! You voted for the wrong monster!"],
	["Monstromi", "threatening", "res://audio/voice/MON/MON_PUNISHMENT_IS_WAITING_FOR_YOU.wav",
		"That means the real culprit graduates and goes home... and the rest of you get punished! Ahahaha!"],
]
## Odpowiedź Frankie po wybraniu "Yes" przy "Would you like to try again?".
const NEVER_GIVE_UP := "We'll never give up!"
const NEVER_GIVE_UP_VOICE := ""

const FRANKIE_LINES := [
	"Ugh... that came out all wrong.",
	"Wait, no... that's not what I meant!",
	"Okay... think, Frankie. Think!",
]
## Nagrania do kwestii z FRANKIE_LINES (ta sama kolejność).
const FRANKIE_VOICES := [
	"res://audio/voice/FRA/FRA_DISAPPOINTED.wav",
	"res://audio/voice/FRA/FRA_SAD.wav",
	"res://audio/voice/FRA/FRA_NEDD_TO_THINK.wav",
]
