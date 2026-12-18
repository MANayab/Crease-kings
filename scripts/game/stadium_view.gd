extends Node3D
## Keeps the gameplay camera aimed down the pitch on every supported aspect ratio.

@onready var gameplay_camera: Camera3D = $GameplayCamera

func _ready() -> void:
	gameplay_camera.near = 0.1
	gameplay_camera.far = 150.0
	gameplay_camera.current = true
	gameplay_camera.look_at(Vector3.ZERO, Vector3.UP)
