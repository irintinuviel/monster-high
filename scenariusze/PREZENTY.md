# Prezenty - lista do edycji

Ten plik jest źródłem listy prezentów w grze. Po zmianach uruchom:

    python tools/presents_sync.py

Skrypt przepisze go do `game/data/presents.gd` (nazwy, opisy) i `game/data/gifts.gd` (gusta).

Zasady:
- Każdy prezent zaczyna się od `### numer Nazwa` (nazwa po angielsku, tak jak w grze).
- `id` - małe litery i podkreślenia; obrazek: `art/presents/<id>.png`. Nie zmieniaj id, jeśli prezent jest już użyty w dialogach.
- `opis` - po angielsku, jedno-dwa zdania.
- `kocha`, `lubi`, `nie lubi`, `nienawidzi` - imiona po przecinku (puste = nikt). Kogo nie ma = OK.
- Postacie: Abbey, Clawd, Clawdeen, Cleo, Deuce, Draculaura, Ghoulia, Heath, Jackson, Lagoona, Operetta, Rochelle, Scarah, Toralei.
- Kocha / lubi / OK otwiera rozmowę i daje fragment przyjaźni; nie lubi / nienawidzi - nie.
- Prezenty specjalne (na końcu) nie wypadają z automatu; daje się je w osi czasu: `[signal arg="present <id>"]`.

## Prezenty zwykłe (automat w sklepie)

### 001 Lace Parasol
- id: lace_parasol
- opis: A frilly black-and-pink parasol. Keeps the sun off pale skin, in style.
- kocha: Draculaura
- lubi: 
- nie lubi: Abbey, Operetta
- nienawidzi: 

### 002 Heart Locket
- id: heart_locket
- opis: A pink heart-shaped locket with a tiny bat engraved on the lid.
- kocha: Draculaura
- lubi: Clawd, Rochelle
- nie lubi: 
- nienawidzi: 

### 003 Garlic Knots
- id: garlic_knots
- opis: Buttery, extra-garlicky bread knots. Smells amazing. To most monsters.
- kocha: 
- lubi: Heath
- nie lubi: Scarah
- nienawidzi: Clawd, Draculaura

### 004 Raw Steak
- id: raw_steak
- opis: A thick, juicy cut wrapped in butcher paper. Big appetites only.
- kocha: Clawd
- lubi: Clawdeen, Deuce
- nie lubi: 
- nienawidzi: Draculaura

### 005 Fashion Sketchbook
- id: fashion_sketchbook
- opis: A sketchbook full of blank figures, waiting for the next fierce design.
- kocha: Clawdeen
- lubi: 
- nie lubi: 
- nienawidzi: 

### 006 Sewing Kit
- id: sewing_kit
- opis: Needles, thread and pins in a coffin-shaped tin. Stitches for every occasion.
- kocha: Clawdeen
- lubi: Operetta
- nie lubi: Clawd
- nienawidzi: 

### 007 Golden Scarab Brooch
- id: golden_scarab
- opis: A glittering scarab of real gold. Fit for royalty, or someone who thinks she is.
- kocha: Cleo
- lubi: Clawdeen, Toralei
- nie lubi: 
- nienawidzi: 

### 008 Fresh Linen Wraps
- id: linen_wraps
- opis: Soft, bleached linen bandages. Five thousand years of tradition, freshly ironed.
- kocha: Cleo
- lubi: 
- nie lubi: 
- nienawidzi: 

### 009 Hand Mirror
- id: hand_mirror
- opis: An ornate silver hand mirror. Not everyone sees something in it.
- kocha: 
- lubi: Cleo
- nie lubi: Draculaura
- nienawidzi: Deuce

### 010 Surfboard Wax
- id: surf_wax
- opis: A bar of coconut-scented wax, so your board grips the waves.
- kocha: Lagoona
- lubi: 
- nie lubi: Cleo, Toralei
- nienawidzi: Rochelle

