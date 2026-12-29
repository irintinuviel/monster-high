# Prezenty - lista do edycji

Ten plik jest źródłem listy prezentów w grze. Po zmianach uruchom:

    python tools/presents_sync.py

Skrypt przepisze go do `game/data/presents.gd` (nazwy, opisy) i `game/data/gifts.gd` (gusta).
Lista zwykłych prezentów i gusta: "Monster High lista prezentów" (PDF), 81 prezentów.

Zasady:
- Każdy prezent zaczyna się od `### numer Nazwa` (nazwa po angielsku, tak jak w grze).
- `id` - małe litery i podkreślenia; obrazek: `art/presents/<id>.png`. Nie zmieniaj id, jeśli prezent jest już użyty w dialogach.
- `opis` - po angielsku, jedno-dwa zdania.
- `kocha`, `lubi`, `nie lubi`, `nienawidzi` - imiona po przecinku (puste = nikt). Kogo nie ma = OK.
- Każda postać: 3 kocha, 4 lubi, 3 nie lubi, 2 nienawidzi.
- Postacie: Abbey, Clawd, Clawdeen, Cleo, Deuce, Draculaura, Ghoulia, Heath, Jackson, Lagoona, Operetta, Rochelle, Scarah, Toralei, a także Spectra i Holt (mają gusta, choć nie ma ich jeszcze w wolnym czasie).
- Kocha / lubi / OK: reakcja, potem event i fragment przyjaźni. Nie lubi / nienawidzi: sama reakcja, bez eventu, a tura wolnego czasu przepada.
- Prezenty specjalne (na końcu) nie wypadają z automatu; daje się je w osi czasu: `[signal arg="present <id>"]`.

## Prezenty zwykłe (automat w sklepie)


<!-- Jedzenie i picie -->

### 001 Angel Food Cake
- id: angel_food_cake
- opis: So light that you have to hold it down.
- kocha: Spectra
- lubi: 
- nie lubi: 
- nienawidzi: 

### 002 Bag of Fries
- id: bag_of_fries
- opis: Still warm. Nobody knows where they came from, and nobody's asking.
- kocha: Ghoulia
- lubi: Clawd
- nie lubi: 
- nienawidzi: 

### 003 Bag of Marshmallows
- id: bag_of_marshmallows
- opis: Best toasted. Second best eaten in the dark before anybody notices.
- kocha: Heath
- lubi: 
- nie lubi: 
- nienawidzi: 

### 004 Bottle of Hot Sauce
- id: bottle_of_hot_sauce
- opis: The label is mostly warnings.
- kocha: Heath
- lubi: Deuce, Holt
- nie lubi: Abbey
- nienawidzi: 

### 005 Box of Sushi
- id: box_of_sushi
- opis: Twelve pieces. It comes with a very small plastic hedge.
- kocha: Lagoona
- lubi: Abbey
- nie lubi: Draculaura
- nienawidzi: 

### 006 Bunch of Grapes
- id: bunch_of_grapes
- opis: Peeling them is extra.
- kocha: Cleo
- lubi: Draculaura
- nie lubi: 
- nienawidzi: 

### 007 Extra-Hot Wings
- id: extra_hot_wings
- opis: They come with a form that you have to sign.
- kocha: Holt
- lubi: 
- nie lubi: 
- nienawidzi: 

### 008 Flask of Coddie
- id: flask_of_coddie
- opis: A thick, warm stew. It smells of somebody else's grandmother.
- kocha: Scarah
- lubi: 
- nie lubi: 
- nienawidzi: 

### 009 Fried Peanut Butter and Banana Sandwich
- id: fried_peanut_butter_and_banana_sandwich
- opis: It's a lot. It knows that it's a lot.
- kocha: Operetta
- lubi: Clawd
- nie lubi: 
- nienawidzi: 

### 010 Hard Rock Candy
- id: hard_rock_candy
- opis: Harder than it sounds. It chipped the bowl.
- kocha: Rochelle
- lubi: 
- nie lubi: 
- nienawidzi: 

### 011 Instant Noodles
- id: instant_noodles
- opis: Ready in three minutes. Sorry about it for thirty.
- kocha: 
- lubi: 
- nie lubi: Cleo
- nienawidzi: Deuce

### 012 Jar of Olives
- id: jar_of_olives
- opis: Green ones, with the stones in. They look back at you.
- kocha: Deuce
- lubi: 
- nie lubi: 
- nienawidzi: 

