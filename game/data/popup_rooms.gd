## Opis pokojów-wycinanek (game/rooms/popup_room.gd). Klucz = room_id sceny.
##
##   dir       folder z background.png i wycinkami
##   pos       położenia wycinków (pliki generowane przez skrypty wycinające)
##   vp, f     punkt zbiegu perspektywy obrazu i ogniskowa (piksele obrazu)
##   ceiling   sufit nad oczami (m);  view = jaka część obrazu mieści się na ekranie
##   orbit     przesunięcie kamery na boki (m)
##   walls     głębokość ścian w kolejnych kolumnach obrazu: [x, metry]
##   size      (opcjonalne) rozmiary wycinków w tle; podmieniony PNG o innej rozdzielczości
##             jest wpasowywany w to miejsce z zachowaniem proporcji
##   pop_step  (opcjonalne) odstęp między wstającymi przedmiotami (s)
##   items     wycinki (kolejność = kolejność wstawania):
##     kind      "floor" = stoi na podłodze, "wall" = wisi na ścianie, "door" = drzwi (część tła),
##               "hang" = zwisa z sufitu
##     decor     true = sama dekoracja: bez nazwy i klikania (ale zasłania to, co za nią)
##     timeline  oś czasu po kliknięciu, timeline_repeat = przy kolejnych
##     action    zamiast osi czasu: "present_machine" = ekran automatu z prezentami
##     glint     Rect2 w obrazie (px): błysk przesuwający się po szkle
##     target    przejście do innego pokoju
##     show_if   warunek widoczności jak w hotspotach, np. "!ch1.zbrodnia" (opcjonalny)
##     locked_if warunek, przy którym drzwi są zamknięte - wtedy gra "timeline" zamiast przejścia
##     depth     lista [x w obrazie, metry]: jeden punkt = płaska kartka, kilka = ukośna / załamana

const FRANKIE_POS := preload("res://game/data/popup_dorm_frankie.gd").POS
const ENTRANCE_POS := preload("res://game/data/popup_entrance.gd").POS
const BITEOLOGY := preload("res://game/data/popup_biteology.gd")
const SCHOOL_SHOP := preload("res://game/data/popup_school_shop.gd")

