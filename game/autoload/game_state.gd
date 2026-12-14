extends Node
## Stan gry.
##
## Flagi fabularne i Kule Prawdy trzymamy w zmiennych Dialogic
## (Dialogic > Settings > Variables). Dzięki temu ustawiasz je i sprawdzasz
## prosto w osiach czasu: `set {ch1.kaluza} = true`, `if {kule.ch1_sok} == true:`.
##
## Konwencja nazw:
##   chN.cos     – flagi rozdziału N (np. ch1.zbrodnia, ch1.kaluza)
##   kule.id     – zebrane Kule Prawdy (opis każdej w game/data/kule/<id>.tres)

const EVIDENCE_DIR := "res://game/data/kule/"

## Kliknięte już hotspoty (żeby przy kolejnym kliknięciu puścić krótszy tekst).
var examined := {}
## Uczniowie, których już nie ma (sala rozpraw pokazuje za nich skulette w ramce): imię -> true.
var trial_absent := {}
## Posiadane prezenty: id -> liczba sztuk (lista prezentów w game/data/presents.gd).
var presents := {}
## Historia dialogów do Backlogu: [[imię, tekst], ...] (najnowsze na końcu).
var backlog: Array = []
const BACKLOG_MAX := 400


func present_count(id: String) -> int:
	return int(presents.get(id, 0))


## Dodaje (albo przy ujemnej liczbie zabiera) prezent; liczba sztuk 0..99.
func add_present(id: String, amount := 1) -> void:
	presents[id] = clampi(present_count(id) + amount, 0, 99)


func add_backlog(who: String, text: String) -> void:
	backlog.append([who, text])
	if backlog.size() > BACKLOG_MAX:
		backlog = backlog.slice(backlog.size() - BACKLOG_MAX)


func get_var(path: String) -> Variant:
	return Dialogic.VAR.get_variable(path, null, true)


func is_true(path: String) -> bool:
	return get_var(path) == true


func set_var(path: String, value: Variant) -> void:
	Dialogic.VAR.set_variable(path, value)


func all_true(paths: PackedStringArray) -> bool:
	for p in paths:
		if not is_true(p.strip_edges()):
			return false
	return true


## Warunek widoczności używany w pokojach:
##   ""                -> zawsze
##   "ch1.zbrodnia"    -> gdy zmienna = true
##   "!ch1.zbrodnia"   -> gdy zmienna != true
##   "a & !b"          -> oba warunki naraz
func check(condition: String) -> bool:
	for part in condition.split("&", false):
		var c := part.strip_edges()
		if c.is_empty():
			continue
		var ok := not is_true(c.substr(1)) if c.begins_with("!") else is_true(c)
		if not ok:
			return false
	return true


## Wszystkie zdefiniowane Kule Prawdy (pliki .tres w game/data/kule).
func all_evidence() -> Array[EvidenceItem]:
	var out: Array[EvidenceItem] = []
	for file in DirAccess.get_files_at(EVIDENCE_DIR):
		file = file.trim_suffix(".remap")
		if not file.ends_with(".tres"):
			continue
		var item := load(EVIDENCE_DIR + file) as EvidenceItem
		if item:
			out.append(item)
	out.sort_custom(func(a, b): return a.order < b.order)
	return out


## Kule Prawdy, które gracz już zdobył (zmienna kule.<id> = true).
func collected_evidence() -> Array[EvidenceItem]:
	var out: Array[EvidenceItem] = []
	for item in all_evidence():
		if is_true("kule." + item.id):
			out.append(item)
	return out
