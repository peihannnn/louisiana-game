extends CharacterBody3D
## A visitor or member of staff who walks the museum on a little routine of their own.
## Routine steps:
##   {"go": Vector3}                 walk there (found on the museum's walkable map)
##   {"wander": [Vector3, ...]}      walk to one of these, chosen at random
##   {"wait": seconds, "pose": "look", "face": Vector3}

const PersonScript := preload("res://scripts/person.gd")

var id := ""
var display_name := ""
var model
var routine: Array = []
var step := 0
var path: PackedVector3Array = PackedVector3Array()
var path_i := 0
var wait_left := 0.0
var talking := false
var talk_target := Vector3.ZERO
var speed := 1.25
var stuck := 0.0
var retry := 0.0
var face_after = null
var world

func setup(_id: String, _name: String, look: Dictionary, _routine: Array, _world) -> void:
	id = _id
	display_name = _name
	routine = _routine
	world = _world
	model = PersonScript.new(look)
	speed = randf_range(1.05, 1.35)

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.7
	shape.shape = cap
	shape.position.y = 0.85
	add_child(shape)
	add_child(model)
	step = randi() % maxi(1, routine.size())
	_begin_step()

func _begin_step() -> void:
	if routine.is_empty():
		return
	var s: Dictionary = routine[step % routine.size()]
	path = PackedVector3Array()
	path_i = 0
	wait_left = 0.0
	var goal = null
	if s.has("go"):
		goal = s["go"]
	elif s.has("wander"):
		var opts: Array = s["wander"]
		goal = opts[randi() % opts.size()]
	if goal != null:
		var g: Vector3 = goal
		path = world.nav_path(global_position, g + Vector3(randf_range(-1.2, 1.2), 0, randf_range(-1.2, 1.2)))
		if path.is_empty() and not world.is_nav_ready:
			retry = 1.5   # the walkable map isn't ready yet: try again shortly
	if s.has("wait"):
		wait_left = float(s["wait"]) * randf_range(0.8, 1.3)
	face_after = s.get("face", null)
	if face_after != null and path.is_empty():
		face(face_after)
		face_after = null
	if s.has("pose"):
		model.pose = s["pose"]
	elif not path.is_empty():
		model.pose = "idle"

func face(p: Vector3) -> void:
	var d: Vector3 = p - global_position
	d.y = 0
	if d.length() > 0.01:
		model.rotation.y = atan2(-d.x, -d.z)

func talk_to(p: Vector3) -> void:
	talking = true
	talk_target = p
	if model.pose != "sit":
		model.pose = "idle"

func end_talk() -> void:
	talking = false
	_begin_step()

func _physics_process(delta: float) -> void:
	var hv := 0.0
	if talking:
		if model.pose != "sit":
			var d: Vector3 = talk_target - global_position
			d.y = 0
			model.rotation.y = lerp_angle(model.rotation.y, atan2(-d.x, -d.z), clampf(delta * 6.0, 0, 1))
		velocity = Vector3(0, velocity.y, 0)
	elif retry > 0.0:
		retry -= delta
		velocity.x = 0
		velocity.z = 0
		if retry <= 0.0:
			_begin_step()
	elif path_i < path.size():
		var tgt: Vector3 = path[path_i]
		var d: Vector3 = tgt - global_position
		d.y = 0
		if d.length() < 0.45:
			path_i += 1
			stuck = 0.0
		else:
			var dir := d.normalized()
			velocity.x = dir.x * speed
			velocity.z = dir.z * speed
			model.rotation.y = lerp_angle(model.rotation.y, atan2(-dir.x, -dir.z), clampf(delta * 7.0, 0, 1))
			hv = speed
			if get_real_velocity().length() < 0.2:
				stuck += delta
				if stuck > 1.5:
					path_i += 1
					stuck = 0.0
			else:
				stuck = 0.0
	else:
		velocity.x = 0
		velocity.z = 0
		if face_after != null:
			face(face_after)
			face_after = null
		if wait_left > 0.0:
			wait_left -= delta
		else:
			step += 1
			_begin_step()
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= 18.0 * delta
	if model.pose != "sit":
		move_and_slide()
	model.animate(delta, hv)
