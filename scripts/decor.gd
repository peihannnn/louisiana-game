extends RefCounted
## Interior furnishing, all built in code: counters, benches, plants and light fittings.
## Everything is an original, generic design.

var world
var rng := RandomNumberGenerator.new()
var leaf_mesh: ArrayMesh

func _init(w) -> void:
	world = w
	rng.seed = 2026

func build(bench_spots: Array) -> void:
	leaf_mesh = _make_leaf()
	_downlights()
	for p in bench_spots:
		if _clear(Vector2(p.x, p.z), 1.6):
			_bench(p)
	_entrance()
	_cafe()
	_plants()

# ---------------------------------------------------------------- materials and shapes
func _mat(hex: String, rough: float, key: String, metal: float = 0.0) -> StandardMaterial3D:
	var m: StandardMaterial3D = world.mat(Color(hex), rough, "decor_" + key)
	m.metallic = metal
	return m

func _glow(hex: String, energy: float, key: String) -> StandardMaterial3D:
	var m := _mat(hex, 0.5, key)
	m.emission_enabled = true
	m.emission = Color(hex)
	m.emission_energy_multiplier = energy
	return m

func _node(pos: Vector3, rot_y: float = 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rot_y
	world.add_child(n)
	return n

func _mesh(parent: Node3D, mesh: Mesh, m: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi

func _cube(parent: Node3D, pos: Vector3, size: Vector3, m: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _mesh(parent, b, m, pos)

func _tube(parent: Node3D, pos: Vector3, top: float, bottom: float, height: float, m: Material) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = 24
	return _mesh(parent, c, m, pos)

func _solid(pos: Vector3, size: Vector3, rot_y: float = 0.0) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = pos
	cs.rotation.y = rot_y
	world.body.add_child(cs)

## False if p is within d metres of a door post, a stair or a ramp.
func _clear(p: Vector2, d: float) -> bool:
	for j: Vector2 in world.jamb_points:
		if j.distance_to(p) < d:
			return false
	for k in world.keepout:
		if (k[0] as Vector2).distance_to(p) < float(k[1]) + d * 0.5:
			return false
	return true

func _building(id: String) -> Dictionary:
	for b in world.site["buildings"]:
		if b["id"] == id:
			return b
	return {}

# ---------------------------------------------------------------- light fittings
## A small glowing disc in the ceiling wherever there is a lamp, so the light has a visible source.
func _downlights() -> void:
	var spots: Array = world.fittings
	var ring := CylinderMesh.new()
	ring.top_radius = 0.13
	ring.bottom_radius = 0.13
	ring.height = 0.025
	var lens := CylinderMesh.new()
	lens.top_radius = 0.085
	lens.bottom_radius = 0.085
	lens.height = 0.03
	var meshes := [ring, lens]
	var materials := [_mat("2b2d31", 0.4, "ring", 0.6), _glow("fff0d6", 2.2, "lens")]
	var drops := [0.0, -0.006]
	for k in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[k]
		mm.instance_count = spots.size()
		for i in spots.size():
			var p: Vector3 = spots[i]
			mm.set_instance_transform(i, Transform3D(Basis(), p + Vector3(0, drops[k], 0)))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = materials[k]
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(mmi)

## A plain dome pendant hanging from the ceiling, with a soft pool of light under it.
func _pendant(pos: Vector3, ceil_y: float) -> void:
	var n := _node(pos)
	var dome := SphereMesh.new()
	dome.radius = 0.22
	dome.height = 0.2
	dome.is_hemisphere = true
	_mesh(n, dome, _mat("27333a", 0.35, "shade", 0.5), Vector3.ZERO)
	_tube(n, Vector3(0, 0.005, 0), 0.17, 0.17, 0.01, _glow("ffdca8", 2.5, "bulb"))
	var cord := maxf(0.05, ceil_y - pos.y - 0.2)
	_tube(n, Vector3(0, 0.2 + cord / 2.0, 0), 0.006, 0.006, cord, _mat("1b1c1f", 0.6, "cord"))
	var l := OmniLight3D.new()
	l.position = Vector3(0, -0.15, 0)
	l.light_color = Color("ffd9a6")
	l.light_energy = 0.4
	l.omni_range = 3.5
	l.distance_fade_enabled = true
	l.distance_fade_begin = 25.0
	l.distance_fade_length = 8.0
	n.add_child(l)

# ---------------------------------------------------------------- furniture
## A counter, long along local x, with the customer side towards local +z.
## Oak battens cover the front between slat_from and slat_to.
func _counter(pos: Vector3, rot_y: float, length: float, slat_from: float, slat_to: float) -> void:
	var n := _node(pos, rot_y)
	var oak := _mat("b98a58", 0.5, "oak")
	var oak_light := _mat("d2a874", 0.45, "oaklight")
	var dark := _mat("24262a", 0.5, "plinthdark")
	var stone := _mat("d9d2c6", 0.2, "countertop")
	_cube(n, Vector3(0, 0.05, 0), Vector3(length - 0.16, 0.1, 0.62), dark)
	_cube(n, Vector3(0, 0.575, 0), Vector3(length, 0.95, 0.76), oak)
	_cube(n, Vector3(0, 1.08, 0.04), Vector3(length + 0.12, 0.06, 0.92), stone)
	var x := slat_from
	while x <= slat_to:
		_cube(n, Vector3(x, 0.575, 0.395), Vector3(0.045, 0.93, 0.03), oak_light)
		x += 0.09
	_solid(pos + Vector3(0, 0.55, 0), Vector3(length, 1.1, 0.8), rot_y)
	# a screen facing the staff, and a stack of leaflets for visitors
	_cube(n, Vector3(0.7, 1.2, -0.12), Vector3(0.05, 0.18, 0.05), dark)
	_cube(n, Vector3(0.7, 1.4, -0.12), Vector3(0.46, 0.29, 0.03), dark)
	_cube(n, Vector3(0.7, 1.4, -0.138), Vector3(0.42, 0.25, 0.005), _glow("8fb3d9", 0.6, "screen"))
	for k in 4:
		var sheet := _cube(n, Vector3(-0.85, 1.115 + k * 0.008, 0.18), Vector3(0.22, 0.007, 0.3), _mat("f4efe6", 0.8, "leaflet"))
		sheet.rotation.y = rng.randf_range(-0.12, 0.12)

func _bench(pos: Vector3) -> void:
	var n := _node(pos)
	var oak := _mat("c89c68", 0.4, "benchoak")
	var steel := _mat("2a2c30", 0.35, "steel", 0.7)
	for k in 5:
		_cube(n, Vector3(0, 0.44, -0.28 + k * 0.14), Vector3(2.6, 0.06, 0.115), oak)
	for x in [-1.05, 1.05]:
		_cube(n, Vector3(x, 0.39, 0), Vector3(0.06, 0.04, 0.66), steel)
		for z in [-0.28, 0.28]:
			_cube(n, Vector3(x, 0.2, z), Vector3(0.05, 0.4, 0.05), steel)
	_solid(pos + Vector3(0, 0.25, 0), Vector3(2.6, 0.5, 0.7))

func _entrance() -> void:
	var d: Vector2 = world.DESK_XZ
	var p := Vector3(d.x, world.ground_y(d.x, d.y), d.y)
	_counter(p, -PI / 2.0, 2.2, -0.95, 0.95)
	var b := _building("185761307")
	if b.is_empty():
		return
	for dz in [-0.8, 0.8]:
		_pendant(p + Vector3(0, 2.45, dz), float(b["roof_y"]))

func _cafe() -> void:
	var p := Vector3(82.0, world.ground_y(82.0, -24.2), -24.2)
	var rot := 0.204
	_counter(p, rot, 5.0, -2.4, 2.4)
	var b := _building("185761321")
	if b.is_empty():
		return
	for dx in [-1.6, 0.0, 1.6]:
		_pendant(p + Vector3(dx, 2.35, 0).rotated(Vector3.UP, rot), float(b["roof_y"]))

# ---------------------------------------------------------------- plants
func _make_leaf() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 7
	for i: int in steps:
		var t0 := i / float(steps)
		var t1 := (i + 1) / float(steps)
		var w0 := pow(maxf(0.0, sin(PI * t0)), 0.8) * 0.5
		var w1 := pow(maxf(0.0, sin(PI * t1)), 0.8) * 0.5
		var m0 := Vector3(0, -0.22 * t0 * t0, t0)
		var m1 := Vector3(0, -0.22 * t1 * t1, t1)
		for side in [-1.0, 1.0]:
			var a: Vector3 = m0 + Vector3(side * w0, 0.12 * w0, 0)
			var c: Vector3 = m1 + Vector3(side * w1, 0.12 * w1, 0)
			for v in [m0, a, c, m0, c, m1]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	return st.commit()

## kind 0: a small indoor tree with broad leaves. kind 1: long strap leaves rising from the pot.
func _plant(pos: Vector3, kind: int) -> void:
	var n := _node(pos, rng.randf() * TAU)
	var pot := _mat("b8694a" if kind == 0 else "e6e1d8", 0.65, "pot%d" % kind)
	_tube(n, Vector3(0, 0.24, 0), 0.27, 0.19, 0.48, pot)
	_tube(n, Vector3(0, 0.485, 0), 0.245, 0.245, 0.02, _mat("3b2a1f", 0.95, "soil"))
	if kind == 0:
		_tube(n, Vector3(0, 0.95, 0), 0.02, 0.035, 0.95, _mat("6b5138", 0.9, "stem"))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = leaf_mesh
	mm.instance_count = 56 if kind == 0 else 34
	for i: int in mm.instance_count:
		var yaw := i * 2.39996 + rng.randf_range(-0.2, 0.2)
		var at := Vector3(0, 0.5, 0)
		var pitch := rng.randf_range(-1.35, -0.75)
		var size := Vector3(0.1, 0.75, rng.randf_range(0.65, 1.05))
		if kind == 0:
			var h := i / float(mm.instance_count)
			var reach := 0.04 + sin(PI * h) * 0.16
			at = Vector3(sin(yaw) * reach, 0.95 + h * 0.75, cos(yaw) * reach)
			pitch = rng.randf_range(-0.6, 0.25)
			size = Vector3(0.19, 0.25, rng.randf_range(0.2, 0.3))
		var bas := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Basis.from_scale(size)
		mm.set_instance_transform(i, Transform3D(bas, at))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _mat("4f7a3a" if kind == 0 else "5d8248", 0.55, "leaf%d" % kind)
	n.add_child(mmi)
	_solid(pos + Vector3(0, 0.4, 0), Vector3(0.5, 0.8, 0.5))

## Plants stand at the ends of window walls, where they never cover a picture.
func _plants() -> void:
	var count := {}
	var placed: Array[Vector3] = []
	for w in world.site["walls"]:
		if int(w[10]) != 1:
			continue
		var id: String = w[11]
		if not world.room_by_id.has(id):
			continue
		var room: Dictionary = world.room_by_id[id]
		if room["kind"] == "corridor" or int(count.get(id, 0)) >= 3:
			continue
		var a := Vector2(float(w[0]), float(w[1]))
		var b := Vector2(float(w[2]), float(w[3]))
		var length := a.distance_to(b)
		if length < 2.4 or absf(float(w[4]) - float(w[5])) > 0.05:
			continue
		var q := a.lerp(b, 0.7 / length) + Vector2(float(w[8]), float(w[9])) * 0.65
		var poly: PackedVector2Array = room["poly"]
		if not Geometry2D.is_point_in_polygon(q, poly):
			continue
		var p := Vector3(q.x, float(w[4]), q.y)
		if not _clear(q, 1.6):
			continue
		var crowded := false
		for other in placed:
			if other.distance_to(p) < 4.0:
				crowded = true
		if crowded:
			continue
		_plant(p, placed.size() % 2)
		placed.append(p)
		count[id] = int(count.get(id, 0)) + 1
