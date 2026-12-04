extends Node3D
## A Day at Louisiana: the whole museum on its real plan, the exhibitions on view in late 2026,
## people going about their afternoon, and a small mystery before the evening opening.

const WorldScript := preload("res://scripts/world.gd")
const ExpoScript := preload("res://scripts/expo.gd")
const PlayerScript := preload("res://scripts/player.gd")
const NpcScript := preload("res://scripts/npc.gd")
const UiScript := preload("res://scripts/ui.gd")
const DecorScript := preload("res://scripts/decor.gd")
const WestWingScript := preload("res://scripts/westwing.gd")

const C_RED := Color("c9472b")
const C_BLACK := Color("22252c")

var world
var westwing
var expo
var player
var ui
var npcs := {}
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ProceduralSkyMaterial
var mobile_arm: Node3D
var near_target = null
var stage := 0
var photos := {}
var poi := {}
var props: Array = []          # sculptures and other things to look at: {id, pos, label, title, text, r}
var last_safe := Vector3.ZERO
var place_timer := 0.0
var current_room := ""
var rng := RandomNumberGenerator.new()
var moore_pos := Vector3.ZERO
var lake_target := Vector3.ZERO
var sun_dir := Vector3(-0.62, 0.42, 0.66).normalized()

# ---------------------------------------------------------------- light and sky
func build_light() -> void:
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("3f86d1")
	sky_mat.sky_horizon_color = Color("f2c8ab")
	sky_mat.ground_horizon_color = Color("e7c8b0")
	sky_mat.ground_bottom_color = Color("6d7f5a")
	sky_mat.sky_curve = 0.12
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	# a neutral fill mixed with the sky, so rooms under a roof never fall to black
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("f2d9c4")
	env.ambient_light_sky_contribution = 0.4
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	env.ssao_enabled = true
	env.ssao_radius = 0.9
	env.ssao_intensity = 2.4
	env.ssr_enabled = true
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.05
	env.fog_enabled = true
	env.fog_light_color = Color("f0d2bd")
	env.fog_density = 0.0012
	env.fog_aerial_perspective = 0.5
	env.fog_sky_affect = 0.1
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.03
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color("ffc283")
	sun.light_energy = 2.8
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80
	sun.shadow_blur = 0.8
	add_child(sun)
	_aim_sun(0.0)

## t = 0: a warm late afternoon from the south-west; t = 1: the sun low over the land at closing time
func _aim_sun(t: float) -> void:
	var d := sun_dir.lerp(Vector3(-0.9, 0.09, 0.42).normalized(), t).normalized()
	sun.transform.basis = Basis.looking_at(-d, Vector3.UP)