### 013 Macaroni and Cheese
- id: macaroni_and_cheese
- opis: A yellow hug in a box.
- kocha: Jackson
- lubi: 
- nie lubi: 
- nienawidzi: 

### 014 Pot of Herbal Tea
- id: pot_of_herbal_tea
- opis: Mint, mostly. It's good for nerves, and for having something to hold.
- kocha: 
- lubi: Lagoona, Scarah
- nie lubi: 
- nienawidzi: 

### 015 Rare Steak
- id: rare_steak
- opis: Very rare. It's only been told about the fire.
- kocha: Clawdeen, Clawd
- lubi: 
- nie lubi: 
- nienawidzi: Draculaura

### 016 Tin of Anchovies
- id: tin_of_anchovies
- opis: Small, salty and opened with a key.
- kocha: Toralei
- lubi: 
- nie lubi: 
- nienawidzi: 

### 017 Vanilla Milkshake
- id: vanilla_milkshake
- opis: Thick enough to stand the straw up in.
- kocha: 
- lubi: Toralei
- nie lubi: 
- nienawidzi: 

### 018 Yak Cheese
- id: yak_cheese
- opis: It's travelled a long way, and it would like you to know that.
- kocha: Abbey
- lubi: 
- nie lubi: 
- nienawidzi: 


<!-- Moda i uroda -->

### 019 Coconut Conditioner
- id: coconut_conditioner
- opis: Smells like a holiday that somebody else went on.
- kocha: 
- lubi: Clawdeen, Clawd
- nie lubi: 
- nienawidzi: 

### 020 Fashion Magazine
- id: fashion_magazine
- opis: "Forty Looks for Under Forty Moans." Most of the pages are adverts for bags.
- kocha: Clawdeen
- lubi: Cleo
- nie lubi: 
- nienawidzi: 

### 021 Flea Collar
- id: flea_collar
- opis: Adjustable. That doesn't help.
- kocha: 
- lubi: 
- nie lubi: 
- nienawidzi: Clawdeen, Clawd, Toralei

### 022 Frilly Parasol
- id: frilly_parasol
- opis: Black lace, pink ribbon. Keeps off the sun and most conversations.
- kocha: Draculaura
- lubi: Lagoona
- nie lubi: 
- nienawidzi: 

### 023 Gold Bangle
- id: gold_bangle
- opis: Heavy, shiny and slightly too big for anybody modest.
- kocha: Cleo
- lubi: Clawdeen
- nie lubi: Spectra
- nienawidzi: 

### 024 Hair Dryer
- id: hair_dryer
- opis: Three settings: warm, hot and desert.
- kocha: 
- lubi: Clawdeen, Operetta
- nie lubi: Lagoona
- nienawidzi: Abbey

### 025 Pocket Mirror
- id: pocket_mirror
- opis: Small and round. It only tells the truth.
- kocha: 
- lubi: Cleo, Heath
- nie lubi: Draculaura
- nienawidzi: Deuce

### 026 Seaweed Hand Cream
- id: seaweed_hand_cream
- opis: For very dry skin. Smells like low tide, in a good way.
- kocha: Lagoona
- lubi: 
- nie lubi: 
- nienawidzi: 

### 027 Second-Hand Sweater
- id: second_hand_sweater
- opis: Soft at the elbows. Somebody's sewn a name into it, and it isn't yours.
- kocha: 
- lubi: Jackson
- nie lubi: Cleo, Holt
- nienawidzi: Clawdeen

### 028 Spare Sunglasses
- id: spare_sunglasses
- opis: You can never have only one pair.
- kocha: Deuce
- lubi: Draculaura, Operetta
- nie lubi: 
- nienawidzi: 

### 029 Spool of Gold Thread
- id: spool_of_gold_thread
- opis: Fine as hair, and strong enough to hang a door on.
- kocha: Clawdeen
- lubi: Cleo
- nie lubi: 
- nienawidzi: 

### 030 Velvet Hair Bow
- id: velvet_hair_bow
- opis: Very soft and very, very pink.
- kocha: Draculaura
- lubi: Clawdeen
- nie lubi: 
- nienawidzi: 


<!-- Książki i nauka -->

### 031 "Any Accent in a Day"
- id: any_accent_in_a_day
- opis: Chapter one: "How to Offend Six Countries before Lunch".
- kocha: 
- lubi: 
- nie lubi: Operetta
- nienawidzi: Scarah

