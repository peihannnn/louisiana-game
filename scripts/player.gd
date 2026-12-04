extends CharacterBody3D
## The player: third-person walking with a follow camera that never goes through walls.

const WALK := 2.3
const RUN := 6.0
const PersonScript := preload("res://scripts/person.gd")

var model
var cam_pivot: Node3D
var spring: SpringArm3D
var cam: Camera3D
var yaw := PI / 2.0      # start looking east, out over the Sound
var pitch := -0.16
var spd := 0.0
var frozen := false
var photo_mode := false
var carrying := false

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2
	floor_snap_length = 0.4
	floor_max_angle = deg_to_rad(50)
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.7
	shape.shape = cap
	shape.position.y = 0.85
	add_child(shape)

	model = PersonScript.new({
		"top": Color("9c3528"), "top2": Color("6e7148"), "bottom": Color("ece0cb"),
		"hair": Color("8a3322"), "hair_style": "short", "bag": Color("343132"), "camera": true
	})
	add_child(model)
	model.set_prop_camera()
	model.pose = "pocket"

	cam_pivot = Node3D.new()
	cam_pivot.top_level = true
	add_child(cam_pivot)
	spring = SpringArm3D.new()
	spring.spring_length = 4.0
	spring.margin = 0.25
	spring.collision_mask = 1
	var probe := SphereShape3D.new()
	probe.radius = 0.25
	spring.shape = probe
	cam_pivot.add_child(spring)
	cam = Camera3D.new()
	cam.fov = 62
	cam.far = 3000
	spring.add_child(cam)
	cam.current = true
	spring.add_excluded_object(get_rid())
	cam_pivot.global_position = global_position + Vector3(0, 1.5, 0)

func _unhandled_input(event: InputEvent) -> void:
	var mm := event as InputEventMouseMotion
	if mm and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens := 0.0022 if photo_mode else 0.003
		yaw -= mm.relative.x * sens
		pitch = clampf(pitch - mm.relative.y * sens, -1.15, 0.45)
		return
	var mb := event as InputEventMouseButton
	if mb and mb.pressed:
		if mb.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not frozen:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and not photo_mode:
			spring.spring_length = clampf(spring.spring_length - 0.35, 1.6, 8.0)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and not photo_mode:
			spring.spring_length = clampf(spring.spring_length + 0.35, 1.6, 8.0)

func key(a: int, b: int) -> float:
	return 1.0 if (Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b)) else 0.0

func _physics_process(delta: float) -> void:
	var input := Vector2(key(KEY_D, KEY_RIGHT) - key(KEY_A, KEY_LEFT), key(KEY_S, KEY_DOWN) - key(KEY_W, KEY_UP))
	if frozen or photo_mode:
		input = Vector2.ZERO
	var dir := Vector3(input.x, 0, input.y).rotated(Vector3.UP, yaw)
	if dir.length() > 1.0:
		dir = dir.normalized()
	var run := Input.is_physical_key_pressed(KEY_SHIFT)
	var target := (RUN if run else WALK) * dir.length()
	if carrying:
		target = minf(target, WALK * 0.85)
	spd = move_toward(spd, target, delta * 9.0)
	var move := dir.normalized() * spd if dir.length() > 0.01 else Vector3.ZERO
	velocity.x = move.x
	velocity.z = move.z
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= 18.0 * delta
	move_and_slide()
	if dir.length() > 0.05:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(-dir.x, -dir.z), clampf(delta * 10.0, 0, 1))
	if photo_mode:
		model.rotation.y = lerp_angle(model.rotation.y, yaw, clampf(delta * 12.0, 0, 1))
	var horizontal := Vector2(velocity.x, velocity.z).length()
	if photo_mode:
		model.pose = "photo"
	elif carrying:
		model.pose = "carry"
	elif model.pose == "photo":
		model.pose = "pocket"
	model.animate(delta, horizontal)

	# camera: over the shoulder in photo mode, behind and above otherwise
	var head_h := 1.62 if photo_mode else 1.5
	cam_pivot.global_position = cam_pivot.global_position.lerp(global_position + Vector3(0, head_h, 0), clampf(delta * 14.0, 0, 1))
	cam_pivot.rotation = Vector3(0, yaw, 0)
	spring.rotation.x = pitch
	var want_len := 0.35 if photo_mode else spring.spring_length
	if photo_mode:
		spring.spring_length = lerpf(spring.spring_length, want_len, clampf(delta * 10.0, 0, 1))
		cam.fov = lerpf(cam.fov, 38.0, clampf(delta * 6.0, 0, 1))
		cam.h_offset = lerpf(cam.h_offset, 0.32, clampf(delta * 8.0, 0, 1))
	else:
		cam.fov = lerpf(cam.fov, 62.0, clampf(delta * 6.0, 0, 1))
		cam.h_offset = lerpf(cam.h_offset, 0.0, clampf(delta * 8.0, 0, 1))
	model.visible = not (photo_mode and spring.spring_length < 0.6)

func set_photo_mode(on: bool) -> void:
	if on == photo_mode:
		return
	photo_mode = on
	if on:
		set_meta("saved_len", spring.spring_length)
	else:
		spring.spring_length = get_meta("saved_len", 4.0)

func face_towards(p: Vector3) -> void:
	var d := p - global_position
	d.y = 0
	if d.length() > 0.01:
		model.rotation.y = atan2(-d.x, -d.z)