# ---------------------------------------------------------------- sculptures outside
func _sculptures() -> void:
	var cl: float = world.calder_level
	# on the Calder terrace: a red sail of steel, a black wedge and a standing mobile
	var red: StandardMaterial3D = world.mat(C_RED, 0.6, "redsteel")
	for a in [0.0, PI / 2]:
		var comb := CSGCombiner3D.new()
		comb.use_collision = true
		comb.position = Vector3(75.5, cl, 1.6)
		comb.rotation.y = a + 0.35
		add_child(comb)
		var tri := CSGPolygon3D.new()
		tri.polygon = PackedVector2Array([Vector2(-2.5, 0), Vector2(2.5, 0), Vector2(0, 9.5)])
		tri.depth = 0.16
		tri.material = red
		tri.position.z = 0.08
		comb.add_child(tri)
		var hole := CSGCylinder3D.new()
		hole.radius = 0.75
		hole.height = 1.0
		hole.sides = 32
		hole.rotation.x = PI / 2
		hole.position = Vector3(0, 4.4, 0)
		hole.operation = CSGShape3D.OPERATION_SUBTRACTION
		comb.add_child(hole)
	var blk := CSGPolygon3D.new()
	blk.polygon = PackedVector2Array([Vector2(0, 0), Vector2(3.2, 0), Vector2(0.4, 6.8)])
	blk.depth = 0.22
	blk.material = world.mat(C_BLACK, 0.55, "blacksteel")
	blk.use_collision = true
	blk.position = Vector3(66.7, cl, -7.9)
	blk.rotation.y = -0.5
	add_child(blk)
	var rod: StandardMaterial3D = world.mat(Color("26262b"), 0.5, "rod")
	var base := Vector3(81.7, cl, -8.4)
	world._box(null, base + Vector3(0, 3.5, 0), Vector3(0.1, 7.0, 0.1), rod, true)
	mobile_arm = Node3D.new()
	mobile_arm.position = base + Vector3(0, 7.0, 0)
	add_child(mobile_arm)
	world._box(mobile_arm, Vector3(-1.2, 0, 0), Vector3(5.0, 0.05, 0.05), rod, false)
	for dsc in [[-3.4, -1.4, Color("f2b230"), 0.6], [-1.9, -1.1, Color("3d7cc4"), 0.48], [-0.5, -2.0, C_BLACK, 0.55], [1.1, -1.0, C_RED, 0.62]]:
		world._box(mobile_arm, Vector3(dsc[0], dsc[1] / 2.0, 0), Vector3(0.015, absf(dsc[1]), 0.015), rod, false)
		var disc := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = dsc[3]
		cm.bottom_radius = dsc[3]
		cm.height = 0.04
		disc.mesh = cm
		disc.material_override = world.mat(dsc[2], 0.55)
		disc.position = Vector3(dsc[0], dsc[1] - dsc[3], 0)
		disc.rotation.x = PI / 2
		mobile_arm.add_child(disc)
	props.append({"id": "red", "pos": Vector3(75.5, cl, 1.6), "label": "Look at the red sculpture", "r": 4.0,
		"title": "Calder Terrace", "text": "This terrace above the Sound is named after Alexander Calder, whose large steel sculptures stand here at the real Louisiana. The red sail, the black wedge and the mobile in the game are stand-ins in his spirit, not copies."})
	props.append({"id": "mobile", "pos": base, "label": "Watch the mobile", "r": 2.8,
		"title": "A standing mobile (stand-in)", "text": "Four discs balanced on one thin arm. Nobody pushes it: the wind off the Sound does all the work."})
	props.append({"id": "sound", "pos": Vector3(88.0, cl, -2.0), "label": "Look out over the Øresund", "r": 3.0,
		"title": "The Øresund", "text": "Wind, gulls, a single sail. The low blue line across the water is Sweden, about fifteen kilometres away."})
	# the sculpture park: stand-ins where the real works stand
	var bronze: StandardMaterial3D = world.mat(Color("5a4434"), 0.7, "bronze2")
	for a in world.site["art"]:
		var p := Vector3(float(a["x"]), float(a["y"]), float(a["z"]))
		var named := String(a["name"]) != ""
		if named:
			_reclining(p, bronze)
			if moore_pos == Vector3.ZERO:
				moore_pos = p
			props.append({"id": "moore", "pos": p, "label": "Look at the sculpture", "r": 3.5,
				"title": "%s, %s" % [a["artist"], a["name"]], "text": "Henry Moore's reclining figures lie in Louisiana's park. In the game this is a stand-in that marks the spot."})
		else:
			_abstract(p, rng.randi_range(0, 2), bronze)

func _reclining(p: Vector3, m: Material) -> void:
	for k in 3:
		var s := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.7 - k * 0.12
		sm.height = sm.radius * 1.4
		s.mesh = sm
		s.material_override = m
		s.position = p + Vector3(-1.1 + k * 1.1, 0.45 + (0.25 if k == 0 else 0.0), sin(k * 1.7) * 0.25)
		s.rotation.z = 0.3 - k * 0.2
		add_child(s)
	var blocker: MeshInstance3D = world._box(null, p + Vector3(0, 0.6, 0), Vector3(3.2, 1.2, 1.2), m, true)
	blocker.visible = false

func _abstract(p: Vector3, kind: int, m: Material) -> void:
	match kind:
		0:
			for k in 3:
				var s := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = 0.55 - k * 0.13
				sm.height = sm.radius * 2.0
				s.mesh = sm
				s.material_override = m
				s.position = p + Vector3(0, 0.5 + k * 0.85, 0)
				add_child(s)
		1:
			world._box(null, p + Vector3(-0.8, 1.2, 0), Vector3(0.35, 2.4, 0.35), m, false)
			world._box(null, p + Vector3(0.8, 1.2, 0), Vector3(0.35, 2.4, 0.35), m, false)
			world._box(null, p + Vector3(0, 2.55, 0), Vector3(2.0, 0.35, 0.35), m, false)
		_:
			world._box(null, p + Vector3(0, 1.4, 0), Vector3(1.6, 2.8, 0.18), world.mat(Color("c9c2b6"), 0.9, "stonesculpt"), false, rng.randf() * PI)
	var blocker: MeshInstance3D = world._box(null, p + Vector3(0, 1.0, 0), Vector3(1.2, 2.0, 1.2), m, true)
	blocker.visible = false

