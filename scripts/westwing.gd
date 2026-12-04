extends RefCounted
## The West Wing interior (Remedios Varo): a lower timber ceiling, partition walls that make a
## smaller room inside the long hall, one focal stand-in with two smaller ones, a bench, track
## lights, and staged warm light with rose-lavender shade. The building itself is unchanged.

var world
var expo
var C := Vector2.ZERO      # room centre
var D := Vector2.ZERO      # along the hall, towards the glass and the doors (north-east)
var N := Vector2.ZERO      # across the hall, from the north-west wall inwards
var nw_v := 0.0            # where the north-west wall is, across the hall
var se_v := 0.0            # and the south-east wall
var ceil_h := 0.0          # world height of the new ceiling
var poly := PackedVector2Array()

const FOCAL_U := 1.0       # the focal partition, across the hall (Bo's first stop stays in front of it)
const RAIL_U := 3.4        # track in front of it
const FRAME_U := 7.8       # the two returns line up here and frame the view from the doors

func _init(w, e) -> void:
	world = w
	expo = e
	var r: Dictionary = world.room_by_id[world.WEST_WING]
	poly = r["poly"]
	C = Vector2(r["center"].x, r["center"].z)
	var best := 0.0
	for wl in world.walls_by_room[world.WEST_WING]:
		var a := Vector2(float(wl[0]), float(wl[1]))
		var b := Vector2(float(wl[2]), float(wl[3]))
		if int(wl[10]) == 0 and a.distance_to(b) > best:
			best = a.distance_to(b)
			D = (b - a).normalized()
			N = Vector2(float(wl[8]), float(wl[9]))
			nw_v = (a - C).dot(N)
	var se_len := 0.0
	for wl in world.walls_by_room[world.WEST_WING]:
		var a := Vector2(float(wl[0]), float(wl[1]))
		var b := Vector2(float(wl[2]), float(wl[3]))
		if int(wl[10]) == 0 and Vector2(float(wl[8]), float(wl[9])).dot(N) < -0.9 and a.distance_to(b) > se_len:
			se_len = a.distance_to(b)
			se_v = (a - C).dot(N)
	ceil_h = _floor(Vector2.ZERO) + world.WW_CEILING

func _p(u: float, v: float) -> Vector2:
	return C + D * u + N * v

func _floor(q: Vector2) -> float:
	var p := C + q
	return world.ground_y(p.x, p.y)

func _at(u: float, v: float, h: float) -> Vector3:
	var p := _p(u, v)
	return Vector3(p.x, world.ground_y(p.x, p.y) + h, p.y)

## rot_y that points a node's local +z along a direction on the ground
func _facing(f: Vector2) -> float:
	return atan2(f.x, f.y)

## rot_y that lays a box's local x along a direction on the ground
func _along(f: Vector2) -> float:
	return atan2(-f.y, f.x)

func build() -> void:
	_ceiling()
	_partitions()
	_art()
	_track()
	_bench()
	_console()
	_light()

# ---------------------------------------------------------------- shell
func _ceiling() -> void:
	var st: SurfaceTool = world._new_st()
	var ys := PackedFloat32Array()
	for q in poly:
		ys.append(ceil_h)
	var faces: PackedVector3Array = world._cap(st, poly, ys, -1.0, 0.0, world._run_angle(poly))
	world._commit(st, world.textured_mat(world.honey_slat_texture(), 0.6, "honeyslats"))
	var cs := CollisionShape3D.new()
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(faces)
	cs.shape = sh
	world.body.add_child(cs)

func _wall(u: float, v: float, along: Vector2, length: float) -> void:
	var base := _at(u, v, 0.0)
	var h := ceil_h - base.y + 0.05
	var rot := _along(along)
	world._box(null, base + Vector3(0, h / 2.0 - 0.02, 0), Vector3(length, h, 0.3), world.mats["white"], true, rot)
	world._box(null, base + Vector3(0, 0.06, 0), Vector3(length + 0.02, 0.12, 0.33), world.mat(Color("6e6258"), 0.6, "trim"), false, rot)

func _partitions() -> void:
	# the focal wall: free-standing across the hall, with wide openings either side
	_wall(FOCAL_U, 0.0, N, 12.0)
	# a short return off the north-west wall, which turns the entrance end into a room
	_wall(FRAME_U, nw_v + 2.5, N, 5.0)
	# and one off the south-east wall in line with it, leaving a wide opening between them
	_wall(FRAME_U, se_v - 2.5, N, 5.0)