### 032 Book of Chat-Up Lines
- id: book_of_chat_up_lines
- opis: Two hundred pages. None of them has ever worked.
- kocha: Heath
- lubi: 
- nie lubi: Cleo, Abbey
- nienawidzi: 

### 033 Book of Folk Tales
- id: book_of_folk_tales
- opis: Everybody in it was warned, and nobody listened.
- kocha: Scarah
- lubi: Spectra
- nie lubi: 
- nienawidzi: 

### 034 Book of Unsolved Puzzles
- id: book_of_unsolved_puzzles
- opis: There aren't any answers in the back. There's only an apology.
- kocha: Ghoulia
- lubi: Jackson
- nie lubi: 
- nienawidzi: 

### 035 Chemistry Set
- id: chemistry_set
- opis: Ages twelve and up. Eyebrows not included.
- kocha: Jackson
- lubi: Ghoulia
- nie lubi: Operetta
- nienawidzi: 

### 036 Deadfast Comic
- id: deadfast_comic
- opis: The world's fastest zombie, in his slowest issue so far.
- kocha: Ghoulia
- lubi: Jackson
- nie lubi: 
- nienawidzi: 

### 037 "Fact or Fib?"
- id: fact_or_fib
- opis: Five hundred questions. It's very smug about the answers.
- kocha: 
- lubi: Ghoulia
- nie lubi: 
- nienawidzi: Spectra

### 038 Fountain Pen
- id: fountain_pen
- opis: Blue ink. It makes everything that you write look like you meant it.
- kocha: Jackson
- lubi: Spectra
- nie lubi: Holt
- nienawidzi: 

### 039 "Fractions for Beginners"
- id: fractions_for_beginners
- opis: With a smiling pizza on the cover.
- kocha: 
- lubi: 
- nie lubi: 
- nienawidzi: Clawd

### 040 Geometry Set
- id: geometry_set
- opis: A ruler, a compass and a protractor. All the angles are covered.
- kocha: 
- lubi: Cleo, Ghoulia, Abbey
- nie lubi: Heath, Toralei, Spectra
- nienawidzi: 

### 041 School Rulebook
- id: school_rulebook
- opis: Four hundred pages. Page one: "No running." Page two: "No, really."
- kocha: 
- lubi: Rochelle
- nie lubi: Deuce, Holt
- nienawidzi: Operetta

### 042 Somebody's Lost Diary
- id: somebodys_lost_diary
- opis: It's got a little lock. The lock's open. That isn't your fault.
- kocha: Spectra
- lubi: Toralei
- nie lubi: Rochelle, Scarah
- nienawidzi: 

### 043 Typewriter Ribbon
- id: typewriter_ribbon
- opis: Black and red. Every word on it has already been typed once.
- kocha: Spectra
- lubi: 
- nie lubi: 
- nienawidzi: 

### 044 Vegan Cookbook
- id: vegan_cookbook
- opis: "Ninety-Nine Things to Do with a Beetroot."
- kocha: Draculaura
- lubi: Deuce
- nie lubi: Clawdeen, Clawd
- nienawidzi: 

### 045 World Atlas
- id: world_atlas
- opis: Some of the countries have been coloured in by hand.
- kocha: 
- lubi: Ghoulia
- nie lubi: Draculaura
- nienawidzi: 


<!-- Muzyka i scena -->

### 046 Blank Music Book
- id: blank_music_book
- opis: Empty lines from cover to cover. It's waiting.
- kocha: Operetta
- lubi: Scarah
- nie lubi: 
- nienawidzi: 

### 047 Easy Listening Album
- id: easy_listening_album
- opis: Forty minutes of nothing in particular, on a saxophone.
- kocha: 
- lubi: 
- nie lubi: 
- nienawidzi: Operetta, Holt

### 048 Pair of Earmuffs
- id: pair_of_earmuffs
- opis: Fluffy, green and wonderfully quiet inside.
- kocha: Scarah
- lubi: 
- nie lubi: Operetta
- nienawidzi: Holt

### 049 Party Mixtape
- id: party_mixtape
- opis: The label says "LOUD SIDE" on both sides.
- kocha: Holt
- lubi: Operetta
- nie lubi: 
- nienawidzi: Jackson

### 050 Theatre Mask
- id: theatre_mask
- opis: Half of it's laughing. The other half's missing.
- kocha: 
- lubi: Toralei, Operetta
- nie lubi: Abbey
- nienawidzi: 

