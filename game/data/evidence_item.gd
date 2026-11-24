class_name EvidenceItem
extends Resource
## Jedna Kula Prawdy. Gracz ją ma, gdy zmienna Dialogic `kule.<id>` = true.

@export var id := ""
@export var title := ""
@export_multiline var description := ""
@export var chapter := 1
## Kolejność na liście (mniejsze wyżej).
@export var order := 0
@export var icon: Texture2D