### 011 Frog Plushie
- id: frog_plushie
- opis: A squishy green frog wearing a tiny crown. Ribbit.
- kocha: Lagoona
- lubi: 
- nie lubi: Toralei
- nienawidzi: 

### 012 Dried Fish Snack
- id: dried_fish
- opis: A crunchy bag of dried sardines. Cats go wild for these.
- kocha: Toralei
- lubi: 
- nie lubi: Draculaura
- nienawidzi: Cleo, Lagoona

### 013 Dead Fast Comic
- id: dead_fast_comic
- opis: A rare first issue of the zombie superhero comic. Mint condition.
- kocha: Ghoulia
- lubi: Jackson
- nie lubi: 
- nienawidzi: 

### 014 Bone Chess Set
- id: bone_chess
- opis: A chess set carved from... it's best not to ask.
- kocha: Ghoulia
- lubi: Abbey, Jackson, Scarah
- nie lubi: 
- nienawidzi: 

### 015 Snow Globe
- id: snow_globe
- opis: A snowy mountain peak in a glass dome. Shake it for a blizzard.
- kocha: Abbey
- lubi: 
- nie lubi: Heath
- nienawidzi: 

### 016 Ice Pop
- id: ice_pop
- opis: A frozen blue raspberry ice pop. Melts fast in warm hands.
- kocha: 
- lubi: Abbey, Lagoona
- nie lubi: 
- nienawidzi: Heath

### 017 Ghost Pepper Hot Sauce
- id: hot_sauce
- opis: So spicy it's measured in screams. Handle with fireproof gloves.
- kocha: Heath
- lubi: Deuce, Operetta
- nie lubi: Lagoona
- nienawidzi: Abbey, Ghoulia

### 018 Casketball
- id: casketball
- opis: A regulation casketball, still waiting for its first slam dunk.
- kocha: Clawd, Deuce
- lubi: Heath
- nie lubi: Cleo, Ghoulia, Jackson, Scarah
- nienawidzi: 

### 019 Cool Shades
- id: cool_shades
- opis: Mirrored sunglasses. Look cool and keep your stare to yourself.
- kocha: 
- lubi: Clawd, Deuce, Heath, Lagoona, Toralei
- nie lubi: 
- nienawidzi: 

### 020 Monster Cookbook
- id: monster_cookbook
- opis: A hundred recipes for picky eaters with fangs, tentacles and claws.
- kocha: Deuce
- lubi: Clawd, Jackson
- nie lubi: 
- nienawidzi: 

### 021 Chemistry Set
- id: chemistry_set
- opis: Beakers, burners and bubbling flasks. Some assembly required.
- kocha: Jackson
- lubi: Ghoulia
- nie lubi: 
- nienawidzi: 

### 022 Rockabilly Vinyl
- id: rockabilly_vinyl
- opis: A scratched old record full of twangy guitar and stomping bass.
- kocha: Operetta
- lubi: 
- nie lubi: Jackson
- nienawidzi: 

### 023 Bubblegum Pop CD
- id: pop_cd
- opis: The catchiest, sweetest, most sugary pop hits of the year. On repeat.
- kocha: 
- lubi: Draculaura
- nie lubi: Abbey, Ghoulia
- nienawidzi: Jackson, Operetta, Scarah

### 024 Scaris Travel Guide
- id: scaris_guide
- opis: A guidebook to the City of Frights, full of gothic rooftops and cafes.
- kocha: Rochelle
- lubi: Scarah
- nie lubi: 
- nienawidzi: 

### 025 Pocket Rulebook
- id: pocket_rulebook
- opis: A tiny book of school rules, with plenty of room for footnotes.
- kocha: Rochelle
- lubi: Ghoulia
- nie lubi: Clawdeen, Deuce, Heath, Operetta
- nienawidzi: Toralei

### 026 Tartan Scarf
- id: tartan_scarf
- opis: A warm wool scarf in a green-and-black clan plaid.
- kocha: Scarah
- lubi: Abbey
- nie lubi: 
- nienawidzi: 