# ---------------------------------------------------------------- art
## An original abstract: soft blocks, arcs and half-discs in a warm palette, with paper grain.
func _panel(seed_v: int, w: int, h: int, pal: Array) -> ImageTexture:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGB8)
	img.fill(pal[0])
	var shapes: Array = []
	var cols := r.randi_range(2, 3)
	for k in 6:
		var cx := (k % cols + r.randf_range(0.2, 0.8)) / float(cols)
		var cy := r.randf_range(0.15, 0.85)
		shapes.append([r.randi_range(0, 2), Vector2(cx * w, cy * h), r.randf_range(0.18, 0.32) * minf(w, h) * 1.4, pal[1 + k % (pal.size() - 1)], r.randi_range(0, 3)])
	for y in h:
		for x in w:
			var p := Vector2(x, y)
			var c: Color = pal[0]
			for s in shapes:
				var o: Vector2 = s[1]
				var rad: float = s[2]
				var q := p - o
				var edge: float = (world._vnoise(x * 0.09, y * 0.09) - 0.5) * 1.2
				var inside := false
				match int(s[0]):
					0:   # a block with soft corners
						inside = absf(q.x) < rad + edge and absf(q.y) < rad * 0.7 + edge
					1:   # a half-disc, facing one of four ways
						var half: bool = [q.y < 0, q.y > 0, q.x < 0, q.x > 0][int(s[4])]
						inside = half and q.length() < rad + edge
					_:   # a thick arc
						var d := q.length()
						var quarter: bool = [q.x > 0 and q.y < 0, q.x < 0 and q.y < 0, q.x < 0 and q.y > 0, q.x > 0 and q.y > 0][int(s[4])]
						inside = quarter and d > rad * 0.55 + edge and d < rad + edge
				if inside:
					c = s[3]
			var g: float = (world._vnoise(x * 0.6, y * 0.6) - 0.5) * 0.035 + (world._vnoise(x * 0.05 + 3.0, y * 0.05) - 0.5) * 0.03
			img.set_pixel(x, y, c.lightened(g) if g > 0 else c.darkened(-g))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _work(u: float, v: float, h: float, face: Vector2, size: Vector2, tex: Texture2D, light_from: Vector3, energy: float, caption: String) -> void:
	var pos := _at(u, v, h)
	var rot := _facing(face)
	expo._frame(pos, rot, size, tex, Color("b98a5a"), light_from, energy)
	var side := Vector3(cos(rot), 0, -sin(rot))
	expo._label(pos + Vector3.UP * (0.25 - h + 1.25) + side * (size.x / 2.0 + 0.18), rot, caption, 18, 0, Color("3a3a3a"))

func _art() -> void:
	var warm := [Color("eee4d1"), Color("c8714c"), Color("7c8443"), Color("dcbf98"), Color("b9603f")]
	var dusk := [Color("ece3d6"), Color("6f6a9e"), Color("cfc2dd"), Color("e7d3b8")]
	var rose := [Color("f1e6d8"), Color("c9877f"), Color("7f8c49"), Color("e3c4b4")]
	var works: Array = expo.EXPOS[0]["works"]
	var who := "Remedios Varo"
	# the focal work, big enough to read from across the room
	var face := FOCAL_U + 0.18
	var drop := ceil_h - _at(face, 0, 0).y - 0.1
	_work(face, 0.0, 1.85, D, Vector2(3.4, 2.1), _panel(11, 800, 500, warm), Vector3(0, drop - 1.85, RAIL_U - face), 2.4,
		"%s\n%s, %s\n(stand-in)" % [who, works[0][0], works[0][1]])
	_work(face, 4.5, 1.75, D, Vector2(1.4, 1.75), _panel(23, 260, 320, rose), Vector3(0, drop - 1.75, RAIL_U - face), 1.8,
		"%s\n%s, %s\n(stand-in)" % [who, works[1][0], works[1][1]])
	# on the north-west wall, seen on the left as you come in
	var wall_v := nw_v + 0.19
	_work(3.0, wall_v, 1.75, N, Vector2(1.4, 1.75), _panel(37, 260, 320, dusk), Vector3(0, drop - 1.75, 2.0), 1.8,
		"%s\n%s, %s\n(stand-in)" % [who, works[2][0], works[2][1]])

