extends Node3D
# Builds a tiny Western town, shooting targets, and the player at runtime.

const PlayerScript := preload("res://scripts/player.gd")

var score := 0
var score_label: Label
var deadeye_label: Label
var player: CharacterBody3D


func _ready() -> void:
	_build_environment()
	_build_ground()
	_build_town()
	_build_targets()
	_spawn_player()
	_build_hud()


func _build_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.35, 0.55, 0.85)
	sky_mat.sky_horizon_color = Color(0.95, 0.75, 0.5)
	sky_mat.ground_horizon_color = Color(0.85, 0.65, 0.45)
	sky_mat.ground_bottom_color = Color(0.55, 0.4, 0.28)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.fog_enabled = true
	env.fog_light_color = Color(0.9, 0.75, 0.55)
	env.fog_density = 0.004
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -30, 0)
	sun.shadow_enabled = true
	add_child(sun)


func _box(size: Vector3, pos: Vector3, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	bm.material = mat
	mesh.mesh = bm
	body.add_child(mesh)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	add_child(body)
	return body


func _build_ground() -> void:
	_box(Vector3(400, 1, 400), Vector3(0, -0.5, 0), Color(0.76, 0.6, 0.38))


func _build_town() -> void:
	var wood := Color(0.45, 0.3, 0.18)
	var roof := Color(0.3, 0.2, 0.12)
	for i in range(5):
		var z := -10.0 - i * 14.0
		for side in [-1, 1]:
			var x: float = side * 12.0
			_box(Vector3(8, 6, 10), Vector3(x, 3, z), wood)
			_box(Vector3(9, 0.5, 11), Vector3(x, 6.25, z), roof)
	# Water trough and crates on the street.
	_box(Vector3(3, 0.8, 1), Vector3(0, 0.4, -20), Color(0.35, 0.25, 0.15))
	_box(Vector3(1, 1, 1), Vector3(3, 0.5, -8), Color(0.5, 0.35, 0.2))
	_box(Vector3(1, 1, 1), Vector3(-3, 0.5, -30), Color(0.5, 0.35, 0.2))


func _build_targets() -> void:
	# Bottles on a fence to shoot. Anything with meta "target" can be hit.
	for i in range(6):
		var t := _box(Vector3(0.3, 0.6, 0.3), Vector3(-6 + i * 2.4, 1.3, -45), Color(0.2, 0.6, 0.3))
		t.set_meta("target", true)
	_box(Vector3(16, 0.2, 0.4), Vector3(0, 0.9, -45), Color(0.4, 0.28, 0.16))


func _spawn_player() -> void:
	player = CharacterBody3D.new()
	player.set_script(PlayerScript)
	player.position = Vector3(0, 1.0, 8)
	add_child(player)
	player.target_hit.connect(_on_target_hit)
	player.dead_eye_changed.connect(_on_dead_eye_changed)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	score_label = Label.new()
	score_label.text = "Targets: 0"
	score_label.position = Vector2(16, 16)
	score_label.add_theme_font_size_override("font_size", 28)
	layer.add_child(score_label)
	deadeye_label = Label.new()
	deadeye_label.text = ""
	deadeye_label.position = Vector2(16, 56)
	deadeye_label.add_theme_font_size_override("font_size", 28)
	layer.add_child(deadeye_label)
	var cross := Label.new()
	cross.text = "+"
	cross.add_theme_font_size_override("font_size", 36)
	layer.add_child(cross)
	cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)


func _on_target_hit() -> void:
	score += 1
	score_label.text = "Targets: %d" % score


func _on_dead_eye_changed(active: bool) -> void:
	deadeye_label.text = "DEAD EYE" if active else ""