# ---------------------------------------------------------------- people
func _at(room_id: String, off: Vector2 = Vector2.ZERO) -> Vector3:
	var r: Dictionary = world.room_by_id[room_id]
	var c: Vector3 = r["center"]
	return _ground(c.x + off.x, c.z + off.y)

func _ground(x: float, z: float) -> Vector3:
	return Vector3(x, world.ground_y(x, z), z)

func add_npc(id: String, display: String, pos: Vector3, look: Dictionary, routine: Array, face: Vector3 = Vector3.ZERO) -> Node:
	var n = NpcScript.new()
	n.setup(id, display, look, routine, world)
	n.position = pos + Vector3(0, 0.05, 0)
	add_child(n)
	if face != Vector3.ZERO:
		n.face(face)
	npcs[id] = n
	return n

func build_people() -> void:
	var cl: float = world.calder_level
	# the main entrance
	var desk := _ground(world.DESK_XZ.x, world.DESK_XZ.y)
	add_npc("karen", "Karen at the ticket desk", desk + Vector3(1.1, 0, 0), {
		"top": Color("2f3440"), "top2": Color("f2efe9"), "bottom": Color("2f3440"), "hair": Color("b06a3a"),
		"hair_style": "long", "bag": null}, [{"wait": 8.0, "pose": "idle", "face": desk + Vector3(-4, 0, 0)}, {"wait": 5.0, "pose": "look", "face": desk + Vector3(-4, 0, 0)}], desk + Vector3(-4, 0, 0))
	# the curator, in the Giacometti Gallery
	add_npc("ida", "Ida, curator", _at("185761309", Vector2(1.0, 1.5)), {
		"top": Color("1f2128"), "top2": Color("f2efe9"), "bottom": Color("1f2128"), "hair": Color("c9c2b8"),
		"hair_style": "short", "bag": null}, [
		{"go": _at("185761309", Vector2(1.0, 1.5)), "wait": 6.0, "pose": "look", "face": _at("185761309", Vector2(-2.5, -1.0))},
		{"go": _at("185761309", Vector2(-1.5, 3.0)), "wait": 5.0, "pose": "look", "face": _at("185761309", Vector2(2.5, 1.0))}])
	# a guard in the Remedios Varo exhibition
	add_npc("bo", "Bo, museum guard", _at("185761312", Vector2(3.0, 2.0)), {
		"top": Color("23272f"), "top2": Color("d9d9d9"), "bottom": Color("23272f"), "hair": Color("3a2a22"),
		"hair_style": "short", "bag": null}, [
		{"go": _at("185761312", Vector2(3.0, 2.0)), "wait": 9.0, "pose": "idle"},
		{"go": _at("185761312", Vector2(-6.0, -6.0)), "wait": 7.0, "pose": "look"}])
	# a child and her dad in the Children's Wing
	add_npc("asta", "Asta, aged seven", _at("185761315", Vector2(-0.5, -0.2)), {
		"top": Color("e8c94f"), "top2": Color("e8c94f"), "bottom": Color("3d7cc4"), "hair": Color("d8b36a"),
		"hair_style": "bun", "bag": null, "scale": 0.62, "shoes": Color("e8452c")}, [{"wait": 6.0, "pose": "look"}, {"wait": 4.0, "pose": "idle"}])
	add_npc("dad", "Asta's dad", _at("185761315", Vector2(1.5, -1.8)), {
		"top": Color("5f7d6a"), "bottom": Color("2f3440"), "hair": Color("4a3020"), "hair_style": "short", "bag": Color("8a5a3a")},
		[{"wait": 10.0, "pose": "look"}])
	# the café
	var counter := _ground(82.0, -24.2)
	var along := Vector3(0.979, 0, -0.203)
	var behind := counter - Vector3(0.2, 0, 0.98) * 1.0
	add_npc("johanne", "Johanne at the café", behind, {
		"top": Color("2f3440"), "top2": Color("f2efe9"), "bottom": Color("2f3440"), "hair": Color("3b2a22"),
		"hair_style": "bun", "bag": null}, [
		{"wait": 6.0, "pose": "idle", "face": counter + Vector3(0.8, 0, 4)}, {"go": behind + along * 1.8, "wait": 4.0, "pose": "look", "face": counter + along * 1.8 + Vector3(0.8, 0, 4)},
		{"go": behind - along * 1.4, "wait": 3.0, "face": counter + Vector3(0.8, 0, 4)}], counter + Vector3(0.8, 0, 4))
	# on the Calder terrace
	add_npc("henrik", "Henrik, photographer", Vector3(78.0, cl, -3.0), {
		"top": Color("737044"), "top2": Color("ddd6c4"), "bottom": Color("c4ae88"), "hair": Color("a3a3a6"),
		"hair_style": "grey", "bag": Color("2a2a2e"), "camera": true, "shoes": Color("3a2f2a")}, [
		{"go": Vector3(78.0, cl, -3.0), "wait": 6.0, "pose": "photo", "face": Vector3(75.5, cl + 4.4, 1.6)},
		{"go": Vector3(84.5, cl, 2.0), "wait": 6.0, "pose": "photo", "face": Vector3(200, 0, 0)},
		{"go": Vector3(80.0, cl, -10.0), "wait": 4.0, "pose": "look", "face": Vector3(81.7, cl + 5, -8.4)}])
	npcs["henrik"].model.set_prop_camera()
	var table := Vector3(70.0, cl, -9.6)
	world._box(null, table + Vector3(0, 0.74, 0), Vector3(0.9, 0.04, 0.9), world.mat(Color("8c8f96"), 0.4, "tabletop"), true)
	world._box(null, table + Vector3(0, 0.37, 0), Vector3(0.08, 0.74, 0.08), world.mat(Color("3a3d44"), 0.5, "tableleg"), false)
	for k in 7:
		var fl := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.06
		sm.height = 0.12
		fl.mesh = sm
		fl.material_override = world.mat(Color("fbf8f2"), 0.8, "flower")
		fl.position = table + Vector3(cos(k * 0.9) * 0.1, 0.95 + (k % 3) * 0.05, sin(k * 0.9) * 0.1)
		add_child(fl)
	for sx in [-1.25, 1.25]:
		world._box(null, table + Vector3(sx, 0.22, 0), Vector3(0.7, 0.44, 0.7), world.mat(Color("6f7480"), 0.9, "stone"), true)
	var mads = add_npc("mads", "Mads", table + Vector3(-1.25, 0, 0), {
		"top": Color("4a5048"), "top2": Color("f2efe9"), "bottom": Color("d9c7a3"), "hair": Color("2a2320"),
		"hat": Color("ece4d6"), "bag": null}, [{"wait": 9999.0, "pose": "sit"}], table)
	var sofie = add_npc("sofie", "Sofie", table + Vector3(1.25, 0, 0), {
		"top": Color("e9dcc0"), "top2": Color("e9dcc0"), "bottom": Color("2c3550"), "hair": Color("d8b36a"),
		"hair_style": "bun", "bag": null, "shoes": Color("3a2a24")}, [{"wait": 9999.0, "pose": "sit"}], table)
	mads.model.pose = "sit"
	sofie.model.pose = "sit"
	# down on the bank above the beach
	add_npc("elin", "Elin", _ground(93.0, -4.0), {
		"top": Color("efe6d6"), "top2": Color("efe6d6"), "bottom": Color("efe6d6"), "skirt": true,
		"hair": Color("d9a85e"), "hair_style": "long", "bag": Color("b5652b"), "shoes": Color("f4f1ea")}, [
		{"go": _ground(95.0, 14.0), "wait": 7.0, "pose": "look", "face": Vector3(200, 0, 14)},
		{"go": _ground(92.0, -8.0), "wait": 7.0, "pose": "look", "face": Vector3(200, 0, -8)}])
	# visitors wandering the whole museum
	var looks := [
		{"top": Color("3d7cc4"), "bottom": Color("e7e2d6"), "hair": Color("2b2420"), "hair_style": "short", "bag": null},
		{"top": Color("e8c94f"), "bottom": Color("39404d"), "hair": Color("6b4a32"), "hair_style": "long", "bag": Color("6b4a32")},
		{"top": Color("f2efe9"), "bottom": Color("6f7a5a"), "hair": Color("1f1a18"), "hair_style": "bun", "skirt": true, "bag": Color("222222")},
		{"top": Color("8a5a7a"), "bottom": Color("d9d0c0"), "hair": Color("b8b0a6"), "hair_style": "grey", "bag": null},
		{"top": Color("5f7d6a"), "bottom": Color("2f3440"), "hair": Color("4a3020"), "hair_style": "short", "bag": Color("8a5a3a")},
		{"top": Color("c96a4a"), "bottom": Color("e9e1d3"), "hair": Color("2a2320"), "hair_style": "long", "bag": null},
		{"top": Color("2c3550"), "bottom": Color("c4ae88"), "hair": Color("d9c7a3"), "hair_style": "short", "hat": Color("2c3550"), "bag": null},
		{"top": Color("9bbf4e"), "bottom": Color("39404d"), "hair": Color("8a3322"), "hair_style": "bun", "bag": Color("343132")},
		{"top": Color("ece4d6"), "bottom": Color("5a6670"), "hair": Color("a3a3a6"), "hair_style": "grey", "bag": Color("2a2a2e")},
		{"top": Color("d63a2a"), "bottom": Color("1f2128"), "hair": Color("1f1a18"), "hair_style": "long", "skirt": true, "bag": null},
	]
	var spots: Array = poi.values()
	for i in looks.size():
		var start: Vector3 = spots[(i * 3) % spots.size()]
		add_npc("visitor%d" % i, "Visitor", start + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)), looks[i],
			[{"wander": spots, "wait": 9.0, "pose": "look"}, {"wait": 3.0, "pose": "idle"}])