# ---------------------------------------------------------------- fittings and furniture
func _track() -> void:
	var rail_m: Material = world.mat(Color("eeeae4"), 0.4, "rail")
	var y := ceil_h - 0.03
	var a := _p(RAIL_U, -5.0)
	var b := _p(RAIL_U, 5.6)
	world._box(null, Vector3((a.x + b.x) / 2.0, y, (a.y + b.y) / 2.0), Vector3(10.6, 0.035, 0.05), rail_m, false, _along(N))
	a = _p(1.6, nw_v + 2.0)
	b = _p(6.0, nw_v + 2.0)
	world._box(null, Vector3((a.x + b.x) / 2.0, y, (a.y + b.y) / 2.0), Vector3(4.4, 0.035, 0.05), rail_m, false, _along(D))
	# two unlit heads, so the tracks don't look half-empty
	for q in [_p(RAIL_U, -3.4), _p(5.4, nw_v + 2.0)]:
		var can := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.045
		cm.bottom_radius = 0.055
		cm.height = 0.15
		can.mesh = cm
		can.material_override = rail_m
		can.position = Vector3(q.x, y - 0.11, q.y)
		can.rotation = Vector3(0.5, _facing(-D), 0)
		world.add_child(can)

func _bench() -> void:
	var oak: Material = world.mat(Color("b88a5a"), 0.55, "benchoakdeep")
	var rot := _along(N)
	var c := _at(6.0, 0.0, 0.0)
	world._box(null, c + Vector3(0, 0.395, 0), Vector3(2.4, 0.15, 0.55), oak, false, rot)
	for s in [-1.02, 1.02]:
		var q := _at(6.0, s, 0.0)
		world._box(null, q + Vector3(0, 0.16, 0), Vector3(0.18, 0.32, 0.5), oak, false, rot)
	# taller than the seat, so the walkable map routes round it instead of reading it as a step
	var block: MeshInstance3D = world._box(null, c + Vector3(0, 0.4, 0), Vector3(2.4, 0.8, 0.55), oak, true, rot)
	block.visible = false

func _console() -> void:
	var rot := _along(D)
	var v := nw_v + 0.16 + 0.24
	var c := _at(6.0, v, 0.0)
	world._box(null, c + Vector3(0, 0.4, 0), Vector3(1.3, 0.8, 0.4), world.mats["white"], true, rot)
	world._box(null, c + Vector3(0, 0.83, 0), Vector3(1.5, 0.06, 0.46), world.mat(Color("c99158"), 0.5, "honeyoak"), false, rot)
	# a cream vase with a few leafy stems
	var vase := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.12
	sm.height = 0.3
	vase.mesh = sm
	vase.material_override = world.mat(Color("eee4d4"), 0.45, "vase")
	vase.position = c + Vector3(0, 1.0, 0) + Vector3(D.x, 0, D.y) * 0.35
	world.add_child(vase)
	var stem_m: Material = world.mat(Color("5c4a32"), 0.8, "stemdark")
	var leaf_m: Material = world.mat(Color("5f7f45"), 0.6, "sprigleaf")
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var leaf := SphereMesh.new()
	leaf.radius = 0.035
	leaf.height = 0.03
	for k in 5:
		var tilt := Vector3(r.randf_range(-0.5, 0.5), 1.0, r.randf_range(-0.5, 0.5)).normalized()
		var length := r.randf_range(0.45, 0.75)
		var stem := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.004
		cy.bottom_radius = 0.006
		cy.height = length
		stem.mesh = cy
		stem.material_override = stem_m
		var foot := vase.position + Vector3(0, 0.12, 0)
		stem.transform = Transform3D(Basis(Quaternion(Vector3.UP, tilt)), foot + tilt * length / 2.0)
		world.add_child(stem)
		for j in 7:
			var l := MeshInstance3D.new()
			l.mesh = leaf
			l.material_override = leaf_m
			var t := 0.3 + j * 0.1
			var off := Vector3(r.randf_range(-1, 1), 0, r.randf_range(-1, 1)).normalized() * 0.05
			l.position = foot + tilt * length * t + off
			l.scale = Vector3(1.0, 0.5, 1.9)
			l.rotation = Vector3(r.randf_range(-0.6, 0.6), r.randf() * TAU, 0)
			world.add_child(l)

