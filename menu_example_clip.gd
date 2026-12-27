extends Resource

const FPS := 24.0
const PREROLL := 0.31

@export var frames: Array[PackedByteArray]
@export var panorama: Array[PackedByteArray]
@export var gentle_frames: Array[PackedByteArray]
@export var gentle_panorama: Array[PackedByteArray]
@export var cues: Array[Dictionary]
