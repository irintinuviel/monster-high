class_name EvidenceItem
extends Resource
## Jedna Kula Prawdy. Gracz ją ma, gdy zmienna Dialogic `kule.<id>` = true.

@export var id := ""
@export var title := ""
@export_multiline var description := ""
@export var chapter := 1
## Kolejność na liście (mniejsze wyżej).
@export var order := 0
## Zdjęcie dowodu w menu Truth Bullets (16:9, np. 1280x720). Puste = herb szkoły.
@export var image: Texture2D
@export var icon: Texture2D