func build_poi() -> void:
	# the Children's Wing is left out: its tables fill the middle of the room
	for id in ["villa", "185761307", "185761312", "185761309", "185761328", "185761331", "185761308", "185761321", "185761313", "east_wing", "185761314", "185765824", "185761306", "north_corridor"]:
		if world.room_by_id.has(id):
			var c: Vector3 = world.room_by_id[id]["center"]
			# step off the bench in the middle of the West Wing
			if id == "185761312":
				c += Vector3(0, 0, 1.8)
			poi[id] = _ground(c.x, c.z)
	var cl: float = world.calder_level
	poi["terrace"] = Vector3(74.0, cl, -3.0)
	poi["park"] = _ground(5.0, 25.0)
	poi["park2"] = _ground(-10.0, 45.0)
	poi["lawn"] = _ground(48.0, 30.0)
	poi["lake_garden"] = _ground(-40.0, -44.0)

# ---------------------------------------------------------------- the story
const OBJ := {
	0: "Pick up your ticket from Karen at the desk, just inside the main entrance.",
	1: "Find Ida, the curator, in the Giacometti Gallery. Go through the Old Villa and north along the glass corridor.",
	2: "Ida's red notebook is missing. Ask the guard in the West Wing (the Remedios Varo exhibition).",
	3: "Ask in the Children's Wing, next to the North Wing.",
	4: "Find Henrik the photographer on the Calder Terrace, outside the café by the sea.",
	5: "Take three photos for Henrik (press F): the sail out on the Sound, the lake from the north galleries, and the Henry Moore sculpture west of the Old Villa.",
	6: "Show Henrik your three photos.",
	7: "Bring the red notebook back to Ida in the Giacometti Gallery.",
	8: "The evening opening has begun. Wander as long as you like.",
}

