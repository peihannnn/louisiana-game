extends Node3D
## A stylized person built from simple soft shapes, posed and animated in code.
## Faces -Z. Poses: idle, walk, sit, photo, carry, look, pocket.

var cfg := {}
var body: Node3D
var torso: MeshInstance3D
var head: Node3D
var legs: Array = []
var knees: Array = []
var arms: Array = []
var elbows: Array = []
var pose := "idle"
var phase := 0.0
var t := 0.0
var prop: Node3D = null

static func mat(col: Color, rough: float = 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m

func _init(c: Dictionary = {}) -> void:
	cfg = {
		"skin": Color("f1caa8"), "top": Color("a33a2c"), "top2": Color("6e7148"),
		"bottom": Color("efe2cc"), "shoes": Color("f4f1ea"), "hair": Color("8e3624"),
		"hair_style": "short", "hat": null, "bag": Color("3b3838"), "skirt": false,
		"scale": 1.0, "camera": false
	}
	for k in c:
		cfg[k] = c[k]
	t = randf() * 10.0
	_build()

func _part(mesh: Mesh, m: Material, parent: Node3D, pos: Vector3, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)
	return mi

func _capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 16
	c.rings = 6
	return c

func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 20
	s.rings = 12
	return s

func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

func _build() -> void:
	var s: float = cfg["scale"]
	scale = Vector3(s, s, s)
	var skin := mat(cfg["skin"], 0.7)
	var top := mat(cfg["top"])
	var bottom := mat(cfg["bottom"])
	var shoes := mat(cfg["shoes"], 0.6)
	var hair := mat(cfg["hair"], 0.75)

	body = Node3D.new()
	body.position = Vector3(0, 0.92, 0)
	add_child(body)

	# legs: wide trousers, or bare shins under a skirt
	for side in [-1, 1]:
		var hip := Node3D.new()
		hip.position = Vector3(side * 0.1, 0, 0)
		body.add_child(hip)
		var thigh_m: Material = skin if cfg["skirt"] else bottom
		_part(_capsule(0.082, 0.5), thigh_m, hip, Vector3(0, -0.23, 0))
		var knee := Node3D.new()
		knee.position = Vector3(0, -0.45, 0)
		hip.add_child(knee)
		_part(_capsule(0.078 if not cfg["skirt"] else 0.055, 0.48), thigh_m, knee, Vector3(0, -0.21, 0))
		_part(_box(0.11, 0.07, 0.24), shoes, knee, Vector3(0, -0.44, -0.045))
		legs.append(hip)
		knees.append(knee)
	if cfg["skirt"]:
		var skirt := CylinderMesh.new()
		skirt.top_radius = 0.17
		skirt.bottom_radius = 0.3
		skirt.height = 0.7
		_part(skirt, bottom, body, Vector3(0, -0.3, 0))
	else:
		_part(_capsule(0.17, 0.36), bottom, body, Vector3(0, 0.02, 0), Vector3(1.05, 1, 0.8))

	# torso: an oversized shirt-jacket or blouse, with the inner layer at the collar
	torso = _part(_capsule(0.175, 0.66), top, body, Vector3(0, 0.3, 0), Vector3(1.12, 1, 0.78))
	_part(_capsule(0.06, 0.14), mat(cfg["top2"]), body, Vector3(0, 0.58, -0.05))
	_part(_capsule(0.05, 0.14), skin, body, Vector3(0, 0.63, 0))

	# arms
	for side in [-1, 1]:
		var sh := Node3D.new()
		sh.position = Vector3(side * 0.215, 0.52, 0)
		body.add_child(sh)
		_part(_capsule(0.06, 0.34), top, sh, Vector3(0, -0.15, 0))
		var el := Node3D.new()
		el.position = Vector3(0, -0.3, 0)
		sh.add_child(el)
		_part(_capsule(0.055, 0.3), top, el, Vector3(0, -0.13, 0))
		_part(_sphere(0.047), skin, el, Vector3(0, -0.29, 0))
		arms.append(sh)
		elbows.append(el)

	# head and hair
	head = Node3D.new()
	head.position = Vector3(0, 0.78, 0)
	body.add_child(head)
	_part(_sphere(0.112), skin, head, Vector3.ZERO, Vector3(0.93, 1.06, 0.98))
	var style: String = cfg["hair_style"]
	_part(_sphere(0.122), hair, head, Vector3(0, 0.035, 0.018), Vector3(1.0, 0.92, 1.02))
	match style:
		"short":
			_part(_sphere(0.1), hair, head, Vector3(0, -0.02, 0.05), Vector3(1.05, 0.9, 0.9))
			_part(_sphere(0.06), hair, head, Vector3(-0.03, 0.07, -0.085), Vector3(1.6, 0.6, 0.7))
		"long":
			_part(_capsule(0.1, 0.34), hair, head, Vector3(0, -0.12, 0.05), Vector3(1.15, 1, 0.7))
		"bun":
			_part(_sphere(0.06), hair, head, Vector3(0, 0.02, 0.13))
		"grey":
			pass
	if cfg["hat"] != null:
		var hm := mat(cfg["hat"])
		var brim := CylinderMesh.new()
		brim.top_radius = 0.2
		brim.bottom_radius = 0.2
		brim.height = 0.02
		_part(brim, hm, head, Vector3(0, 0.1, 0))
		var crown := CylinderMesh.new()
		crown.top_radius = 0.1
		crown.bottom_radius = 0.115
		crown.height = 0.09
		_part(crown, hm, head, Vector3(0, 0.15, 0))

	# crossbody bag on the left hip
	if cfg["bag"] != null:
		var bm := mat(cfg["bag"], 0.6)
		_part(_box(0.08, 0.22, 0.26), bm, body, Vector3(-0.26, 0.05, 0.02))
		var strap := _part(_box(0.035, 0.75, 0.02), bm, body, Vector3(0.0, 0.33, -0.15))
		strap.rotation.z = -0.62
		var strap2 := _part(_box(0.035, 0.75, 0.02), bm, body, Vector3(0.0, 0.33, 0.15))
		strap2.rotation.z = -0.62

	if cfg["camera"]:
		set_prop_camera()

func set_prop_camera() -> void:
	clear_prop()
	prop = Node3D.new()
	_part(_box(0.14, 0.09, 0.07), mat(Color("1f1f22"), 0.4), prop, Vector3.ZERO)
	var lens := CylinderMesh.new()
	lens.top_radius = 0.035
	lens.bottom_radius = 0.035
	lens.height = 0.08
	var l := _part(lens, mat(Color("2b2b2e"), 0.3), prop, Vector3(0, 0, -0.07))
	l.rotation.x = PI / 2
	prop.position = Vector3(0, 0.74, -0.22)
	prop.visible = false
	body.add_child(prop)

func set_prop_frame(tex: Texture2D) -> void:
	clear_prop()
	prop = Node3D.new()
	_part(_box(0.9, 0.7, 0.05), mat(Color("d8c3a0")), prop, Vector3.ZERO)
	var pic := StandardMaterial3D.new()
	pic.albedo_texture = tex
	_part(_box(0.8, 0.6, 0.06), pic, prop, Vector3(0, 0, 0))
	prop.position = Vector3(0, 0.22, -0.38)
	body.add_child(prop)

func clear_prop() -> void:
	if prop:
		prop.queue_free()
		prop = null

## Advance the animation. speed is ground speed in m/s.
func animate(delta: float, speed: float) -> void:
	t += delta
	var p := pose
	if speed > 0.15 and pose != "sit" and pose != "carry":
		p = "walk"
	var tgt_body_y := 0.92
	var L := [0.0, 0.0]
	var K := [0.0, 0.0]
	var A := [0.0, 0.0]
	var E := [0.0, 0.0]
	var AZ := [0.06, -0.06]
	var head_y := 0.0
	var head_x := 0.0
	match p:
		"walk":
			phase += delta * speed * 3.1
			var sw := sin(phase)
			var amp := clampf(speed / 2.2, 0.5, 1.15)
			L = [sw * 0.5 * amp, -sw * 0.5 * amp]
			K = [-maxf(0.0, -sw) * 0.7 * amp - 0.05, -maxf(0.0, sw) * 0.7 * amp - 0.05]
			A = [-sw * 0.38 * amp, sw * 0.38 * amp]
			E = [0.25, 0.25]
			tgt_body_y = 0.92 + absf(sin(phase)) * 0.025
		"sit":
			tgt_body_y = 0.5
			L = [1.5, 1.4]
			K = [-1.45, -1.5]
			A = [0.5, 0.45]
			E = [0.9, 1.0]
			head_y = sin(t * 0.4) * 0.35
		"photo":
			A = [1.25, 1.25]
			E = [1.55, 1.55]
			AZ = [0.25, -0.25]
			head_x = 0.08
		"carry":
			phase += delta * speed * 3.1
			var sw2 := sin(phase) if speed > 0.15 else 0.0
			L = [sw2 * 0.45, -sw2 * 0.45]
			K = [-maxf(0.0, -sw2) * 0.6, -maxf(0.0, sw2) * 0.6]
			A = [0.95, 0.95]
			E = [0.35, 0.35]
			AZ = [0.3, -0.3]
		"pocket":
			A = [-0.12, -0.12]
			E = [0.55, 0.55]
			AZ = [0.22, -0.22]
			head_y = sin(t * 0.3) * 0.25
		"look":
			A = [0.05, 0.05]
			head_y = sin(t * 0.35) * 0.5
			head_x = -0.08
		_:
			head_y = sin(t * 0.27) * 0.18
	var k := clampf(delta * 12.0, 0.0, 1.0)
	body.position.y = lerpf(body.position.y, tgt_body_y, k)
	for i in 2:
		legs[i].rotation.x = lerp_angle(legs[i].rotation.x, L[i], k)
		knees[i].rotation.x = lerp_angle(knees[i].rotation.x, K[i], k)
		arms[i].rotation.x = lerp_angle(arms[i].rotation.x, A[i], k)
		arms[i].rotation.z = lerp_angle(arms[i].rotation.z, AZ[i], k)
		elbows[i].rotation.x = lerp_angle(elbows[i].rotation.x, E[i], k)
	head.rotation.y = lerp_angle(head.rotation.y, head_y, k * 0.5)
	head.rotation.x = lerp_angle(head.rotation.x, head_x, k * 0.5)
	# breathing
	torso.scale.y = 1.0 + sin(t * 1.6) * 0.008
	if prop and cfg["camera"]:
		prop.visible = (p == "photo")