### 027 Fluffy Earmuffs
- id: fluffy_earmuffs
- opis: Big, soft, fluffy earmuffs. The whole world goes quiet.
- kocha: Scarah
- lubi: Abbey
- nie lubi: Deuce, Lagoona
- nienawidzi: 

### 028 Ball of Yarn
- id: yarn_ball
- opis: A big ball of fluffy pink yarn. Very tempting to bat at.
- kocha: Toralei
- lubi: 
- nie lubi: Clawdeen, Rochelle
- nienawidzi: 

### 029 Squeaky Bone Toy
- id: squeaky_bone
- opis: A rubber bone that squeaks. Made for dogs. Definitely not for werewolves.
- kocha: 
- lubi: 
- nie lubi: Clawd
- nienawidzi: Clawdeen

### 030 Black Rose
- id: black_rose
- opis: A single velvety black rose. Romantic, and a little bit gloomy.
- kocha: Operetta
- lubi: Draculaura, Rochelle, Scarah
- nie lubi: 
- nienawidzi: 

### 031 Coffin Bento Box
- id: coffin_bento
- opis: A lunchbox shaped like a little coffin, packed with rice, veggies and one very surprised sausage.
- kocha: 
- lubi: Clawd
- nie lubi: 
- nienawidzi: 

### 032 Bat Plushie
- id: bat_plushie
- opis: A pink velvet bat with felt fangs and floppy wings. Squeeze it and it squeaks 'Fangs!'
- kocha: Draculaura
- lubi: 
- nie lubi: 
- nienawidzi: 

### 033 Vegan Scream Cupcakes
- id: vegan_cupcakes
- opis: Six frosted cupcakes, no eggs, no butter, no blood. Sprinkles shaped like tiny hearts.
- kocha: 
- lubi: Draculaura
- nie lubi: 
- nienawidzi: 

### 034 SPF 1000 Sunscreen
- id: sunscreen
- opis: The strongest sunblock money can buy. Smells like coconut and survival.
- kocha: 
- lubi: Draculaura
- nie lubi: 
- nienawidzi: 

### 035 Flea Shampoo
- id: flea_shampoo
- opis: Medicated shampoo for pets with itchy fur. An insult in a bottle, depending on who you give it to.
- kocha: 
- lubi: 
- nie lubi: Clawd
- nienawidzi: Toralei

### 036 Designer Clawbag
- id: designer_clawbag
- opis: A limited-edition handbag with claw-mark stitching and a fur trim. Totally fierce.
- kocha: Clawdeen
- lubi: 
- nie lubi: 
- nienawidzi: 

### 037 Fur Dryer 3000
- id: fur_dryer
- opis: A turbo hair dryer with a diffuser for thick manes. Three heat settings: warm, hot, howling.
- kocha: 
- lubi: Clawdeen
- nie lubi: Abbey, Lagoona
- nienawidzi: 

### 038 Claw Polish Set
- id: claw_polish
- opis: Twelve shades of nail polish, from Midnight Plum to Full Moon Silver. Chip-proof.
- kocha: 
- lubi: Clawdeen
- nie lubi: 
- nienawidzi: 

### 039 Sphinx Figurine
- id: sphinx_figurine
- opis: A small sandstone sphinx. It looks like it knows a riddle you can't answer.
- kocha: 
- lubi: Cleo
- nie lubi: 
- nienawidzi: 

### 040 Jar of Desert Sand
- id: desert_sand
- opis: A glass jar of fine golden sand from the dunes. Gets absolutely everywhere.
- kocha: 
- lubi: 
- nie lubi: Cleo
- nienawidzi: Lagoona

### 041 Jeweled Tiara
- id: jeweled_tiara
- opis: A golden tiara set with lapis and turquoise. Only for the most royal of heads.
- kocha: Cleo
- lubi: 
- nie lubi: 
- nienawidzi: 