func set_stage(s: int) -> void:
	stage = s
	ui.set_objective(OBJ[s])
	ui.map_goal = goal_for(s)

func goal_for(s: int):
	match s:
		0:
			return npcs["karen"].global_position
		1, 7:
			return npcs["ida"].global_position
		2:
			return npcs["bo"].global_position
		3:
			return npcs["asta"].global_position
		4, 6:
			return npcs["henrik"].global_position
	return null

func interactables() -> Array:
	var out := []
	for id in npcs:
		var n = npcs[id]
		var label: String = "Talk to " + str(n.display_name)
		if id.begins_with("visitor"):
			label = "Say hello"
		out.append({"id": id, "pos": n.global_position, "label": label, "r": 2.8})
	for p in props:
		out.append(p)
	for p in expo.spots:
		out.append(p)
	return out

func interact(it: Dictionary) -> void:
	var id: String = it["id"]
	if it.has("text") and not npcs.has(id):
		ui.say(String(it["title"]), String(it["text"]), [["Close", Callable()]])
		return
	var n = npcs.get(id)
	if n:
		n.talk_to(player.global_position)
		player.face_towards(n.global_position)
	var done := _end_talk.bind(id)
	match id:
		"karen":
			if stage == 0:
				ui.say("Karen at the ticket desk", "Welcome to Louisiana! Here's your ticket. Oh, and Ida, our curator, was just asking whether anyone could help her before tonight's opening. She's up in the Giacometti Gallery: go through the Old Villa, then follow the glass corridor north towards the lake.", [["I'll find her", _next_stage.bind(id, 1)]])
			else:
				ui.say("Karen at the ticket desk", "The map's in the corner of your eye (press M for a bigger one). The café by the sea closes at nine on weekdays.", [["Thanks", done]])
		"ida":
			if stage <= 1:
				ui.say("Ida, curator", "Thank goodness, a helping hand. My red notebook is gone, and my speech for tonight's opening is in it. This afternoon I walked through the West Wing to check the Varo show, then past the Children's Wing. Could you ask around? Start with Bo, the guard in the West Wing.", [["I'll ask around", _next_stage.bind(id, 2)]])
			elif stage < 7:
				ui.say("Ida, curator", "Any luck? Without that notebook I'll have to improvise in front of three hundred people.", [["Still looking", done]])
			elif stage == 7:
				ui.say("Ida, curator", "My notebook! And the speech is all here. Thank you. Come out to the terrace: the opening starts as the sun goes down over the Sound.", [["Watch the sunset", _finale.bind(id)]])
			else:
				ui.say("Ida, curator", "Look at the people looking at the art. That's the whole job, really.", [["Goodbye", done]])
		"bo":
			if stage == 2:
				ui.say("Bo, museum guard", "Ida? She sat on the bench in here for ages, writing in a red notebook and looking at the Varo paintings. Then she headed off towards the Children's Wing, through the North Wing. Ask there.", [["Thanks, Bo", _next_stage.bind(id, 3)]])
			else:
				ui.say("Bo, museum guard", "Remedios Varo painted little machines that run on dreams. I've stood next to them all autumn and I still find new things.", [["They're wonderful", done]])
		"asta", "dad":
			if stage == 3:
				ui.say("Asta, aged seven", "A red book? A man with a big camera picked it up off the bench out there. He said he'd give it back. He went to the café by the sea, I think. He had grey hair like my grandpa.", [["Thank you, Asta!", _next_stage.bind(id, 4)]])
			else:
				ui.say("Asta's dad", "We've been drawing for an hour. Apparently the museum needs more dinosaurs.", [["It does", done]])
		"johanne":
			if stage == 4:
				ui.say("Johanne at the café", "Henrik? He's out on the terrace taking pictures, as always. Coffee for the road?", [["Yes please", _coffee.bind(id)], ["Not now", done]])
			else:
				ui.say("Johanne at the café", "A coffee to take out on the terrace? The view comes free.", [["Yes please", _coffee.bind(id)], ["Not now", done]])
		"henrik":
			if stage == 4:
				ui.say("Henrik, photographer", "Ida's notebook? Yes, I found it on a bench. I'll give it back, but first help me finish my series before the light goes: the sail out on the Sound, the lake from the north galleries, and the Henry Moore in the park west of the Villa. You've got a camera?", [["Of course", _accept_photos.bind(id)]])
			elif stage == 5:
				ui.say("Henrik", "%d of 3 so far. Keep the subject inside the frame and press Space." % photos.size(), [["Back to it", done]])
			elif stage == 6:
				ui.say("Henrik", "The sail, the lake, the Moore. You have an eye. Here's the notebook: tell Ida her speech is better than she thinks.", [["I will", _next_stage.bind(id, 7)]])
			else:
				ui.say("Henrik", "Twenty minutes of this light every evening, and people still sit inside.", [["Goodbye", done]])
		"mads", "sofie":
			ui.say("Sofie and Mads", "We come every Sunday: coffee, the sculptures and that view. Mads swears the water is a different colour every week.", [["Enjoy your coffee", done]])
		"elin":
			ui.say("Elin", "On a clear day you can see all the way to Sweden. I walk down here every evening before the museum closes. It's the best room in the house, and it has no walls.", [["It's beautiful", done]])
		_:
			if id.begins_with("visitor"):
				var lines := ["The board by the ticket desk lists everything else that's on.", "The glass corridor is my favourite part. You walk through the trees without going outside.", "I came for the Remedios Varo show and stayed for the view.", "My grandmother brought me here in 1972. The trees were smaller.", "Have you seen the Giacometti room? The windows face the lake.", "The café terrace is the best seat in the house."]
				ui.say("Visitor", lines[rng.randi_range(0, lines.size() - 1)], [["Nice to meet you", done]])

