extends Node3D
class_name StadiumView
## Camera director. It reacts to match-session events; it never changes gameplay state.

@onready var gameplay_camera: Camera3D = $GameplayCamera
@onready var aim_line: MeshInstance3D = $AimLine
var aim_line_mesh := ImmediateMesh.new()
var aim_line_material := StandardMaterial3D.new()

const BOWLING_POSITION := Vector3(0.0, 5.2, -21.0)
const BATTING_POSITION := Vector3(-1.6, 3.2, 19.0)
const BOWLING_LOOK_AT := Vector3(0.0, 1.0, 0.0)
const BATTING_LOOK_AT := Vector3(0.0, 1.0, -1.0)
const FOLLOW_OFFSET := Vector3(0.0, 5.0, -9.0)

var camera_tween: Tween
var following_ball: bool = false

func _ready() -> void:
	gameplay_camera.near = 0.1
	gameplay_camera.far = 180.0
	gameplay_camera.fov = 54.0
	gameplay_camera.current = true
	aim_line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	aim_line_material.albedo_color = Color(1.0, 0.78, 0.12, 0.95)
	aim_line_material.emission_enabled = true
	aim_line_material.emission = Color(1.0, 0.62, 0.06, 1.0)
	aim_line.material_override = aim_line_material
	aim_line.mesh = aim_line_mesh
	set_bowling_view(false)

func set_bowling_view(animated: bool = true) -> void:
	following_ball = false
	$Bowler/ActiveRing.visible = true
	$Batter/ActiveRing.visible = false
	aim_line.visible = true
	_move_camera(BOWLING_POSITION, BOWLING_LOOK_AT, animated)

func set_batting_view(animated: bool = true) -> void:
	following_ball = false
	$Bowler/ActiveRing.visible = false
	$Batter/ActiveRing.visible = true
	aim_line.visible = false
	_move_camera(BATTING_POSITION, BATTING_LOOK_AT, animated)

func set_aim_target(target: Vector3) -> void:
	aim_line_mesh.clear_surfaces()
	aim_line_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	aim_line_mesh.surface_add_vertex(Vector3(0.0, 1.45, -14.0))
	aim_line_mesh.surface_add_vertex(Vector3(target.x, 0.18, target.z))
	aim_line_mesh.surface_end()
	aim_line.visible = true

func follow_ball(ball_position: Vector3, delta: float) -> void:
	following_ball = true
	var desired_position := ball_position + FOLLOW_OFFSET
	gameplay_camera.global_position = gameplay_camera.global_position.lerp(desired_position, clampf(delta * 3.5, 0.0, 1.0))
	var look_target := ball_position + Vector3(0.0, 0.8, 0.0)
	gameplay_camera.look_at(look_target, Vector3.UP)

func return_to_base_view(is_batting: bool) -> void:
	following_ball = false
	if is_batting:
		set_batting_view(true)
	else:
		set_bowling_view(true)

func _move_camera(target_position: Vector3, look_target: Vector3, animated: bool) -> void:
	if camera_tween != null and camera_tween.is_running():
		camera_tween.kill()
	var target_transform := Transform3D(Basis.looking_at(look_target - target_position, Vector3.UP), target_position)
	if not animated:
		gameplay_camera.global_transform = target_transform
		return
	camera_tween = create_tween()
	camera_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	camera_tween.tween_property(gameplay_camera, "global_transform", target_transform, 0.42)