### 042 Scale-Shine Shampoo
- id: snake_shampoo
- opis: Shampoo for hair that hisses back. Leaves scales glossy and snakes in a good mood.
- kocha: Deuce
- lubi: 
- nie lubi: 
- nienawidzi: 

### 043 Chef's Apron
- id: chef_apron
- opis: A black apron with 'Kiss the Cook (if you dare)' printed in green.
- kocha: 
- lubi: Deuce
- nie lubi: 
- nienawidzi: 

### 044 Box of Feeder Mice
- id: feeder_mice
- opis: A small box of frozen mice. A treat for snakes, a horror for nearly everyone else.
- kocha: 
- lubi: Deuce
- nie lubi: Draculaura
- nienawidzi: Cleo

### 045 Brain Muffins
- id: brain_muffins
- opis: Pink, squishy, strawberry-filled muffins shaped like brains. Food for thought.
- kocha: 
- lubi: Ghoulia
- nie lubi: 
- nienawidzi: 

### 046 Owl Feather Quill
- id: owl_quill
- opis: A writing quill made from a soft grey owl feather, with a silver nib.
- kocha: 
- lubi: Ghoulia
- nie lubi: 
- nienawidzi: 

### 047 Graphing Calculator
- id: graphing_calculator
- opis: The newest model, with 3D plotting and a coffin-black case. Nerd royalty.
- kocha: Ghoulia
- lubi: 
- nie lubi: 
- nienawidzi: 

### 048 Box of Matches
- id: box_of_matches
- opis: A big box of long kitchen matches. One strike and things get interesting.
- kocha: Heath
- lubi: 
- nie lubi: 
- nienawidzi: 

### 049 Firecrackers
- id: firecrackers
- opis: A string of red firecrackers. Loud, bright, and definitely against the school rules.
- kocha: Heath
- lubi: 
- nie lubi: Rochelle, Scarah
- nienawidzi: Jackson

### 050 Water Pistol
- id: water_pistol
- opis: A neon green water blaster with a huge tank. Summer in your hands.
- kocha: 
- lubi: Lagoona
- nie lubi: Toralei
- nienawidzi: Heath

### 051 Argyle Bow Tie
- id: argyle_bow_tie
- opis: A neat bow tie in a brown-and-teal argyle pattern. Smart, sensible, slightly dorky.
- kocha: Jackson
- lubi: 
- nie lubi: 
- nienawidzi: 

### 052 Noise-Cancelling Headphones
- id: noise_headphones
- opis: Big padded headphones that block out every sound. Perfect for studying. Or for keeping things calm.
- kocha: Jackson
- lubi: 
- nie lubi: 
- nienawidzi: 

### 053 Drumsticks
- id: drumsticks
- opis: A pair of hickory drumsticks with scorch marks on the tips. Someone played hard.
- kocha: 
- lubi: Operetta
- nie lubi: Jackson
- nienawidzi: 

### 054 Seaweed Salad
- id: seaweed_salad
- opis: Fresh, salty, crunchy seaweed with sesame seeds. Tastes like the ocean.
- kocha: Lagoona
- lubi: 
- nie lubi: 
- nienawidzi: 

### 055 Singing Seashell
- id: singing_seashell
- opis: A pearly conch. Hold it to your ear and you'll hear the waves... and someone humming.
- kocha: 
- lubi: Lagoona
- nie lubi: 
- nienawidzi: 

### 056 Coral Bracelet
- id: coral_bracelet
- opis: A bracelet of sea glass and coral-colored beads, made from washed-up treasures.
- kocha: 
- lubi: Lagoona
- nie lubi: 
- nienawidzi: 

### 057 Vintage Microphone
- id: vintage_microphone
- opis: A chrome microphone straight out of the fifties. Needs a big voice.
- kocha: Operetta
- lubi: 
- nie lubi: 
- nienawidzi: 

### 058 Porcelain Half Mask
- id: porcelain_mask
- opis: A delicate white half mask with gold trim, made for the opera.
- kocha: 
- lubi: Operetta
- nie lubi: 
- nienawidzi: 

