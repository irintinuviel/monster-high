extends SceneTree
## Sprawdza plansze WHO STOOD WHERE? z game/data/whereabouts.gd: czy mają dokładnie jedno rozwiązanie
## i czy to rozwiązanie zgadza się z polem "solution".
##
## Uruchom (z folderu projektu):
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/check_whereabouts.gd
## Opcjonalnie jedna plansza:  ... --script res://tools/check_whereabouts.gd -- ch2_gym
##
## Zasady takie same jak w grze (game/ui/whereabouts.gd): jedna osoba w każdym rzędzie i kolumnie,
## nie stoi się na meblach ze "stand": false, każda wskazówka z "rule" musi być spełniona.

const WDATA := preload("res://game/data/whereabouts.gd")

var _grid: Array = []
var _objs := {}
var _n := 0
var _sols: Array = []


func _init() -> void:
	var only := ""
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		only = args[0]
	var bad := 0
	for id in WDATA.BOARDS:
		if only != "" and id != only:
			continue
		if not _check(id, WDATA.BOARDS[id]):
			bad += 1
	print("" if bad == 0 else "\n%d plansz(e) do poprawy." % bad)
	quit(1 if bad > 0 else 0)


func _check(id: String, bd: Dictionary) -> bool:
	print("\n== %s" % id)
	_grid.clear()
	for row: String in bd.regions:
		var r := []
		for ch in row:
			r.append(ch)
		_grid.append(r)
	_n = _grid.size()
	var people: Array = bd.people
	var ok := true
	if people.size() != _n:
		print("  BŁĄD: osób jest %d, a plansza ma %d rzędów. Musi być tyle osób, ile rzędów i kolumn." % [people.size(), _n])
		return false
	for row in _grid:
		if row.size() != _n:
			print("  BŁĄD: każdy rząd w \"regions\" musi mieć %d liter (plansza jest kwadratowa)." % _n)
			return false
	_objs.clear()
	for o in bd.get("objects", []):
		if not WDATA.OBJECTS.has(o[2]):
			print("  BŁĄD: nieznany obiekt \"%s\" - dopisz go do OBJECTS." % o[2])
			ok = false
		_objs[Vector2i(o[1], o[0])] = o[2]
	for ch in _letters():
		if not bd.get("rooms", {}).has(ch):
			print("  BŁĄD: litera \"%s\" z \"regions\" nie ma opisu w \"rooms\"." % ch)
			ok = false
	var rules := {}
	for c in bd.get("clues", []):
		if c.has("rule"):
			if not rules.has(c.rule[1]):
				rules[c.rule[1]] = []
			rules[c.rule[1]].append(c.rule)
	_sols.clear()
	_solve(people, 0, {}, rules)
	if _sols.is_empty():
		print("  BŁĄD: plansza nie ma żadnego rozwiązania - wskazówki się wykluczają.")
		return false
	if _sols.size() > 1:
		print("  BŁĄD: plansza ma więcej niż jedno rozwiązanie. Dwa przykłady:")
		for s in _sols.slice(0, 2):
			print("    ", _fmt(s))
		print("  Dodaj albo zawęź wskazówkę, żeby zostało tylko jedno.")
		return false
	var sol: Dictionary = _sols[0]
	print("  OK: dokładnie jedno rozwiązanie: ", _fmt(sol))
	var given: Dictionary = bd.get("solution", {})
	for who in sol:
		var g: Array = given.get(who, [])
		if g.size() != 2 or Vector2i(g[1], g[0]) != sol[who]:
			print("  BŁĄD: \"solution\" się nie zgadza. Wpisz:")
			print("    \"solution\": ", _solution_text(sol, people), ",")
			ok = false
			break
	var rv: Array = bd.get("reveal", [])
	if ok and rv.size() >= 2:
		print("  Pole \"reveal\" [%d, %d]: stoi tam %s." % [rv[0], rv[1], _who(sol, Vector2i(rv[1], rv[0]))])
	return ok


## Przeszukiwanie z nawrotami: kolejne osoby na wolne pola (inny rząd i kolumna, nie na meblu).
func _solve(people: Array, i: int, at: Dictionary, rules: Dictionary) -> void:
	if _sols.size() > 1:
		return
	if i == people.size():
		_sols.append(at.duplicate())
		return
	var who: String = people[i]
	for y in _n:
		for x in _n:
			var c := Vector2i(x, y)
			if not _stand(c) or _taken(at, c):
				continue
			var good := true
			for r in rules.get(who, []):
				if not _rule_ok(r, c):
					good = false
					break
			if good:
				at[who] = c
				_solve(people, i + 1, at, rules)
				at.erase(who)


func _taken(at: Dictionary, c: Vector2i) -> bool:
	for o in at:
		if at[o].x == c.x or at[o].y == c.y:
			return true
	return false


func _stand(c: Vector2i) -> bool:
	var kind: String = _objs.get(c, "")
	return kind == "" or WDATA.OBJECTS.get(kind, {}).get("stand", true)


func _rule_ok(rule: Array, c: Vector2i) -> bool:
	match rule[0]:
		"on":
			return _objs.get(c, "") == rule[2]
		"in":
			return _grid[c.y][c.x] == rule[2]
		"beside":
			return _beside(c, rule[2])
		"in_beside":
			return _grid[c.y][c.x] == rule[2] and _beside(c, rule[3])
	print("  BŁĄD: nieznana reguła \"%s\" (dozwolone: on, in, beside, in_beside)." % rule[0])
	return false


func _beside(c: Vector2i, kind: String) -> bool:
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			if (dx != 0 or dy != 0) and _objs.get(c + Vector2i(dx, dy), "") == kind:
				return true
	return false


func _letters() -> Array:
	var out := []
	for row in _grid:
		for ch in row:
			if not out.has(ch):
				out.append(ch)
	return out


func _who(sol: Dictionary, c: Vector2i) -> String:
	for w in sol:
		if sol[w] == c:
			return w
	return "nikt"


func _fmt(sol: Dictionary) -> String:
	var parts := []
	for w in sol:
		parts.append("%s [%d, %d]" % [w, sol[w].y, sol[w].x])
	return ", ".join(parts)


func _solution_text(sol: Dictionary, people: Array) -> String:
	var parts := []
	for w in people:
		parts.append("\"%s\": [%d, %d]" % [w, sol[w].y, sol[w].x])
	return "{" + ", ".join(parts) + "}"
