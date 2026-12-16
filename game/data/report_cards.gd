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
	"Abbey": {"age": "16", "flaw": "Abbey says exactly what she thinks, which can come off a little cold. When she's upset, everything around her ices over.", "likes": "Snowboarding, the mountains, her pet mammoth Shiver, honest monsters", "dislikes": "Hot weather, monsters who don't say what they mean, the sun", "type": "Yeti", "height": "185", "weight": "82",
		"levels": ["Abbey makes frost when she's thinking, angry or happy - mostly happy. Back in the mountains, her little mammoth Shiver is waiting for her. She swore that if she guards a door, nobody gets past.", "", "", "", "", ""]},
	"Clawd": {"age": "17", "flaw": "He's a big softie who can't stay still - and he sheds. A lot.", "likes": "Casketball, Fearball, food (lots of it), looking out for his sisters", "dislikes": "Being cooped up, monsters who disrespect his family, losing", "type": "Werewolf", "height": "190", "weight": "88",
		"levels": ["Clawd is always hungry and can't sit still; back home he'd run laps in the woods to clear his head. Being locked in feels like a cage to him, and he has strong feelings about Monstromi.", "", "", "", "", ""]},
	"Clawdeen": {"age": "15", "flaw": "Her fur grows so fast she has to pluck and shave constantly - and on a full moon, forget it.", "likes": "Fashion design, shopping, fierce outfits, standing up for her friends", "dislikes": "Monsters who don't speak their mind, being told her style is 'too much', her brothers in her closet", "type": "Werewolf", "height": "168", "weight": "57",
		"levels": ["Clawdeen dreams of opening her own boutique. She noticed how perfectly Frankie's seams are sewn - tiny, even and double-locked, the work of a real pro.", "", "", "", "", ""]},
	"Cleo": {"age": "5842", "flaw": "She's terrified of the dark - and if her wraps snag, they start to unravel at the worst moments.", "likes": "Fearleading (as captain), gold and jewels, being the center of attention, her snake Hissette", "dislikes": "Being ignored, sand in her wraps, monsters who don't do as she says", "type": "Mummy", "height": "172", "weight": "51",
		"levels": ["Back home Cleo had servants for everything. Secretly, she is hopeless at brushing her own hair - and she let Frankie help.", "", "", "", "", ""]},
	"Deuce": {"age": "16", "flaw": "Without his shades, one look turns monsters to stone - so the shades never come off.", "likes": "Cooking, casketball, skateboarding, his pet rat Perseus", "dislikes": "Monsters who judge before they know you, broken sunglasses, being stared at", "type": "Gorgon", "height": "184", "weight": "75",
		"levels": ["Deuce is a secret master chef. He counted everything in the pantry twice and is trying to make Draculaura's iron juice last.", "", "", "", "", ""]},
	"Draculaura": {"age": "1599", "flaw": "She has no reflection, so she relies on her friends to tell her how she looks. She also faints at the sight of blood.", "likes": "Pink, hearts, fashion, her bat Count Fabulous, a good cry at a romantic movie", "dislikes": "Garlic, the sun, monsters who assume vampires drink blood - she's a vegetarian", "type": "Vampire", "height": "150", "weight": "41",
		"levels": ["Draculaura is homesick and misses her dad. She has never managed to turn into a bat. Without her iron juice she gets dizzy.", "", "", "", "", ""]},
	"Frankie": {"age": "15 days", "flaw": "Her seams come undone when she gets excited - and she sparks when she's nervous.", "likes": "Meeting new monsters, fashion, her pet Watzit, everything about being alive", "dislikes": "Monsters who judge others for being different, being called 'new'", "type": "Frankenstein's Monster", "height": "170", "weight": "62",
		"levels": ["", "", "", "", "", ""]},
	"Ghoulia": {"age": "16", "flaw": "Zombies move slowly - she's brilliant, but nobody's waiting for her to finish a sentence.", "likes": "Dead Fast comics, studying, puzzles, her owl Sir Hoots-a-Lot", "dislikes": "Monsters who think zombies are dumb, slow internet, interruptions", "type": "Zombie", "height": "158", "weight": "49",
		"levels": ["Ghoulia counted eleven cameras in the entrance hall alone. She believes every pattern has a weak spot - and she means to find this one.", "", "", "", "", ""]},
	"Heath": {"age": "15", "flaw": "When he gets excited, nervous or eats something spicy, he bursts into flames.", "likes": "Pranks, spicy food, practical jokes, making everyone laugh", "dislikes": "Cold weather, water balloons, being ignored", "type": "Fire Elemental", "height": "176", "weight": "66",
		"levels": ["Heath tried to join Draculaura and Clawdeen at the pool 'for a swim'. Clawdeen threw him out. Fire plus water makes a lot of steam.", "", "", "", "", ""]},
	"Jackson": {"age": "16", "flaw": "Sometimes he loses hours at a time and has no memory of where he's been.", "likes": "Video games, chemistry, reading, a quiet afternoon", "dislikes": "Loud music, being called boring, monsters who think normies don't belong", "type": "???", "height": "180", "weight": "68",
		"levels": ["Jackson finds chemistry calming. Sometimes he loses whole hours and wakes up somewhere new, usually when things get loud. He asked Frankie to keep it a secret.", "", "", "", "", ""]},
	"Lagoona": {"age": "15", "flaw": "Her skin dries out fast - she has to stay hydrated or she starts to crack.", "likes": "Swimming, surfing, the ocean, saving the environment, her piranha Neptuna", "dislikes": "Pollution, litter, dry heat, monsters who waste water", "type": "Sea Monster", "height": "164", "weight": "55",
		"levels": ["Lagoona snuck her little frogs into the pool room and keeps them by the drain. She visits them at night, when nobody else is around.", "", "", "", "", ""]},
	"Operetta": {"age": "16", "flaw": "Her singing voice can drive monsters mad, so she has to be careful who's listening. And she's got a temper.", "likes": "Rockabilly music, singing, writing songs, her spider Memphis 'Daddy-O' Longlegs", "dislikes": "Monsters who judge a ghoul by her face, pop music, being told to calm down", "type": "Phantom", "height": "168", "weight": "53",
		"levels": ["Operetta grew up in the catacombs under an opera house. Music keeps her head straight; she says folks don't need to see your face to hear your voice.", "", "", "", "", ""]},
	"Rochelle": {"age": "415", "flaw": "She's made of granite - heavy, sturdy, and a hazard to anything breakable. She also sinks like a stone.", "likes": "Rules and regulations, Scaris, protecting her friends, her griffin Roux", "dislikes": "Rule breakers, pigeons, things that crack", "type": "Gargoyle", "height": "175", "weight": "412",
		"levels": ["Rochelle memorized the whole regulations. Gargoyles are guardians, and she worries there are too many doors and friends here to watch over alone.", "", "", "", "", ""]},
	"Scarah": {"age": "15", "flaw": "She's painfully shy - in a crowd she'd rather fade into the background.", "likes": "Peace and quiet, tea, the Scottish Highlands, poetry", "dislikes": "Gossip, big crowds, loud noises", "type": "Banshee", "height": "162", "weight": "50",
		"levels": ["Scarah comes from the Highlands and loves quiet. Big crowds wear her out. She says Frankie is restful to be around.", "", "", "", "", ""]},
	"Spectra": {"age": "16", "flaw": "She can't resist a good secret - floating through walls makes it far too easy to overhear things.", "likes": "Writing her Ghostly Gossip blog, breaking news, her ghost ferret Rhuen", "dislikes": "Monsters who lie, being left out of the loop, sunlight on her chains", "type": "Ghost", "height": "166", "weight": "0",
		"levels": ["", "", "", "", "", ""]},
	"Toralei": {"age": "15", "flaw": "Curiosity really is her weakness - and she'll always land on her feet, even when she shouldn't.", "likes": "Mischief, scheming, her saber-tooth tiger Sweet Fang, getting her way", "dislikes": "Werewolves, rules, being told what to do, water", "type": "Werecat", "height": "170", "weight": "52",
		"levels": ["Toralei is bored stiff being locked in with 'goody-goodies and two werewolves'. She let Frankie stay - but she'll deny ever being nice.", "", "", "", "", ""]},
}