### 059 Sheet Music
- id: sheet_music
- opis: A thick stack of handwritten sheet music. Some of the notes are dramatically underlined.
- kocha: 
- lubi: Operetta
- nie lubi: Deuce
- nienawidzi: 

### 060 Granite Polish
- id: stone_polish
- opis: Premium polish for stone surfaces. Keeps granite glossy and chip-free.
- kocha: Rochelle
- lubi: 
- nie lubi: 
- nienawidzi: 

### 061 Eek-ffel Tower Model
- id: eekffel_model
- opis: A metal model of Scaris's most famous landmark, complete with tiny bats.
- kocha: 
- lubi: Rochelle
- nie lubi: 
- nienawidzi: 

### 062 Bag of Pigeon Feed
- id: pigeon_feed
- opis: A sack of seeds that attracts pigeons. Lots and lots of pigeons.
- kocha: 
- lubi: 
- nie lubi: 
- nienawidzi: Rochelle

### 063 Bagpipes
- id: bagpipes
- opis: A full set of bagpipes in clan tartan. Some say they sound like a wail.
- kocha: 
- lubi: Scarah
- nie lubi: 
- nienawidzi: Operetta

### 064 Shortbread Tin
- id: shortbread_tin
- opis: A tartan tin of buttery Scottish shortbread. Crumbly and perfect with tea.
- kocha: Scarah
- lubi: 
- nie lubi: 
- nienawidzi: 

### 065 Lavender Tea
- id: lavender_tea
- opis: A box of calming lavender tea. For quiet evenings and quieter minds.
- kocha: 
- lubi: Jackson, Scarah
- nie lubi: 
- nienawidzi: 

### 066 Catnip Pouch
- id: catnip_pouch
- opis: A little velvet pouch stuffed with premium catnip. Use responsibly.
- kocha: Toralei
- lubi: 
- nie lubi: 
- nienawidzi: 

### 067 Laser Pointer
- id: laser_pointer
- opis: A tiny pen that shoots a red dot. Some monsters cannot resist chasing it.
- kocha: 
- lubi: Toralei
- nie lubi: 
- nienawidzi: Deuce

### 068 Rhinestone Collar
- id: rhinestone_collar
- opis: A glittering collar with a bell. Fashion statement or pet accessory? Depends who's wearing it.
- kocha: 
- lubi: Toralei
- nie lubi: 
- nienawidzi: Clawdeen

### 069 Ice Skates
- id: ice_skates
- opis: White skates with silver blades, sharp enough to carve the iciest pond.
- kocha: Abbey
- lubi: 
- nie lubi: 
- nienawidzi: 

### 070 Woolly Mammoth Plush
- id: mammoth_plush
- opis: A shaggy little mammoth with tiny tusks. Very huggable, very fluffy.
- kocha: Abbey
- lubi: 
- nie lubi: 
- nienawidzi: 

### 071 Mountain Herb Tea
- id: mountain_tea
- opis: Bitter herbal tea from the high peaks. Warms you up from the inside.
- kocha: 
- lubi: Abbey
- nie lubi: 
- nienawidzi: 

### 072 Space Heater
- id: space_heater
- opis: A portable heater that turns any room into a sauna in minutes.
- kocha: 
- lubi: Heath
- nie lubi: 
- nienawidzi: Abbey

### 073 Bone Dumbbells
- id: bone_dumbbells
- opis: A pair of heavy dumbbells shaped like bones. No pain, no gain.
- kocha: Clawd
- lubi: 
- nie lubi: 
- nienawidzi: Ghoulia

### 074 Dog Treats
- id: dog_treats
- opis: A bag of bacon-flavored biscuits for good boys. A very bad present for some.
- kocha: 
- lubi: 
- nie lubi: 
- nienawidzi: Clawd

### 075 Pink Hair Bow
- id: pink_bow
- opis: A big satin bow in bubblegum pink. Adds a little sweetness to any look.
- kocha: 
- lubi: Draculaura
- nie lubi: Heath
- nienawidzi: 

