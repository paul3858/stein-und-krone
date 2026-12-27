extends Resource

const PieceBank = preload("res://piece_sound_bank.gd")

@export var clips: Dictionary[String, AudioStream] = {}
@export var ambience: AudioStream
@export var piece_bank: PieceBank
