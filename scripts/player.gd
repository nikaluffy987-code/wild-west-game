extends CharacterBody3D
# Third-person player: WASD move, mouse/touch look, jump, shoot, Dead Eye.

signal target_hit
signal dead_eye_changed(active: bool)

const WALK_SPEED := 4.0
const RUN_SPEED := 8.0
const JUMP_VELOCITY := 4.5
const MOUSE_SENS := 0.003
const TOUCH_SENS := 0.005
const DEAD_EYE_TIME_SCALE := 0.3

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var dead_eye := false
var pivot: Node3D
var spring: SpringArm3D
var cam: Camera3D
var body_mesh: MeshInstance3D


func _ready() -> void:
	_setup_inputs()
	_build_body()
	_build_camera()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _add_key(action: String, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	InputMap.action_add_event(action, ev)


func _setup_inputs() -> void:
	_add_key("move_forward", KEY_W)
	_add_key("move_back", KEY_S)
	_add_key("move_left", KEY_A)
	_add_key("move_right", KEY_D)
	_add_key("jump", KEY_SPACE)
	_add_key("run", KEY_SHIFT)
	_add_key("dead_eye", KEY_Q)
	if not InputMap.has_action("shoot"):
		InputMap.add_action("shoot")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("shoot", click)


func _build_body() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	col.shape = cap
	col.position.y = 0.9
	add_child(col)
	body_mesh = MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.4
	cm.height = 1.8
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.3, 0.55)
	cm.material = mat
	body_mesh.mesh = cm
	body_mesh.position.y = 0.9
	add_child(body_mesh)


func _build_camera() -> void:
	pivot = Node3D.new()
	pivot.position.y = 1.6
	add_child(pivot)
	spring = SpringArm3D.new()
	spring.spring_length = 4.0
	spring.add_excluded_object(get_rid())
	pivot.add_child(spring)
	cam = Camera3D.new()
	spring.add_child(cam)
	cam.current = true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(event.relative, MOUSE_SENS)
	elif event is InputEventScreenDrag:
		_look(event.relative, TOUCH_SENS)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event.is_action_pressed("shoot"):
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			_shoot()
	elif event.is_action_pressed("dead_eye"):
		_set_dead_eye(not dead_eye)


func _look(rel: Vector2, sens: float) -> void:
	pivot.rotate_y(-rel.x * sens)
	spring.rotation.x = clampf(spring.rotation.x - rel.y * sens, deg_to_rad(-70), deg_to_rad(40))


func _set_dead_eye(active: bool) -> void:
	dead_eye = active
	Engine.time_scale = DEAD_EYE_TIME_SCALE if active else 1.0
	dead_eye_changed.emit(active)


func _shoot() -> void:
	var from := cam.global_position
	var to := from - cam.global_transform.basis.z * 100.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit and hit.collider.has_meta("target"):
		hit.collider.queue_free()
		target_hit.emit()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := (pivot.global_transform.basis * Vector3(input.x, 0, input.y))
	dir.y = 0
	dir = dir.normalized()
	var speed := RUN_SPEED if Input.is_action_pressed("run") else WALK_SPEED
	if dir != Vector3.ZERO:
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
		body_mesh.rotation.y = lerp_angle(body_mesh.rotation.y, atan2(-dir.x, -dir.z), 10.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)
	move_and_slide()