### 051 Vintage Record
- id: vintage_record
- opis: It crackles before every song, as if it was clearing its throat.
- kocha: Operetta
- lubi: Holt
- nie lubi: Jackson
- nienawidzi: 

### 052 Wireless Speaker
- id: wireless_speaker
- opis: Small enough for a pocket, loud enough for a complaint.
- kocha: Holt
- lubi: 
- nie lubi: Scarah
- nienawidzi: Jackson


<!-- Sport i zabawa -->

### 053 Ball of String
- id: ball_of_string
- opis: It's string. In a ball. It's oddly hard to look away.
- kocha: Toralei
- lubi: 
- nie lubi: 
- nienawidzi: 

### 054 Casketball
- id: casketball
- opis: Regulation size. It's been signed by nobody famous.
- kocha: Clawd
- lubi: Deuce, Jackson
- nie lubi: 
- nienawidzi: 

### 055 Dodgeball
- id: dodgeball
- opis: It's only fun for the person holding it.
- kocha: 
- lubi: 
- nie lubi: Ghoulia, Spectra, Jackson
- nienawidzi: 

### 056 Firecrackers
- id: firecrackers
- opis: "Light, throw, run." Somebody's underlined "run".
- kocha: 
- lubi: Heath, Holt
- nie lubi: 
- nienawidzi: Rochelle

### 057 Fortune Cards
- id: fortune_cards
- opis: Every card in the pack looks a bit like bad news.
- kocha: 
- lubi: Spectra
- nie lubi: Ghoulia
- nienawidzi: Scarah

### 058 Second-Place Medal
- id: second_place_medal
- opis: Silver. It's very nice. Everybody says so, in that voice.
- kocha: 
- lubi: 
- nie lubi: Clawd
- nienawidzi: Cleo

### 059 Snowboard Wax
- id: snowboard_wax
- opis: Smells of pine and broken bones.
- kocha: Abbey
- lubi: Heath
- nie lubi: 
- nienawidzi: 

### 060 Squeaky Dog Toy
- id: squeaky_dog_toy
- opis: A rubber bone. It goes "eep".
- kocha: 
- lubi: Clawd
- nie lubi: Deuce
- nienawidzi: Toralei

### 061 Surprise Party Kit
- id: surprise_party_kit
- opis: Hats, streamers and a banner that says "GOTCHA!"
- kocha: 
- lubi: Draculaura
- nie lubi: Rochelle
- nienawidzi: Ghoulia

### 062 Swimming Goggles
- id: swimming_goggles
- opis: They leave a ring round your eyes for two days.
- kocha: 
- lubi: Lagoona
- nie lubi: Heath, Rochelle
- nienawidzi: 

### 063 Tennis Ball
- id: tennis_ball
- opis: Very green and very bouncy. Your hand wants to throw it.
- kocha: Clawd
- lubi: 
- nie lubi: Clawdeen, Toralei
- nienawidzi: 


<!-- Przydatne i dziwne -->

### 064 Bag of Birdseed
- id: bag_of_birdseed
- opis: "Attracts up to two hundred pigeons." It's written like a promise.
- kocha: 
- lubi: Lagoona
- nie lubi: 
- nienawidzi: Rochelle

### 065 Blackout Sleep Mask
- id: blackout_sleep_mask
- opis: Not one bit of light gets in. Not one.
- kocha: 
- lubi: Toralei, Scarah
- nie lubi: 
- nienawidzi: Cleo

### 066 Chisel Set
- id: chisel_set
- opis: Six sizes, from "eyebrow" to "cathedral".
- kocha: Rochelle
- lubi: Deuce
- nie lubi: 
- nienawidzi: 

### 067 Chlorine Tablets
- id: chlorine_tablets
- opis: Keeps a pool perfectly clean, and perfectly empty.
- kocha: 
- lubi: 
- nie lubi: 
- nienawidzi: Lagoona

### 068 Electric Blanket
- id: electric_blanket
- opis: Goes up to nine. Nobody's ever needed nine.
- kocha: Toralei
- lubi: 
- nie lubi: 
- nienawidzi: Abbey

### 069 Good Vegetable Peeler
- id: good_vegetable_peeler
- opis: A serious tool for serious potatoes.
- kocha: Deuce
- lubi: 
- nie lubi: 
- nienawidzi: 

### 070 Interesting Rock
- id: interesting_rock
- opis: It's more interesting on the other side.
- kocha: 
- lubi: Abbey, Rochelle
- nie lubi: Lagoona
- nienawidzi: 

