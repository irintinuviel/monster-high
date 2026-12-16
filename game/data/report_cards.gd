## Karty uczniów (Report Card w iCoffinie). Uzupełniaj tutaj; pusty tekst = "???".
##
## Zakładka 1 (zawsze widoczna): age, flaw (Freaky Flaw), likes, dislikes, type (Monster Type).
## levels: teksty zakładek 2..7. Zakładka N odblokowuje się, gdy poziom przyjaźni >= N-1.
##
## Poziom przyjaźni (0..6, tyle kawałków serca jest wypełnionych) to zmienna Dialogic
## friendship.<Imię>, np. w osi czasu:  set {friendship.Clawdeen} += 1

const MAX_LEVEL := 6

const CARDS := {
	"Abbey": {"age": "16", "flaw": "", "likes": "", "dislikes": "", "type": "Yeti", "height": "185",
		"levels": ["Abbey makes frost when she's thinking, angry or happy - mostly happy. Back in the mountains, her little mammoth Shiver is waiting for her. She swore that if she guards a door, nobody gets past.", "", "", "", "", ""]},
	"Clawd": {"age": "17", "flaw": "", "likes": "", "dislikes": "", "type": "Werewolf", "height": "190",
		"levels": ["Clawd is always hungry and can't sit still; back home he'd run laps in the woods to clear his head. Being locked in feels like a cage to him, and he has strong feelings about Monstromi.", "", "", "", "", ""]},
	"Clawdeen": {"age": "15", "flaw": "", "likes": "", "dislikes": "", "type": "Werewolf", "height": "168",
		"levels": ["Clawdeen dreams of opening her own boutique. She noticed how perfectly Frankie's seams are sewn - tiny, even and double-locked, the work of a real pro.", "", "", "", "", ""]},
	"Cleo": {"age": "5842", "flaw": "", "likes": "", "dislikes": "", "type": "Mummy", "height": "172",
		"levels": ["Back home Cleo had servants for everything. Secretly, she is hopeless at brushing her own hair - and she let Frankie help.", "", "", "", "", ""]},
	"Deuce": {"age": "16", "flaw": "", "likes": "", "dislikes": "", "type": "Gorgon", "height": "184",
		"levels": ["Deuce is a secret master chef. He counted everything in the pantry twice and is trying to make Draculaura's iron juice last.", "", "", "", "", ""]},
	"Draculaura": {"age": "1599", "flaw": "", "likes": "", "dislikes": "", "type": "Vampire", "height": "150",
		"levels": ["Draculaura is homesick and misses her dad. She has never managed to turn into a bat. Without her iron juice she gets dizzy.", "", "", "", "", ""]},
	"Frankie": {"age": "15 days", "flaw": "", "likes": "", "dislikes": "", "type": "Frankenstein's Monster", "height": "170",
		"levels": ["", "", "", "", "", ""]},
	"Ghoulia": {"age": "16", "flaw": "", "likes": "", "dislikes": "", "type": "Zombie", "height": "158",
		"levels": ["Ghoulia counted eleven cameras in the entrance hall alone. She believes every pattern has a weak spot - and she means to find this one.", "", "", "", "", ""]},
	"Heath": {"age": "15", "flaw": "", "likes": "", "dislikes": "", "type": "Fire Elemental", "height": "176",
		"levels": ["Heath tried to join Draculaura and Clawdeen at the pool 'for a swim'. Clawdeen threw him out. Fire plus water makes a lot of steam.", "", "", "", "", ""]},
	"Jackson": {"age": "16", "flaw": "", "likes": "", "dislikes": "", "type": "???", "height": "180",
		"levels": ["Jackson finds chemistry calming. Sometimes he loses whole hours and wakes up somewhere new, usually when things get loud. He asked Frankie to keep it a secret.", "", "", "", "", ""]},
	"Lagoona": {"age": "15", "flaw": "", "likes": "", "dislikes": "", "type": "Sea Monster", "height": "164",
		"levels": ["Lagoona snuck her little frogs into the pool room and keeps them by the drain. She visits them at night, when nobody else is around.", "", "", "", "", ""]},
	"Operetta": {"age": "16", "flaw": "", "likes": "", "dislikes": "", "type": "Phantom", "height": "168",
		"levels": ["Operetta grew up in the catacombs under an opera house. Music keeps her head straight; she says folks don't need to see your face to hear your voice.", "", "", "", "", ""]},
	"Rochelle": {"age": "415", "flaw": "", "likes": "", "dislikes": "", "type": "Gargoyle", "height": "175",
		"levels": ["Rochelle memorized the whole regulations. Gargoyles are guardians, and she worries there are too many doors and friends here to watch over alone.", "", "", "", "", ""]},
	"Scarah": {"age": "15", "flaw": "", "likes": "", "dislikes": "", "type": "Banshee", "height": "162",
		"levels": ["Scarah comes from the Highlands and loves quiet. Big crowds wear her out. She says Frankie is restful to be around.", "", "", "", "", ""]},
	"Spectra": {"age": "16", "flaw": "", "likes": "", "dislikes": "", "type": "Ghost", "height": "166",
		"levels": ["", "", "", "", "", ""]},
	"Toralei": {"age": "15", "flaw": "", "likes": "", "dislikes": "", "type": "Werecat", "height": "170",
		"levels": ["Toralei is bored stiff being locked in with 'goody-goodies and two werewolves'. She let Frankie stay - but she'll deny ever being nice.", "", "", "", "", ""]},
}
