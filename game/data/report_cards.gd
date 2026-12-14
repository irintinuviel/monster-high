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
		"levels": ["", "", "", "", "", ""]},
	"Clawd": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Werewolf",
		"levels": ["", "", "", "", "", ""]},
	"Clawdeen": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Werewolf",
		"levels": ["", "", "", "", "", ""]},
	"Cleo": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Mummy",
		"levels": ["", "", "", "", "", ""]},
	"Deuce": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Gorgon",
		"levels": ["", "", "", "", "", ""]},
	"Draculaura": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Vampire",
		"levels": ["", "", "", "", "", ""]},
	"Frankie": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Frankenstein's Monster",
		"levels": ["", "", "", "", "", ""]},
	"Ghoulia": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Zombie",
		"levels": ["", "", "", "", "", ""]},
	"Heath": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Fire Elemental",
		"levels": ["", "", "", "", "", ""]},
	"Jackson": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "???",
		"levels": ["", "", "", "", "", ""]},
	"Lagoona": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Sea Monster",
		"levels": ["", "", "", "", "", ""]},
	"Operetta": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Phantom",
		"levels": ["", "", "", "", "", ""]},
	"Rochelle": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Gargoyle",
		"levels": ["", "", "", "", "", ""]},
	"Scarah": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Banshee",
		"levels": ["", "", "", "", "", ""]},
	"Spectra": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Ghost",
		"levels": ["", "", "", "", "", ""]},
	"Toralei": {"age": "", "flaw": "", "likes": "", "dislikes": "", "type": "Werecat",
		"levels": ["", "", "", "", "", ""]},
}