### 076 Candy Hearts
- id: candy_hearts
- opis: Chalky little heart candies with messages like 'BOO MINE' and 'FANG YOU'.
- kocha: 
- lubi: 
- nie lubi: Operetta
- nienawidzi: 

### 077 Monstromi Keychain
- id: monstromi_keychain
- opis: A tiny stitched Monstromi on a keyring. Its button eyes seem to follow you.
- kocha: 
- lubi: Toralei
- nie lubi: Clawdeen
- nienawidzi: 

### 078 Monster Gossip Mag
- id: gossip_mag
- opis: This week: shocking secrets, scandalous breakups and the season's hottest looks.
- kocha: 
- lubi: Clawdeen, Cleo
- nie lubi: Ghoulia, Rochelle
- nienawidzi: Scarah

### 079 Scream de Nuit Perfume
- id: perfume
- opis: A crystal bottle of perfume with notes of black orchid and midnight jasmine.
- kocha: 
- lubi: Cleo
- nie lubi: 
- nienawidzi: 

### 080 Crossword Book
- id: crossword_book
- opis: Two hundred fiendishly hard crosswords. Pen not pencil, for the brave.
- kocha: 
- lubi: Ghoulia, Jackson, Rochelle
- nie lubi: 
- nienawidzi: 

### 081 Glow-in-the-Dark Stars
- id: glow_stars
- opis: Stick-on stars that glow green at night. Your ceiling, now with a sky.
- kocha: 
- lubi: 
- nie lubi: 
- nienawidzi: 

### 082 Glitter Lip Gloss
- id: lip_gloss
- opis: Shimmery lip gloss in Graveyard Pink. Sparkles even in the dark.
- kocha: 
- lubi: Cleo
- nie lubi: 
- nienawidzi: 

### 083 Haunted Music Box
- id: music_box
- opis: A wind-up box with a tiny dancing skeleton. The tune plays a little off-key.
- kocha: 
- lubi: 
- nie lubi: 
- nienawidzi: 

## Prezenty specjalne (koniec rozdziału)

### 084 Lagoona's Frog Charm
- id: lagoona_frog_charm
- rozdział: 1
- opis: A little green frog charm Lagoona kept clipped to her bag. It still smells faintly of chlorine.
- kocha: Abbey, Heath
- lubi: Clawdeen, Cleo, Ghoulia, Deuce
- nie lubi: 
- nienawidzi: 

### 085 Clawd's Varsity Jacket
- id: clawd_jacket
- rozdział: 2
- opis: A worn casketball jacket, far too big for anyone else. The pockets are full of gum wrappers.
- kocha: Clawdeen, Deuce
- lubi: Heath, Jackson, Abbey
- nie lubi: 
- nienawidzi: 

### 086 Operetta's Guitar Pick
- id: operetta_pick
- rozdział: 3
- opis: A black guitar pick with a tiny skull. She never played a song without it.
- kocha: Jackson
- lubi: Heath, Toralei, Clawdeen
- nie lubi: 
- nienawidzi: 

### 087 ???
- id: special_ch4
- rozdział: 4
- opis: (do uzupełnienia - pamiątka z rozdziału 4)
- kocha: 
- lubi: 
- nie lubi: 
- nienawidzi: 

### 088 ???
- id: special_ch5
- rozdział: 5
- opis: (do uzupełnienia - pamiątka z rozdziału 5)
- kocha: 
- lubi: 
- nie lubi: 
- nienawidzi: 

### 089 ???
- id: special_ch6
- rozdział: 6
- opis: (do uzupełnienia - pamiątka z rozdziału 6)
- kocha: 
- lubi: 
- nie lubi: 
- nienawidzi: 

### 090 ???
- id: special_ch7
- rozdział: 7
- opis: (do uzupełnienia - pamiątka z rozdziału 7)
- kocha: 
- lubi: 
- nie lubi: 
- nienawidzi: 
