## Karty uczniów (Report Card w iCoffinie). Uzupełniaj tutaj; pusty tekst = "???".
##
## Zakładka 1 (zawsze widoczna): age, type (Monster Type), height (cm, sama liczba), weight (kg, sama liczba),
## flaw (Freaky Flaw), likes, dislikes.
## levels: teksty zakładek 2..7. Zakładka N odblokowuje się, gdy poziom przyjaźni >= N-1.
##
## Poziom przyjaźni (0..6, tyle kawałków serca jest wypełnionych) to zmienna Dialogic
## friendship.<Imię>, np. w osi czasu:  set {friendship.Clawdeen} += 1

const MAX_LEVEL := 6

const CARDS := {
	"Abbey": {"age": "16", "flaw": "says exactly what she thinks, which can come off a little cold", "likes": "Cold", "dislikes": "Hot weather", "type": "Yeti", "height": "185", "weight": "82",
		"levels": ["Abbey makes frost when she's thinking, angry or happy - mostly happy. Back in the mountains, her little mammoth Shiver is waiting for her. She swore that if she guards a door, nobody gets past.", "", "", "", "", ""]},
	"Clawd": {"age": "17", "flaw": "he can't stay still", "likes": "Food", "dislikes": "Being cooped up, monsters who disrespect his family, losing", "type": "Werewolf", "height": "190", "weight": "88",
		"levels": ["Clawd is always hungry and can't sit still; back home he'd run laps in the woods to clear his head. Being locked in feels like a cage to him, and he has strong feelings about Monstromi.", "", "", "", "", ""]},
	"Clawdeen": {"age": "15", "flaw": "her fur grows so fast she has to shave constantly", "likes": "Fashion", "dislikes": "Monsters who don't speak their mind", "type": "Werewolf", "height": "168", "weight": "57",
		"levels": ["Clawdeen dreams of opening her own boutique. She noticed how perfectly Frankie's seams are sewn - tiny, even and double-locked, the work of a real pro.", "", "", "", "", ""]},
	"Cleo": {"age": "5842", "flaw": "she's terrified of the dark", "likes": "Shiny things", "dislikes": "Being ignored, monsters who don't do as she says", "type": "Mummy", "height": "172", "weight": "51",
		"levels": ["Back home Cleo had servants for everything. Secretly, she is hopeless at brushing her own hair - and she let Frankie help.", "", "", "", "", ""]},
	"Deuce": {"age": "16", "flaw": "without his shades, one look turns monsters to stone", "likes": "Cooking", "dislikes": "Monsters who judge before they know you, broken sunglasses, being stared at", "type": "Gorgon", "height": "184", "weight": "75",
		"levels": ["Deuce is a secret master chef. He counted everything in the pantry twice and is trying to make Draculaura's iron juice last.", "", "", "", "", ""]},
	"Draculaura": {"age": "1599", "flaw": "she has no reflection", "likes": "Romantic movies", "dislikes": "Garlic, the sun, monsters who assume vampires drink blood - she's a vegetarian", "type": "Vampire", "height": "150", "weight": "41",
		"levels": ["Draculaura is homesick and misses her dad. She has never managed to turn into a bat. Without her iron juice she gets dizzy.", "", "", "", "", ""]},
	"Frankie": {"age": "15 days", "flaw": "her seams come undone, and she sparks when she's nervous", "likes": "Everything about being alive", "dislikes": "Monsters who judge others for being different", "type": "Frankenstein's Monster", "height": "170", "weight": "62",
		"levels": ["", "", "", "", "", ""]},
	"Ghoulia": {"age": "16", "flaw": "moves slowly", "likes": "Puzzles", "dislikes": "slow internet, interruptions", "type": "Zombie", "height": "158", "weight": "49",
		"levels": ["Ghoulia counted eleven cameras in the entrance hall alone. She believes every pattern has a weak spot - and she means to find this one.", "", "", "", "", ""]},
	"Heath": {"age": "15", "flaw": "When he gets excited, nervous or eats something spicy, he bursts into flames.", "likes": "Pranks", "dislikes": "Cold weather, water balloons, being ignored", "type": "Fire Elemental", "height": "176", "weight": "66",
		"levels": ["Heath tried to join Draculaura and Clawdeen at the pool 'for a swim'. Clawdeen threw him out. Fire plus water makes a lot of steam.", "", "", "", "", ""]},
	"Jackson": {"age": "16", "flaw": "sometimes has no memory of where he's been", "likes": "Video games", "dislikes": "Music", "type": "???", "height": "180", "weight": "68",
		"levels": ["Jackson finds chemistry calming. Sometimes he loses whole hours and wakes up somewhere new, usually when things get loud. He asked Frankie to keep it a secret.", "", "", "", "", ""]},
	"Lagoona": {"age": "15", "flaw": "her skin dries out fast", "likes": "Surfing", "dislikes": "Pollution", "type": "Sea Monster", "height": "164", "weight": "55",
		"levels": ["Lagoona snuck her little frogs into the pool room and keeps them by the drain. She visits them at night, when nobody else is around.", "", "", "", "", ""]},
	"Operetta": {"age": "16", "flaw": "her singing voice can drive monsters mad", "likes": "Music", "dislikes": "Pop music", "type": "Phantom", "height": "168", "weight": "53",
		"levels": ["Operetta grew up in the catacombs under an opera house. Music keeps her head straight; she says folks don't need to see your face to hear your voice.", "", "", "", "", ""]},
	"Rochelle": {"age": "415", "flaw": "she's heavy and sinks like a stone", "likes": "Rules and regulations", "dislikes": "Rule breakers, pigeons", "type": "Gargoyle", "height": "175", "weight": "412",
		"levels": ["Rochelle memorized the whole regulations. Gargoyles are guardians, and she worries there are too many doors and friends here to watch over alone.", "", "", "", "", ""]},
	"Scarah": {"age": "15", "flaw": "she's painfully shy", "likes": "Poetry", "dislikes": "Big crowds", "type": "Banshee", "height": "162", "weight": "50",
		"levels": ["Scarah comes from the Highlands and loves quiet. Big crowds wear her out. She says Frankie is restful to be around.", "", "", "", "", ""]},
	"Spectra": {"age": "16", "flaw": "she can't resist a good secret - floating through walls makes it far too easy to overhear things.", "likes": "Writing her Ghostly Gossip blog, breaking news, her ghost ferret Rhuen", "dislikes": "Monsters who lie, being left out of the loop, sunlight on her chains", "type": "Ghost", "height": "166", "weight": "0",
		"levels": ["", "", "", "", "", ""]},
	"Toralei": {"age": "15", "flaw": "curiosity", "likes": "Mischief", "dislikes": "Water", "type": "Werecat", "height": "170", "weight": "52",
		"levels": ["Toralei is bored stiff being locked in with 'goody-goodies and two werewolves'. She let Frankie stay - but she'll deny ever being nice.", "", "", "", "", ""]},
}