### 071 Length of Chain
- id: length_of_chain
- opis: Two metres, iron. It rattles even when nobody's touching it.
- kocha: 
- lubi: Holt
- nie lubi: 
- nienawidzi: Spectra

### 072 Piece of Sea Glass
- id: piece_of_sea_glass
- opis: Somebody's broken bottle, forgiven by the sea.
- kocha: Lagoona
- lubi: Scarah
- nie lubi: 
- nienawidzi: 

### 073 Pocket Fire Extinguisher
- id: pocket_fire_extinguisher
- opis: Fits in any bag. Good for exactly one fire.
- kocha: 
- lubi: Rochelle
- nie lubi: 
- nienawidzi: Heath

### 074 Safety Whistle
- id: safety_whistle
- opis: Loud, shiny and approved by a committee.
- kocha: Rochelle
- lubi: Abbey
- nie lubi: Clawdeen, Toralei, Scarah
- nienawidzi: 

### 075 Scented Candle
- id: scented_candle
- opis: Lotus and honey. Burns for eleven hours.
- kocha: Cleo
- lubi: Draculaura, Spectra
- nie lubi: Heath
- nienawidzi: 

### 076 Six-Pack Rings
- id: six_pack_rings
- opis: Plastic. It'll still be here when everybody else has gone.
- kocha: 
- lubi: 
- nie lubi: 
- nienawidzi: Lagoona

### 077 Smoke Alarm
- id: smoke_alarm
- opis: It's already flashing. It's probably fine.
- kocha: 
- lubi: Rochelle
- nie lubi: Clawd, Ghoulia
- nienawidzi: Heath

### 078 Snow Globe
- id: snow_globe
- opis: A tiny mountain. Shake it, and it's Tuesday there.
- kocha: Abbey
- lubi: 
- nie lubi: 
- nienawidzi: 

### 079 Stopped Watch
- id: stopped_watch
- opis: It says ten past four. It's been saying that for years.
- kocha: 
- lubi: 
- nie lubi: Jackson
- nienawidzi: Ghoulia

### 080 Sunlamp
- id: sunlamp
- opis: "All the joy of noon, at any hour!"
- kocha: 
- lubi: 
- nie lubi: Lagoona
- nienawidzi: Draculaura

### 081 "World's Okayest Chef" Apron
- id: worlds_okayest_chef_apron
- opis: With a frill. The frill isn't optional.
- kocha: 
- lubi: Heath
- nie lubi: Deuce
- nienawidzi: 


## Prezenty specjalne (koniec rozdziałów, bez automatu)

### 082 Lagoona's Frog Charm
- id: lagoona_frog_charm
- rozdział: 1
- opis: A little green frog charm Lagoona kept clipped to her bag. It still smells faintly of chlorine.
- kocha: Abbey, Heath
- lubi: Clawdeen, Cleo, Ghoulia, Deuce
- nie lubi: 
- nienawidzi:

### 083 Clawd's Varsity Jacket
- id: clawd_jacket
- rozdział: 2
- opis: A worn casketball jacket, far too big for anyone else. The pockets are full of gum wrappers.
- kocha: Clawdeen, Deuce
- lubi: Heath, Jackson, Abbey
- nie lubi: 
- nienawidzi:

### 084 Operetta's Guitar Pick
- id: operetta_pick
- rozdział: 3
- opis: A black guitar pick with a tiny skull. She never played a song without it.
- kocha: Jackson
- lubi: Heath, Toralei, Clawdeen
- nie lubi: 
- nienawidzi:

### 085 ???
- id: special_ch4
- rozdział: 4
- opis: (do uzupełnienia - pamiątka z rozdziału 4)
- kocha: 
- lubi: 
- nie lubi: 
- nienawidzi:

### 086 ???
- id: special_ch5
- rozdział: 5
- opis: (do uzupełnienia - pamiątka z rozdziału 5)
- kocha: 
- lubi: 
- nie lubi: 
- nienawidzi:

### 087 ???
- id: special_ch6
- rozdział: 6
- opis: (do uzupełnienia - pamiątka z rozdziału 6)
- kocha: 
- lubi: 
- nie lubi: 
- nienawidzi:

### 088 ???
- id: special_ch7
- rozdział: 7
- opis: (do uzupełnienia - pamiątka z rozdziału 7)
- kocha: 
- lubi: 
- nie lubi: 
- nienawidzi:
