## Karty uczniów (Report Card w iCoffinie). Uzupełniaj tutaj; pusty tekst = "???".
##
## Zakładka 1 (zawsze widoczna): age, flaw (Freaky Flaw), likes, dislikes, type (Monster Type).
## levels: teksty zakładek 2..7. Zakładka N odblokowuje się, gdy poziom przyjaźni >= N-1.
##
## Poziom przyjaźni (0..6, tyle kawałków serca jest wypełnionych) to zmienna Dialogic
## friendship.<Imię>, np. w osi czasu:  set {friendship.Clawdeen} += 1

const MAX_LEVEL := 6

const CARDS := {
	"Abbey": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Yeti",
		"levels": ["Abbey makes frost when she's thinking, angry or happy - mostly happy. Back in the mountains, her little mammoth Shiver is waiting for her. She swore that if she guards a door, nobody gets past.", "", "", "", "", ""]},
	"Clawd": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Werewolf",
		"levels": ["Clawd is always hungry and can't sit still; back home he'd run laps in the woods to clear his head. Being locked in feels like a cage to him, and he has strong feelings about Monstromi.", "", "", "", "", ""]},
	"Clawdeen": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Werewolf",
		"levels": ["Clawdeen dreams of opening her own boutique. She noticed how perfectly Frankie's seams are sewn - tiny, even and double-locked, the work of a real pro.", "", "", "", "", ""]},
	"Cleo": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Mummy",
		"levels": ["Back home Cleo had servants for everything. Secretly, she is hopeless at brushing her own hair - and she let Frankie help.", "", "", "", "", ""]},
	"Deuce": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Gorgon",
		"levels": ["Deuce is a secret master chef. He counted everything in the pantry twice and is trying to make Draculaura's iron juice last.", "", "", "", "", ""]},
	"Draculaura": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Vampire",
		"levels": ["Draculaura is homesick and misses her dad. She has never managed to turn into a bat. Without her iron juice she gets dizzy.", "", "", "", "", ""]},
	"Frankie": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Frankenstein's Monster",
		"levels": ["", "", "", "", "", ""]},
	"Ghoulia": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Zombie",
		"levels": ["Ghoulia counted eleven cameras in the entrance hall alone. She believes every pattern has a weak spot - and she means to find this one.", "", "", "", "", ""]},
	"Heath": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Fire Elemental",
		"levels": ["Heath tried to join Draculaura and Clawdeen at the pool 'for a swim'. Clawdeen threw him out. Fire plus water makes a lot of steam.", "", "", "", "", ""]},
	"Jackson": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "???",
		"levels": ["Jackson finds chemistry calming. Sometimes he loses whole hours and wakes up somewhere new, usually when things get loud. He asked Frankie to keep it a secret.", "", "", "", "", ""]},
	"Lagoona": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Sea Monster",
		"levels": ["Lagoona snuck her little frogs into the pool room and keeps them by the drain. She visits them at night, when nobody else is around.", "", "", "", "", ""]},
	"Operetta": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Phantom",
		"levels": ["Operetta grew up in the catacombs under an opera house. Music keeps her head straight; she says folks don't need to see your face to hear your voice.", "", "", "", "", ""]},
	"Rochelle": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Gargoyle",
		"levels": ["Rochelle memorized the whole regulations. Gargoyles are guardians, and she worries there are too many doors and friends here to watch over alone.", "", "", "", "", ""]},
	"Scarah": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Banshee",
		"levels": ["Scarah comes from the Highlands and loves quiet. Big crowds wear her out. She says Frankie is restful to be around.", "", "", "", "", ""]},
	"Spectra": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Ghost",
		"levels": ["", "", "", "", "", ""]},
	"Toralei": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Werecat",
		"levels": ["Toralei is bored stiff being locked in with 'goody-goodies and two werewolves'. She let Frankie stay - but she'll deny ever being nice.", "", "", "", "", ""]},
}
