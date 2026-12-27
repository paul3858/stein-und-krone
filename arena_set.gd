extends Resource

const Camera = preload("res://stone_camera.gd")

## Custom arenas are centered on the board, with their floor below its plinth.
@export var gameplay: PackedScene
## Close-ups face the scenery along negative Z. The figures stand at Y = 0.015.
@export var rook_capture: PackedScene
@export var promotion: PackedScene
@export var queen_capture: PackedScene
@export var mate: PackedScene


func scene_for(event: int) -> PackedScene:
	match event:
		Camera.Event.ROOK_CAPTURE:
			return rook_capture
		Camera.Event.PROMOTION:
			return promotion
		Camera.Event.QUEEN_CAPTURE:
			return queen_capture
		Camera.Event.MATE:
			return mate
		_:
			return gameplay
