extends Node
## Podgląd walki z culpritem bez przechodzenia całej rozprawy: otwórz fight_test.tscn i naciśnij F6.

@export var timeline := "ch1_fight"


func _ready() -> void:
	var tl := timeline
	var tree := get_tree()
	# sala sama włącza dialog z pola intro_timeline; podmieniamy go, zanim sala się zbuduje
	tree.node_added.connect(func(n: Node):
		if "intro_timeline" in n:
			n.set("intro_timeline", tl))
	await tree.create_timer(0.3).timeout
	Router.go_to("trial_hall")