func _end_talk(id: String) -> void:
	if npcs.has(id):
		npcs[id].end_talk()

func _next_stage(id: String, s: int) -> void:
	_end_talk(id)
	set_stage(s)

func _accept_photos(id: String) -> void:
	_end_talk(id)
	set_stage(5)
	ui.toast("Press F to raise your camera", 4.0)

func _coffee(id: String) -> void:
	_end_talk(id)
	ui.toast("You drink a coffee looking at the Sound.")

func _finale(id: String) -> void:
	_end_talk(id)
	set_stage(8)
	sunset()

func sunset() -> void:
	var tw := create_tween().set_parallel(true)
	tw.tween_method(_aim_sun, 0.0, 1.0, 10.0)
	tw.tween_property(sun, "light_color", Color("ffb070"), 10.0)
	tw.tween_property(sky_mat, "sky_horizon_color", Color("ffb48a"), 10.0)
	tw.tween_property(sky_mat, "sky_top_color", Color("4a6fb8"), 10.0)
	tw.tween_property(env, "fog_light_color", Color("ffc79e"), 10.0)
	tw.chain().tween_callback(_show_end_card)

func _show_end_card() -> void:
	ui.show_end("Golden hour", "The notebook is back, the doors are open, and the terrace fills with people holding glasses up to the light. Henrik is already taking pictures. Stay as long as you like.")