const ROOMS := {
	"dorm_frankie": {
		"dir": "res://art/rooms_3d/dorm_frankie/",
		"pos": FRANKIE_POS,
		"vp": Vector2(2570, 1152), "f": 1995.0, "ceiling": 2.5, "view": 0.82, "orbit": 0.38,
		"walls": [[0, 2.92], [940, 4.6], [1060, 4.9], [1540, 7.3], [2040, 7.3], [2060, 6.0], [2100, 6.2],
			[2200, 6.8], [2330, 7.6], [2990, 7.6], [3060, 6.5], [3090, 5.1], [3780, 5.0], [3840, 5.0], [4128, 4.07]],
		"items": [
			{"file": "door", "label": "Dorm Hallway", "kind": "door", "target": "dorms",
				"depth": [[2660, 7.55]]},
			{"file": "shower", "label": "Shower", "kind": "door", "timeline": "frankie_room_shower",
				"depth": [[2122, 6.3], [2212, 6.85]]},      # na razie zamknięte; potem dodaj "target"
			{"file": "monitor", "label": "Monitor", "kind": "wall", "timeline": "frankie_room_monitor",
				"depth": [[3126, 4.9], [3822, 4.25]]},
			{"file": "closet", "label": "Closet", "kind": "wall", "timeline": "frankie_room_closet",
				"timeline_repeat": "frankie_room_closet_again", "depth": [[3136, 5.0], [3714, 4.95]]},
			{"file": "camera", "label": "Security Camera", "kind": "wall", "timeline": "frankie_room_camera",
				"depth": [[3510, 4.0], [3952, 4.2]]},
			{"file": "bed", "label": "Bed", "kind": "floor", "timeline": "frankie_room_bed",
				"depth": [[1163, 4.9], [1950, 4.5], [2206, 6.0]]},
			{"file": "desk", "label": "Desk", "kind": "floor", "timeline": "frankie_room_desk",
				"depth": [[115, 3.05], [500, 2.93], [808, 3.37], [1154, 4.3]]},
			{"file": "chair", "label": "Chair", "kind": "floor", "timeline": "frankie_room_chair",
				"depth": [[1100, 3.35]]},
			{"file": "bin", "label": "Trash Can", "kind": "floor", "timeline": "frankie_room_bin",
				"depth": [[230, 2.8]]},
			{"file": "armchair", "label": "Armchair", "kind": "floor", "timeline": "frankie_room_armchair",
				"depth": [[2700, 3.02]]},
			{"file": "table", "label": "Coffee Table", "kind": "floor", "timeline": "frankie_room_table",
				"depth": [[3550, 2.92]]},
		],
	},
	"entrance": {
		"dir": "res://art/rooms_3d/entrance/",
		"pos": ENTRANCE_POS,
		"vp": Vector2(2099, 889), "f": 2000.0, "ceiling": 3.3, "view": 0.74, "orbit": 0.34,
		"walls": [[0, 3.53], [1200, 8.2], [1240, 8.8], [3040, 8.8], [3080, 8.3], [4128, 3.94]],
		"items": [
			{"file": "door_left", "label": "Hallway", "kind": "door", "target": "hall_west",
				"locked_if": "!ch0.ogloszenie", "timeline": "prolog_door_locked",
				"depth": [[237, 3.95], [652, 5.1]]},
			{"file": "door_right", "label": "Hallway", "kind": "door", "target": "hall_south",
				"locked_if": "!ch0.ogloszenie", "timeline": "prolog_door_locked",
				"depth": [[3741, 4.95], [3985, 4.25]]},
			{"file": "monitor", "label": "Monitor", "kind": "wall", "timeline": "entrance_monitor",
				"depth": [[2680, 8.6]]},
			{"file": "camera_left", "label": "Security Camera", "kind": "wall", "timeline": "entrance_camera",
				"depth": [[36, 3.45], [412, 3.75]]},
			{"file": "camera_right", "label": "Security Camera", "kind": "wall", "timeline": "entrance_camera",
				"depth": [[3712, 3.75], [4106, 3.8]]},
			{"file": "statue", "label": "Statue", "kind": "floor", "timeline": "entrance_statue",
				"depth": [[2099, 3.75]]},
		],
	},
	"biteology": {
		"dir": "res://art/rooms_3d/biteology/",
		"pos": BITEOLOGY.POS, "size": BITEOLOGY.SIZE, "pop_step": 0.07,
		"vp": Vector2(2110, 859), "f": 2000.0, "ceiling": 2.6, "view": 0.76, "orbit": 0.36,
		"walls": [[0, 3.6], [501, 4.1], [657, 4.5], [830, 5.4], [1080, 6.4], [1377, 9.0], [1823, 10.0], [2340, 10.0], [2786, 8.7], [3099, 6.0], [3209, 5.4], [3562, 4.4], [3725, 4.0], [4032, 3.4]],
		"items": [
			{"file": "door", "label": "Hallway", "kind": "door", "target": "hall_south",
				"depth": [[448, 4.0], [657, 4.5], [877, 5.6]]},
			{"file": "monitor", "label": "Monitor", "kind": "wall", "timeline": "bite_monitor",
				"depth": [[2074, 9.8]]},
			{"file": "blackboard", "label": "Blackboard", "kind": "wall", "timeline": "bite_blackboard",
				"depth": [[2074, 9.7]]},
			{"file": "vine", "label": "Giant Vine", "kind": "floor", "timeline": "bite_vine",
				"depth": [[1534, 8.7]]},
			{"file": "chair", "label": "Teacher's Desk", "kind": "floor", "timeline": "bite_desk",
				"depth": [[1620, 7.0]]},
			{"file": "table", "kind": "floor", "decor": true,
				"depth": [[2528, 6.35]]},
			{"file": "jar_frogs", "label": "Frog Jar", "kind": "floor", "timeline": "bite_frogs", "show_if": "!ch1.zabki_zniknely",
				"depth": [[2410, 6.33]]},
			{"file": "jar_empty", "label": "Empty Jar", "kind": "floor", "timeline": "bite_frogs_empty", "show_if": "ch1.zabki_zniknely",
				"depth": [[2410, 6.32]]},
			{"file": "desk", "label": "Teacher's Desk", "kind": "floor", "timeline": "bite_desk",
				"depth": [[1737, 6.3]]},
			{"file": "bin", "kind": "floor", "decor": true,
				"depth": [[1537, 6.1]]},
			{"file": "chandelier_left", "kind": "hang", "decor": true,
				"depth": [[1586, 5.8]]},
			{"file": "chandelier_right", "kind": "hang", "decor": true,
				"depth": [[2540, 5.8]]},
			{"file": "terrarium", "label": "Terrariums", "kind": "wall", "timeline": "bite_terrarium",
				"depth": [[3354, 4.75], [3591, 4.4]]},
			{"file": "terrarium_small", "label": "Terrariums", "kind": "wall", "timeline": "bite_terrarium",
				"depth": [[3706, 4.05], [3879, 3.75]]},
			{"file": "jars", "label": "Potion Shelf", "kind": "wall", "timeline": "bite_jar_shelf",
				"depth": [[3310, 4.2]]},
			{"file": "plants", "label": "Carnivorous Plants", "kind": "floor", "timeline": "bite_plants",
				"depth": [[3267, 4.15], [4032, 3.35]]},
			{"file": "camera", "label": "Security Camera", "kind": "wall", "timeline": "bite_camera",
				"depth": [[3757, 3.7]]},
			{"file": "desk_left_back", "kind": "floor", "decor": true,
				"depth": [[540, 3.4], [1731, 3.0]]},
			{"file": "desk_right_back", "kind": "floor", "decor": true,
				"depth": [[2296, 3.0], [3541, 3.4]]},
			{"file": "desk_left_mid", "kind": "floor", "decor": true,
				"depth": [[1330, 2.87]]},
			{"file": "desk_right_mid", "kind": "floor", "decor": true,
				"depth": [[2504, 2.87]]},
			{"file": "stack", "kind": "floor", "decor": true,
				"depth": [[1777, 2.82]]},
			{"file": "desk_left_front", "kind": "floor", "decor": true,
				"depth": [[0, 3.1], [1252, 2.6]]},
			{"file": "textbook", "label": "Biteology Textbook", "kind": "floor", "timeline": "bite_textbook",
				"depth": [[0, 3.1], [1252, 2.6]]},
			{"file": "desk_right_front", "kind": "floor", "decor": true,
				"depth": [[2614, 2.6], [4032, 3.1]]},
			{"file": "books", "label": "Book Tower", "kind": "floor", "timeline": "bite_books",
				"depth": [[2614, 2.6], [4032, 3.1]]},
		],
	},
	"school_shop": {
		"dir": "res://art/rooms_3d/school_shop/",
		"pos": SCHOOL_SHOP.POS, "size": SCHOOL_SHOP.SIZE, "pop_step": 0.09,
		"vp": Vector2(1955, 929), "f": 2000.0, "ceiling": 1.9, "view": 0.78, "orbit": 0.29,
		"walls": [[0, 3.0], [609, 3.4], [833, 3.7], [1178, 5.5], [2388, 5.5], [2884, 4.2], [3045, 3.9], [4128, 3.0]],
		"items": [
			{"file": "door", "label": "Hallway", "kind": "door", "target": "hall_south",
				"depth": [[77, 3.0], [612, 3.35]]},
			{"file": "bags", "label": "Bags", "kind": "wall", "timeline": "school_shop_bags",
				"depth": [[1546, 5.4]]},
			{"file": "bookshelf", "label": "Bookshelf", "kind": "floor", "timeline": "school_shop_bookshelf",
				"depth": [[2123, 5.35]]},
			{"file": "carton", "kind": "floor", "decor": true,
				"depth": [[1803, 5.2]]},
			{"file": "posters", "label": "Posters", "kind": "wall", "timeline": "school_shop_posters",
				"depth": [[2538, 4.95], [2840, 4.4]]},
			{"file": "plushies", "label": "Plushies", "kind": "floor", "timeline": "school_shop_plushies",
				"depth": [[2404, 5.0], [2724, 4.3], [2897, 4.2]]},
			{"file": "chandelier_small", "kind": "hang", "decor": true,
				"depth": [[1840, 4.5]]},
			{"file": "sconce", "kind": "wall", "decor": true,
				"depth": [[2868, 4.05]]},
			{"file": "counter", "kind": "floor", "decor": true,
				"depth": [[1202, 3.85]]},
			{"file": "register", "label": "Cash Register", "kind": "floor", "timeline": "school_shop_register",
				"depth": [[897, 3.83]]},
			{"file": "chandelier_big", "kind": "hang", "decor": true,
				"depth": [[2147, 3.6]]},
			{"file": "box_right", "label": "Clothes Boxes", "kind": "floor", "timeline": "school_shop_clothes_boxes",
				"depth": [[1250, 3.45]]},
			{"file": "box_left", "label": "Clothes Boxes", "kind": "floor", "timeline": "school_shop_clothes_boxes",
				"depth": [[881, 3.35]]},
			{"file": "monitor", "label": "Monitor", "kind": "wall", "timeline": "school_shop_monitor",
				"depth": [[3622, 3.3], [4128, 3.0]]},
			{"file": "camera", "label": "Security Camera", "kind": "wall", "timeline": "school_shop_camera",
				"depth": [[3734, 3.2]]},
			{"file": "machine", "label": "Present Machine", "kind": "floor", "action": "present_machine",
				"glint": Rect2(2945, 790, 639, 500),
				"depth": [[3221, 3.05]]},
			{"file": "box_corner", "kind": "floor", "decor": true,
				"depth": [[545, 2.95]]},
			{"file": "crate", "kind": "floor", "decor": true,
				"depth": [[3426, 2.85], [4128, 2.95]]},
			{"file": "box_front", "label": "Clothes Boxes", "kind": "floor", "timeline": "school_shop_clothes_boxes",
				"depth": [[1154, 2.75]]},
			{"file": "table", "label": "Stationery", "kind": "floor", "timeline": "school_shop_stationery",
				"depth": [[2388, 2.72]]},
			{"file": "balls", "label": "Crate", "kind": "floor", "timeline": "school_shop_crate",
				"depth": [[3237, 2.7]]},
		],
	},
}