# ---------------------------------------------------------------- light
## Three tall glazing panes with soft edges, for the staged sun. The faintest trace of foliage
## falls only on the outer rim of the patch; the panes themselves are clean.
func _window_panes() -> ImageTexture:
	var w := 384
	var h := 256
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGB8)
	var soft := 0.035
	for y in h:
		var fy := y / float(h)
		var vert := smoothstep(0.1, 0.1 + soft, fy) * (1.0 - smoothstep(0.9 - soft, 0.9, fy))
		for x in w:
			var fx := x / float(w)
			var pane := 0.0
			for k in 3:
				var a := 0.08 + k * 0.29
				var b := a + 0.25
				pane = maxf(pane, smoothstep(a, a + soft, fx) * (1.0 - smoothstep(b - soft, b, fx)))
			var lit := pane * vert
			var rim := 1.0 - minf(minf(fx, 1.0 - fx), minf(fy, 1.0 - fy)) / 0.18
			if rim > 0.0:
				var leaf: float = smoothstep(0.58, 0.68, world._vnoise(x * 0.12, y * 0.12))
				lit *= 1.0 - 0.15 * leaf * clampf(rim, 0.0, 1.0)
			img.set_pixel(x, y, Color(lit, lit, lit))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _light() -> void:
	# rose-lavender shade: a local ambient for this room only
	var probe := ReflectionProbe.new()
	probe.name = "WestWingAmbient"
	var x3 := Vector3(N.x, 0, N.y)
	var z3 := Vector3(D.x, 0, D.y)
	var o := _p(-4.4, 0.75)
	probe.transform = Transform3D(Basis(x3, Vector3.UP, z3), Vector3(o.x, _floor(Vector2.ZERO) + 2.2, o.y))
	probe.size = Vector3(27.0, 5.2, 41.5)
	probe.interior = true
	probe.box_projection = true
	probe.blend_distance = 1.0
	probe.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	probe.ambient_color = Color("e3d0cc")
	probe.ambient_color_energy = 0.5
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	world.add_child(probe)
	# staged low sun through the glass end: one window-shaped patch falling diagonally across the
	# floor and onto the end and entrance face of the left-hand return. Its range stops short of the side work and the focal
	# wall, so all three works stay evenly lit by their own track lights.
	var sl := SpotLight3D.new()
	sl.name = "SunPatch"
	sl.set_meta("staged_sun", true)
	var from := _at(15.6, 3.0, world.WW_CEILING - 1.1)
	var to := _at(FRAME_U + 0.8, -5.6, 0.6)
	world.add_child(sl)
	sl.look_at_from_position(from, to, Vector3.UP)
	sl.light_color = Color("ffc995")
	sl.light_energy = 8.0
	sl.light_specular = 0.25
	sl.spot_range = from.distance_to(to) + 1.2
	sl.spot_angle = 34.0
	sl.spot_angle_attenuation = 0.5
	sl.spot_attenuation = 0.3
	sl.shadow_enabled = true
	sl.shadow_blur = 1.0
	sl.light_projector = _window_panes()

## Inspection viewpoints: [standing point, yaw]. 1: entrance towards the focal wall,
## 2: back towards the glass and the corridor, 3: a normal view of Bo.
func viewpoint(k: int, bo: Vector3) -> Array:
	var stand := Vector2.ZERO
	var look := Vector2.ZERO
	match k:
		1:
			stand = _p(10.5, 0.8)
			look = -D
		2:
			stand = _p(7.0, 2.0)
			look = D
		_:
			# about 5 m from Bo, wherever he is, with a clear view of him and room for the camera
			# behind; he sits to one side of the player rather than hidden behind them
			var b := Vector2(bo.x, bo.z)
			var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
			var chosen := b + D * 5.0
			var best := -1.0
			for j in 16:
				var dir := D.rotated(j * PI / 8.0 * (1 if j % 2 == 0 else -1))
				var cand := b + dir * 5.0
				if not Geometry2D.is_point_in_polygon(cand, poly):
					continue
				var eye := Vector3(cand.x, world.ground_y(cand.x, cand.y) + 1.5, cand.y)
				var see := PhysicsRayQueryParameters3D.create(eye, bo + Vector3.UP * 1.4, 1)
				var score := 0.0 if space.intersect_ray(see).is_empty() else -10.0
				# the camera hangs back along the (turned) view: how much room is there, with a margin each side?
				var cam_dir := (cand - b).normalized().rotated(-0.35)
				var side := cam_dir.orthogonal() * 0.35
				var room := 4.5
				for off in [Vector2.ZERO, side, -side]:
					var from := eye + Vector3(off.x, 0, off.y)
					var to := from + Vector3(cam_dir.x, 0.15, cam_dir.y) * 4.5
					var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
					if not hit.is_empty():
						room = minf(room, from.distance_to(hit["position"]))
				score += room
				if score > best + 0.01:
					best = score
					chosen = cand
				if score >= 4.5:
					break
			stand = chosen
			look = (b - stand).normalized().rotated(-0.35)
	return [Vector3(stand.x, world.ground_y(stand.x, stand.y), stand.y), atan2(-look.x, -look.y)]