# ---------------------------------------------------------------- photographs
func photo_targets() -> Dictionary:
	return {
		"sail": {"name": "the sail", "pos": world.boat.global_position + Vector3(0, 4.0, 0), "max": 400.0},
		"lake": {"name": "the lake", "pos": lake_target, "max": 60.0},
		"moore": {"name": "the Henry Moore", "pos": moore_pos + Vector3(0, 0.6, 0), "max": 25.0},
	}

func take_photo() -> void:
	ui.flash()
	var hit := _photo_hit()
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var w := img.get_width()
	var h := img.get_height()
	var crop := img.get_region(Rect2i(int(w * 0.18), int(h * 0.16), int(w * 0.64), int(h * 0.68)))
	crop.resize(240, 170)
	_record_photo(hit, ImageTexture.create_from_image(crop))

## Which of Henrik's subjects is inside the viewfinder and close enough, or "".
func _photo_hit() -> String:
	var cam: Camera3D = player.cam
	var vs := get_viewport().get_visible_rect().size
	var hit := ""
	var targets := photo_targets()
	for k in targets:
		var t: Dictionary = targets[k]
		var p: Vector3 = t["pos"]
		if cam.is_position_behind(p):
			continue
		var sp := cam.unproject_position(p)
		var inside := sp.x > vs.x * 0.18 and sp.x < vs.x * 0.82 and sp.y > vs.y * 0.16 and sp.y < vs.y * 0.84
		if inside and cam.global_position.distance_to(p) < float(t["max"]):
			hit = k
			break
	return hit

func _record_photo(hit: String, tex: Texture2D) -> void:
	var targets := photo_targets()
	if stage != 5:
		ui.toast("Click.")
		return
	if hit == "":
		ui.toast("A nice picture, but it's not one of Henrik's three.")
	elif photos.has(hit):
		ui.toast("You already have " + String(targets[hit]["name"]) + ".")
	else:
		photos[hit] = true
		ui.add_photo(tex)
		ui.toast("Got " + String(targets[hit]["name"]) + ". %d of 3." % photos.size())
		if photos.size() == 3:
			player.set_photo_mode(false)
			ui.viewfinder.visible = false
			set_stage(6)
			ui.toast("All three! Show them to Henrik on the terrace.", 4.0)

# ---------------------------------------------------------------- start
func _ready() -> void:
	rng.seed = 1958
	build_light()
	world = WorldScript.new()
	add_child(world)
	world.build()
	expo = ExpoScript.new(world)
	expo.hang_all()
	westwing = WestWingScript.new(world, expo)
	westwing.build()
	DecorScript.new(world).build(expo.bench_spots)
	lake_target = Vector3(-6.0, world.lake_level + 0.3, -64.0)
	_sculptures()
	ui = UiScript.new()
	add_child(ui)
	_map_data()
	var sp: Array = world.site["spawn"]
	player = PlayerScript.new()
	player.position = Vector3(float(sp[0]), float(sp[1]) + 0.4, float(sp[2]))
	player.yaw = PI / 2.0 + 0.3
	add_child(player)
	last_safe = player.position
	build_poi()
	build_people()
	world.bake_navigation()
	set_stage(0)
	ui.toast("Click to look around with the mouse.", 5.0)

func _map_data() -> void:
	ui.map_polys.append([_poly(world.site["lake"]["poly"]), Color(0.72, 0.83, 0.92)])
	ui.map_polys.append([_poly(world.site["calder"]["poly"]), Color(0.86, 0.8, 0.72)])
	for r in world.rooms:
		var col := Color(0.32, 0.35, 0.42) if r["kind"] == "corridor" else Color(0.18, 0.2, 0.25)
		if r["id"] == "villa":
			col = Color(0.6, 0.3, 0.25)
		ui.map_polys.append([r["poly"], col])
	for cp in world.closed_polys:
		ui.map_polys.append([cp, Color(0.72, 0.72, 0.7)])

