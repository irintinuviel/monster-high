## Opis pokojów-wycinanek (game/rooms/popup_room.gd). Klucz = room_id sceny.
##
##   dir       folder z background.png i wycinkami
##   pos       położenia wycinków (pliki generowane przez skrypty wycinające)
##   vp, f     punkt zbiegu perspektywy obrazu i ogniskowa (piksele obrazu)
##   ceiling   sufit nad oczami (m);  view = jaka część obrazu mieści się na ekranie
##   orbit     przesunięcie kamery na boki (m)
##   walls     głębokość ścian w kolejnych kolumnach obrazu: [x, metry]
##   items     wycinki (kolejność = kolejność wstawania):
##     kind      "floor" = stoi na podłodze, "wall" = wisi na ścianie, "door" = drzwi (część tła)
##     timeline  oś czasu po kliknięciu, timeline_repeat = przy kolejnych
##     target    przejście do innego pokoju
##     show_if   warunek widoczności jak w hotspotach, np. "!ch1.zbrodnia" (opcjonalny)
##     locked_if warunek, przy którym drzwi są zamknięte - wtedy gra "timeline" zamiast przejścia
##     depth     lista [x w obrazie, metry]: jeden punkt = płaska kartka, kilka = ukośna / załamana

const FRANKIE_POS := preload("res://game/data/popup_dorm_frankie.gd").POS
const ENTRANCE_POS := preload("res://game/data/popup_entrance.gd").POS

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
}
