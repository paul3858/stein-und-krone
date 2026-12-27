extends Resource

@export_multiline var position := ""
@export var move := ""
@export var caption := ""
@export_range(0.75, 2.4, 0.05) var seconds := 1.45
@export_range(-42.0, 42.0, 1.0) var angle := 28.0
@export_range(-18.0, 18.0, 1.0) var sweep := 8.0
@export var mechanical_beats: PackedFloat32Array