func _poly(pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(Vector2(float(p[0]), float(p[1])))
	return out

func _unhandled_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k and k.pressed and not k.echo:
		if ui.is_talking():
			if k.physical_keycode >= KEY_1 and k.physical_keycode <= KEY_4:
				ui.choose(k.physical_keycode - KEY_1)
			elif k.physical_keycode == KEY_E or k.physical_keycode == KEY_ENTER or k.physical_keycode == KEY_SPACE:
				ui.choose(0)
			return
		match k.physical_keycode:
			KEY_E:
				if near_target != null and not player.photo_mode:
					interact(near_target)
			KEY_F:
				if not player.carrying:
					player.set_photo_mode(not player.photo_mode)
					ui.viewfinder.visible = player.photo_mode
			KEY_M:
				ui.toggle_map()
			KEY_7, KEY_8, KEY_9:
				# inspection views of the West Wing, in debug runs from the editor only
				if OS.is_debug_build() and not player.photo_mode:
					_viewpoint(k.physical_keycode - KEY_6)
			KEY_SPACE:
				if player.photo_mode:
					take_photo()
			KEY_ESCAPE:
				if player.photo_mode:
					player.set_photo_mode(false)
					ui.viewfinder.visible = false
				else:
					Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and player.photo_mode and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		take_photo()

func _viewpoint(k: int) -> void:
	var vp: Array = westwing.viewpoint(k, npcs["bo"].global_position)
	player.global_position = vp[0] + Vector3.UP * 0.1
	player.velocity = Vector3.ZERO
	player.yaw = vp[1]
	player.pitch = -0.12
	player.model.rotation.y = vp[1]
	player.spring.spring_length = 4.0
	player.cam_pivot.global_position = vp[0] + Vector3(0, 1.5, 0)
	last_safe = player.global_position
	ui.toast(["", "West Wing: entrance view", "West Wing: back towards the corridor", "West Wing: Bo"][k], 2.5)

func _water_at(p: Vector3) -> float:
	var lake: Array = world.site["lake"]["poly"]
	if p.z < -40 and p.x < 95 and Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), _poly(lake)):
		return world.lake_level
	return 0.0

func _physics_process(_delta: float) -> void:
	# nobody walks into the Sound or the lake: step back onto dry land
	var p: Vector3 = player.global_position
	if p.y < _water_at(p) + 0.15:
		player.global_position = last_safe
		player.velocity = Vector3.ZERO
		ui.toast("Too wet to walk any further.", 2.0)
	elif player.is_on_floor():
		last_safe = p

func _process(delta: float) -> void:
	player.frozen = ui.is_talking()
	if mobile_arm:
		mobile_arm.rotation.y += delta * (0.18 + 0.12 * sin(Time.get_ticks_msec() * 0.0004))
	if world.boat:
		world.boat.position.z = -40.0 + sin(Time.get_ticks_msec() * 0.00002) * 70.0
		world.boat.rotation.z = sin(Time.get_ticks_msec() * 0.0011) * 0.04
	ui.map_player = player.global_position
	ui.map_yaw = player.yaw
	if stage in [0, 1, 2, 3, 4, 6, 7]:
		ui.map_goal = goal_for(stage)
	# which room am I in?
	place_timer -= delta
	if place_timer <= 0.0:
		place_timer = 0.3
		var r: Dictionary = world.room_at(player.global_position)
		var rid: String = r.get("id", "")
		if rid != current_room:
			current_room = rid
			ui.set_place(_place_name(r))
	# what can I talk to or look at?
	near_target = null
	if not ui.is_talking() and not player.photo_mode:
		var best := 1e9
		for it in interactables():
			var r: float = it.get("r", 2.3)
			var d: float = (it["pos"] as Vector3).distance_to(player.global_position)
			# people come before the sculptures and wall texts around them
			var rank := d - (1.5 if npcs.has(it["id"]) else 0.0)
			if d < r and rank < best:
				best = rank
				near_target = it
	ui.show_prompt(near_target["label"] if near_target != null else "")

func _place_name(r: Dictionary) -> String:
	if r.is_empty():
		return ""
	var rid: String = r["id"]
	var nm: String = r["name"]
	for e in ExpoScript.EXPOS:
		if rid in e["rooms"]:
			if String(e["title"]) != nm:
				return nm + "  ·  " + String(e["title"])
	return nm
