extends RefCounted
## What's on at Louisiana in late 2026, hung in the wings.
## Titles, dates and facts are the museum's; the wall texts are short summaries; the pictures are
## stand-ins painted in code (the real works are under copyright and can't be copied into a game).

const EXPOS := [
	{"key": "varo", "rooms": ["185761312"], "title": "Remedios Varo", "dates": "18 September 2026 – 10 January 2027",
		"text": "Europe's first major museum exhibition of the Spanish-Mexican surrealist (1908–1963). More than 70 paintings, drawings and notebooks: travellers, musicians, strange scientists and their machines, where dreams meet science and magic. Made with Moderna Museet, Stockholm.",
		"style": "dream", "size": Vector2(1.1, 1.4), "spacing": 3.2, "frames": 0,  # framed works: scripts/westwing.gd
		"works": [["Juggler (The Magician)", "1956"], ["Microcosm (Determinism)", "1959"], ["Theft of Substance", "1955"], ["Still Life Reviving", "1963"]]},
	{"key": "emin", "rooms": ["185761314"], "title": "Tracey Emin: A Second Life", "dates": "8 October 2026 – 18 April 2027",
		"text": "Almost forty years of painting, drawing, sculpture, textiles, film and installation, some of it never shown before. Organised with Tate Modern, the exhibition follows how Emin's art turns her own life, illness and loss into a way of carrying on.",
		"style": "emin", "size": Vector2(1.6, 2.0), "spacing": 3.6,
		"works": [["Meet Me In Heaven I Will Wait For You", "2024"], ["The End of Love", "2024"], ["I followed you to the end", "2024"]]},
	{"key": "south", "rooms": ["185765824"], "title": "The Collection in the South Wing", "dates": "From Louisiana's own collection",
		"text": "Louisiana owns more than 4,000 works of art from 1945 to today. A changing selection hangs here in the South Wing.",
		"style": "bands", "size": Vector2(1.3, 1.6), "spacing": 3.2, "works": []},
	{"key": "nimes", "rooms": ["185761331"], "title": "Catherine Opie: 700 Nimes Road", "dates": "28 April 2026 – 10 January 2027",
		"text": "Fifty photographs from 2012 of Elizabeth Taylor's home in Bel Air, Los Angeles: jewellery and dresses next to everyday rooms. Opie never met Taylor, who died while the series was being made. From Louisiana's collection.",
		"style": "photo", "size": Vector2(0.62, 0.78), "spacing": 1.5, "works": []},
	{"key": "dreams", "rooms": ["east_wing"], "title": "Dreams have no title", "dates": "23 October 2026 – 17 May 2027",
		"text": "99 works by 59 artists from Louisiana's collection, almost a hundred years of art in four chapters: Image, Space, Narrative and Colour. Here in the East Wing, below the park.",
		"style": "mixed", "size": Vector2(1.3, 1.6), "spacing": 3.4, "works": [],
		"chapters": [
			["Image", "Photographs, many of them very large: Cindy Sherman, Thomas Struth, Andreas Gursky, Wolfgang Tillmans, and Gerhard Richter's stripe works."],
			["Space", "Works about space and architecture, on walls, floors and film: Donald Judd, Richard Hamilton, Isa Genzken."],
			["Narrative", "Paintings and sculpture that tell stories: Louise Bourgeois, Philip Guston, Pablo Picasso, Susan Rothenberg, Marlene Dumas."],
			["Colour", "Works led by colour: Yves Klein's monochromes, Joan Miró's gouaches, Alexander Calder's mobiles."]]},
	{"key": "jorn", "rooms": ["185761328"], "title": "The Jorn Gallery", "dates": "Asger Jorn (1914–1973)",
		"text": "A room for Asger Jorn, the Danish painter of the CoBrA movement, with works from Louisiana's collection.",
		"style": "bold", "size": Vector2(1.5, 1.2), "spacing": 3.2, "works": []},
	{"key": "villa", "rooms": ["villa", "north_corridor", "185761305"], "title": "Villa & North Wing", "dates": "Works from the collection",
		"hang": false,
		"text": "Louisiana opened in 1958 in this villa from 1855 and the low white wings Jørgen Bo and Vilhelm Wohlert built beside it. Works from the collection hang along the way to the lake.",
		"style": "bands", "size": Vector2(1.1, 1.4), "spacing": 3.4, "works": []},
	{"key": "giacometti", "rooms": ["185761309"], "title": "The Giacometti Gallery", "dates": "Alberto Giacometti (1901–1966)",
		"text": "A tall room built for Alberto Giacometti's sculptures, looking out over the lake. (In the game the sculptures are stand-ins.)",
		"style": "none", "size": Vector2.ZERO, "spacing": 0.0, "works": []},
	{"key": "children", "rooms": ["185761315"], "title": "The Children's Wing", "dates": "Open every day",
		"text": "Draw, build and make things of your own, inspired by what's on in the museum. For children and the grown-ups who come with them.",
		"style": "kids", "size": Vector2(0.8, 0.6), "spacing": 1.6, "works": []},
	{"key": "concert", "rooms": ["185761313"], "title": "The Concert Hall", "dates": "Concerts, talks and films",
		"text": "Louisiana's hall for music, readings, talks and films, next to the café.",
		"style": "none", "size": Vector2.ZERO, "spacing": 0.0, "works": []},
	{"key": "kusama", "rooms": ["185761306"], "title": "The South Wing", "dates": "Kusama · Cécile B. Evans",
		"text": "At the far end of the South Wing: Yayoi Kusama's mirror room, and Cécile B. Evans's film Hyperlinks or It Didn't Happen (23 October 2026 – 10 January 2027).",
		"style": "bands", "size": Vector2(1.1, 1.4), "spacing": 3.6, "works": []},
]

const PALETTES := {
	"dream": [[Color("e9c98e"), Color("b67a45"), Color("5b3a2a"), Color("d9b25f")], [Color("c9a26a"), Color("7e5a3c"), Color("2f2a3a"), Color("e8d6a8")], [Color("d7b57d"), Color("9a6b4b"), Color("3b4a52"), Color("f0dfb4")]],
	"emin": [[Color("f4ece6"), Color("c9455a"), Color("2a2430"), Color("e98aa0")], [Color("f2e9e2"), Color("8e1f3a"), Color("d9708a"), Color("3a3440")]],
	"bands": [[Color("efe4d2"), Color("7aa3c8"), Color("2f5f93")], [Color("f1e6d6"), Color("c9472b"), Color("e07a52"), Color("8fa0b8")], [Color("2e3440"), Color("f2b230")], [Color("eef0e4"), Color("8fae5a"), Color("4c7434")], [Color("f4ead8"), Color("e8b26a"), Color("cf7a4e"), Color("7b4a3a")]],
	"photo": [[Color("d9cfc4"), Color("8c7a6b"), Color("3a3530"), Color("c9b28a")], [Color("e4dbd2"), Color("b4a089"), Color("5a6670"), Color("d8c7b0")]],
	"bold": [[Color("f1e8d8"), Color("d63a2a"), Color("1f3e8a"), Color("f2c230"), Color("1a1a1a")], [Color("efe4d2"), Color("2c8a4a"), Color("d9562a"), Color("2a2a8a"), Color("f2e04a")]],
	"kids": [[Color("fbf8f2"), Color("e8452c"), Color("2c7be8"), Color("f2c230"), Color("3aa84a")]],
}

var world
var rng := RandomNumberGenerator.new()
var tex_cache := {}
var spots: Array = []       # interactables: {id, pos, label, title, text}
var photo_sites := {}
var bench_spots: Array = []  # furnished by decor.gd

func _init(w) -> void:
	world = w
	rng.seed = 2026

# ---------------------------------------------------------------- stand-in pictures, painted in code
## Softens a flat procedural fill into something closer to a painted canvas: pixel jitter,
## a few long brush strokes, and a gentle vignette.
func _paint_grain(img: Image, r: RandomNumberGenerator) -> void:
	var w := img.get_width()
	var h := img.get_height()
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			var j := (r.randf() - 0.5) * 0.05
			img.set_pixel(x, y, c.lightened(j) if j > 0 else c.darkened(-j))
	for k in 10:
		var c0 := img.get_pixel(r.randi_range(0, w - 1), r.randi_range(0, h - 1))
		var x := float(r.randi_range(0, w - 1))
		var y := float(r.randi_range(0, h - 1))
		var a := r.randf() * TAU
		for s in r.randi_range(10, 28):
			x = clampf(x + cos(a) * 1.4, 0, w - 1)
			y = clampf(y + sin(a) * 1.4, 0, h - 1)
			a += r.randf_range(-0.08, 0.08)
			img.set_pixel(int(x), int(y), img.get_pixel(int(x), int(y)).lerp(c0, 0.35))
	for y in h:
		for x in w:
			var dx := (x / float(w) - 0.5) * 2.0
			var dy := (y / float(h) - 0.5) * 2.0
			var d := sqrt(dx * dx + dy * dy)
			var v := clampf(1.0 - maxf(0.0, d - 0.55) * 0.5, 0.82, 1.0)
			img.set_pixel(x, y, img.get_pixel(x, y).darkened(1.0 - v))

func art_texture(style: String, variant: int) -> ImageTexture:
	var key := style + str(variant)
	if tex_cache.has(key):
		return tex_cache[key]
	var w := 96
	var h := 120
	var pals: Array = PALETTES.get(style, PALETTES["bands"])
	var pal: Array = pals[variant % pals.size()]
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGB8)
	var ground: Color = pal[0]
	img.fill(ground)
	var r := RandomNumberGenerator.new()
	r.seed = hash(key)
	match style:
		"bands":
			var nb := pal.size() - 1
			for b in nb:
				var c: Color = pal[b + 1]
				var y0 := int(h * (0.08 + 0.86 * b / float(nb)))
				var y1 := int(h * (0.08 + 0.86 * (b + 1) / float(nb))) - 4
				img.fill_rect(Rect2i(7, y0, w - 14, y1 - y0), c)
		"dream":
			for y in h:
				img.fill_rect(Rect2i(0, y, w, 1), (pal[0] as Color).lerp(pal[1], y / float(h)))
			for k in 6:
				var c: Color = pal[2 + k % 2]
				var cx := r.randi_range(10, w - 10)
				var cy := r.randi_range(30, h - 10)
				var rad := r.randi_range(3, 9)
				for y in range(-rad, rad + 1):
					for x in range(-rad, rad + 1):
						if x * x + y * y <= rad * rad and cx + x >= 0 and cx + x < w and cy + y >= 0 and cy + y < h:
							img.set_pixel(cx + x, cy + y, c)
				img.fill_rect(Rect2i(cx - 1, cy, 2, mini(40, h - cy)), c.darkened(0.3))
		"emin":
			for k in 7:
				var c: Color = pal[1 + k % (pal.size() - 1)]
				var x := float(r.randi_range(10, w - 10))
				var y := float(r.randi_range(10, h - 10))
				var a := r.randf() * TAU
				for s in 60:
					a += r.randf_range(-0.35, 0.35)
					x = clampf(x + cos(a) * 1.6, 2, w - 3)
					y = clampf(y + sin(a) * 1.6, 2, h - 3)
					img.fill_rect(Rect2i(int(x), int(y), 2, 2), c)
		"photo":
			for k in 5:
				var c: Color = pal[1 + k % (pal.size() - 1)]
				var rx := r.randi_range(0, w - 20)
				var ry := r.randi_range(0, h - 20)
				img.fill_rect(Rect2i(rx, ry, r.randi_range(14, w - rx), r.randi_range(14, h - ry)), c.lerp(ground, 0.25))
			img.resize(w / 6, h / 6, Image.INTERPOLATE_BILINEAR)
			img.resize(w, h, Image.INTERPOLATE_BILINEAR)
		"bold", "kids":
			for k in 9:
				var c: Color = pal[1 + k % (pal.size() - 1)]
				var cx := r.randi_range(6, w - 6)
				var cy := r.randi_range(6, h - 6)
				var rx := r.randi_range(6, 22)
				var ry := r.randi_range(5, 18)
				for y in range(-ry, ry + 1):
					for x in range(-rx, rx + 1):
						var q := pow(x / float(rx), 2) + pow(y / float(ry), 2)
						if q <= 1.0 and cx + x >= 0 and cx + x < w and cy + y >= 0 and cy + y < h:
							img.set_pixel(cx + x, cy + y, c)
		_:
			img.fill(pal[1])
	_paint_grain(img, r)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	tex_cache[key] = t
	return t

# ---------------------------------------------------------------- hanging
## light_from: where its spotlight hangs, in the frame's own space (zero: the usual short arm above it).
func _frame(pos: Vector3, rot_y: float, size: Vector2, tex: Texture2D, frame_col: Color, light_from: Vector3 = Vector3.ZERO, energy: float = 2.5) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rot_y
	world.add_child(n)
	# outer moulding
	var fr := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(size.x + 0.14, size.y + 0.14, 0.055)
	fr.mesh = bm
	fr.material_override = world.mat(frame_col, 0.55, frame_col.to_html() + "frame")
	n.add_child(fr)
	# a thin mat board, recessed, so the canvas doesn't look glued to the frame
	var mb := MeshInstance3D.new()
	var mbm := BoxMesh.new()
	mbm.size = Vector3(size.x + 0.04, size.y + 0.04, 0.02)
	mb.mesh = mbm
	mb.material_override = world.mat(Color("f6f2ea"), 0.85, "matboard")
	mb.position = Vector3(0, 0, 0.018)
	n.add_child(mb)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size
	q.mesh = qm
	var pm := StandardMaterial3D.new()
	pm.albedo_texture = tex
	pm.roughness = 0.92
	q.material_override = pm
	q.position = Vector3(0, 0, 0.035)
	n.add_child(q)
	# a single warm spotlight angled down from a track above, like real gallery lighting
	var sl := SpotLight3D.new()
	sl.position = Vector3(0, size.y / 2.0 + 0.55, 0.35)
	sl.look_at_from_position(sl.position, Vector3(0, -size.y * 0.15, 0.03), Vector3.UP)
	sl.light_color = Color("ffe9c7")
	sl.light_energy = 2.5
	sl.spot_range = maxf(size.x, size.y) * 2.4 + 1.0
	sl.spot_angle = 24.0
	sl.spot_angle_attenuation = 1.6
	sl.distance_fade_enabled = true
	sl.distance_fade_begin = 30.0
	sl.distance_fade_length = 8.0
	if light_from != Vector3.ZERO:
		# hung from a ceiling track: aim at the canvas and open the cone to cover all of it
		sl.position = light_from
		sl.look_at_from_position(light_from, Vector3(0, -size.y * 0.08, 0.03), Vector3.UP)
		var dist := light_from.length()
		sl.light_energy = energy
		sl.spot_range = dist * 1.6 + 1.0
		sl.spot_angle = rad_to_deg(atan((maxf(size.x, size.y) * 0.5 + 0.3) / dist))
		sl.spot_angle_attenuation = 1.2
		n.add_child(sl)
		var head := MeshInstance3D.new()
		var hm := CylinderMesh.new()
		hm.top_radius = 0.045
		hm.bottom_radius = 0.055
		hm.height = 0.15
		head.mesh = hm
		head.material_override = world.mat(Color("eeeae4"), 0.4, "rail")
		head.position = light_from + Vector3(0, 0.02, 0)
		head.rotation.x = -atan2(light_from.y, light_from.z)
		n.add_child(head)
		return
	n.add_child(sl)
	# the fitting the light comes from
	var can := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.045
	cm.bottom_radius = 0.06
	cm.height = 0.14
	can.mesh = cm
	can.material_override = world.mat(Color("1d1f24"), 0.4, "spotcan")
	can.position = sl.position + Vector3(0, 0.04, 0.03)
	can.rotation.x = 0.4
	n.add_child(can)
	var arm := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(0.02, 0.02, 0.36)
	arm.mesh = am
	arm.material_override = can.material_override
	arm.position = Vector3(0, sl.position.y + 0.12, 0.19)
	n.add_child(arm)

func _label(pos: Vector3, rot_y: float, text: String, size: int = 22, width: float = 0.0, col: Color = Color("333333")) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.0028
	l.modulate = col
	l.outline_size = 0
	l.position = pos
	l.rotation.y = rot_y
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	if width > 0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.width = width
	world.add_child(l)
	return l

## Wall slots inside the given rooms: [position on the wall at floor level, inward normal, along, rot_y]
func _slots(room_ids: Array, spacing: float) -> Array:
	var out: Array = []
	for rid in room_ids:
		for w in world.walls_by_room.get(rid, []):
			if int(w[10]) == 1:
				continue
			var a := Vector2(float(w[0]), float(w[1]))
			var b := Vector2(float(w[2]), float(w[3]))
			var n := Vector2(float(w[8]), float(w[9]))
			var L := a.distance_to(b)
			if L < 2.4:
				continue
			var count := maxi(1, int((L - 0.6) / spacing))
			for k in count:
				var t := (k + 0.5) / count
				var p := a.lerp(b, t) + n * 0.2
				var y := lerpf(float(w[4]), float(w[5]), t)
				out.append({"p": Vector3(p.x, y, p.y), "n": n, "rot": atan2(n.x, n.y)})
	return out

func hang_all() -> void:
	for e in EXPOS:
		if e.get("hang", true):
			_hang(e)
	_notice_board()
	_specials()

func _shown(e: Dictionary) -> bool:
	for rid in e["rooms"]:
		if world.is_kept(rid) or rid == "villa":
			return true
	return false

## One board by the ticket desk for everything on in the wings you can't enter.
func _notice_board() -> void:
	var lines: Array[String] = []
	var full := ""
	for e in EXPOS:
		if _shown(e) and e.get("hang", true):
			continue
		if String(e["key"]) in ["concert", "kusama"]:
			continue
		lines.append(String(e["title"]) + "  ·  " + String(e["dates"]))
		full += String(e["title"]) + "\n" + String(e["dates"]) + "\n" + String(e["text"]) + "\n\n"
	full += "The Kusama mirror room and Cécile B. Evans's film are in the South Wing; concerts, talks and films are in the Concert Hall. (In the game these wings are closed.)"
	var desk := Vector3(world.DESK_XZ.x, 0, world.DESK_XZ.y)
	var best = null
	for s in _slots(["185761307"], 3.0):
		var d: float = Vector2(s["p"].x, s["p"].z).distance_to(Vector2(desk.x, desk.z))
		if d > 3.5 and (best == null or absf(d - 6.0) < absf(float(best["d"]) - 6.0)):
			best = s.duplicate()
			best["d"] = d
	if best == null:
		return
	var p: Vector3 = best["p"]
	var r: float = best["rot"]
	var side := Vector3(cos(r), 0, -sin(r))
	_label(p + Vector3.UP * 2.3 - side * 0.9, r, "Also on at Louisiana", 48, 0, Color("1f2430"))
	_label(p + Vector3.UP * 2.0 - side * 0.9, r, "\n".join(lines), 20, 680, Color("333842"))
	spots.append({"id": "notice", "pos": p + Vector3(best["n"].x, 0, best["n"].y) * 1.2, "label": "Read the notice board", "title": "Also on at Louisiana", "text": full.strip_edges(), "r": 2.6})

func _hang(e: Dictionary) -> void:
	var rooms: Array = e["rooms"]
	var style: String = e["style"]
	var title: String = e["title"]
	var spacing: float = e["spacing"] if e["spacing"] > 0 else 3.4
	var slots := _slots(rooms, spacing)
	if slots.is_empty():
		return
	# the title wall
	var s0: Dictionary = slots[0]
	var tp: Vector3 = s0["p"]
	var rot: float = s0["rot"]
	var side := Vector3(cos(rot), 0, -sin(rot))
	_label(tp + Vector3.UP * 2.35 - side * 0.9, rot, title, 64, 0, Color("1f2430"))
	_label(tp + Vector3.UP * 2.05 - side * 0.9, rot, String(e["dates"]), 26, 0, Color("6b5d50"))
	_label(tp + Vector3.UP * 1.75 - side * 0.9, rot, String(e["text"]), 22, 640, Color("333842"))
	spots.append({"id": "text_" + String(e["key"]), "pos": tp + Vector3(s0["n"].x, 0, s0["n"].y) * 1.2, "label": "Read about " + title, "title": title, "text": String(e["dates"]) + "\n\n" + String(e["text"]), "r": 2.6})
	var max_frames: int = e.get("frames", 0)
	if style == "none" or max_frames <= 0:
		return
	var size: Vector2 = e["size"]
	var works: Array = e["works"]
	var chapters: Array = e.get("chapters", [])
	var chapter_every := maxi(1, (slots.size() - 1) / maxi(1, chapters.size()))
	var wi := 0
	var hung := 0
	var every := maxf(1.0, (slots.size() - 1) / float(max_frames))
	for i in range(1, slots.size()):
		if hung >= max_frames or fmod(i - 1, every) >= 1.0:
			continue
		hung += 1
		var s: Dictionary = slots[i]
		var p: Vector3 = s["p"]
		var r: float = s["rot"]
		var sd := Vector3(cos(r), 0, -sin(r))
		if not chapters.is_empty() and (i - 1) % chapter_every == 0 and (i - 1) / chapter_every < chapters.size():
			var ch: Array = chapters[(i - 1) / chapter_every]
			_label(p + Vector3.UP * 2.1 - sd * 0.8, r, String(ch[0]), 48, 0, Color("1f2430"))
			_label(p + Vector3.UP * 1.8 - sd * 0.8, r, String(ch[1]), 22, 520, Color("333842"))
			continue
		var st := style
		if style == "mixed":
			st = ["photo", "bands", "bold", "dream"][i % 4]
		var tex := art_texture(st, i % 4)
		var sz := size
		if style == "photo" or style == "kids":
			sz = size * rng.randf_range(0.9, 1.1)
		_frame(p + Vector3.UP * (1.55 + (0.1 if sz.y > 1.8 else 0.0)), r, sz, tex, Color("2a2a2a") if style == "photo" else Color("e9e1d3"))
		if wi < works.size():
			var wk: Array = works[wi]
			_label(p + Vector3.UP * 1.25 + sd * (sz.x / 2.0 + 0.15), r, String(e["title"]).split(":")[0] + "\n" + String(wk[0]) + ", " + String(wk[1]) + "\n(stand-in)", 18, 0, Color("3a3a3a"))
			wi += 1
	# benches down the middle of the bigger rooms
	for rid in rooms:
		if not world.room_by_id.has(rid):
			continue
		var room: Dictionary = world.room_by_id[rid]
		if room["kind"] == "corridor":
			continue
		var c: Vector3 = room["center"]
		bench_spots.append(Vector3(c.x, world.ground_y(c.x, c.z), c.z))

func _place(room_id: String, offset: Vector2 = Vector2.ZERO) -> Vector3:
	var room: Dictionary = world.room_by_id[room_id]
	var c: Vector3 = room["center"]
	var x := c.x + offset.x
	var z := c.z + offset.y
	return Vector3(x, world.ground_y(x, z), z)

func _specials() -> void:
	# the Giacometti Gallery: tall slender stand-ins on low plinths, a bench facing the lake
	var bronze: StandardMaterial3D = world.mat(Color("4a3628"), 0.75, "bronze")
	var gi := 0
	for off in [Vector2(-2.5, -1.0), Vector2(0.5, -3.0), Vector2(2.5, 1.0), Vector2(-0.5, 2.5)]:
		var gp := _place("185761309", off)
		world._box(null, gp + Vector3(0, 0.2, 0), Vector3(0.9, 0.4, 0.9), world.mat(Color("ece4da"), 0.9, "plinth"), true)
		var hgt := 1.6 + gi * 0.35
		world._box(null, gp + Vector3(0, 0.4 + hgt / 2.0, 0), Vector3(0.07, hgt, 0.07), bronze, false)
		world._box(null, gp + Vector3(0, 0.45, 0), Vector3(0.35, 0.1, 0.25), bronze, false)
		gi += 1
	# the children's wing: low tables with paper and crayons
	for k in 3:
		var tpos := _place("185761315", Vector2(-1.5 + k * 1.8, k * 1.2 - 1.0))
		world._box(null, tpos + Vector3(0, 0.33, 0), Vector3(1.6, 0.06, 0.9), world.mat(Color("f2c230"), 0.7, "kidtable"), true)
		world._box(null, tpos + Vector3(0, 0.37, 0), Vector3(0.5, 0.01, 0.4), world.mat(Color("fbf8f2"), 0.9, "paper"), false)
		world._box(null, tpos + Vector3(0, 0.16, 0), Vector3(0.08, 0.32, 0.08), world.mat(Color("3a3d44"), 0.5, "tableleg"), false)
		for c in 3:
			var cr := Vector3(-0.5 + c * 0.5, 0.0, 0.08)
			world._box(null, tpos + cr + Vector3(0, 0.3801, 0), Vector3(0.012, 0.012, 0.13), world.mat(Color.from_hsv(c * 0.3, 0.7, 0.85), 0.6), false)
		for sx in [-0.5, 0.5]:
			for sz in [-0.75, 0.75]:
				# low stools around the table
				world._box(null, tpos + Vector3(sx, 0.15, sz), Vector3(0.32, 0.3, 0.32), world.mat(Color("e8452c") if sz < 0 else Color("2c7be8"), 0.7, "stool%d" % (1 if sz < 0 else 2)), true)
	# the entrance: ticket desk and shop shelves
	var dp := Vector3(world.DESK_XZ.x, world.ground_y(world.DESK_XZ.x, world.DESK_XZ.y), world.DESK_XZ.y)
	_label(dp + Vector3(-0.45, 1.75, -0.9), -PI / 2, "LOUISIANA\nMuseum of Modern Art", 40, 0, Color("1f2430"))
	_label(dp + Vector3(-0.45, 1.0, -0.9), -PI / 2, "In this game the buildings follow the real plan,\nand the exhibitions, titles and dates are real.\nThe artworks are stand-ins.", 18, 0, Color("555555"))
	for k in 3:
		var sp := _place("185761307", Vector2(3.0 + k * 2.0, 4.0))
		world._box(null, sp + Vector3(0, 0.8, 0), Vector3(1.6, 1.6, 0.5), world.mat(Color("e8e1d8"), 0.8, "shelf"), true)
		for bk in 5:
			world._box(null, sp + Vector3(-0.6 + bk * 0.3, 1.0 + (bk % 2) * 0.4, 0.2), Vector3(0.2, 0.3, 0.06), world.mat(Color.from_hsv(bk * 0.17, 0.5, 0.8), 0.8), false)
	# the café: counter and tables
	for k in 3:
		var tp2 := _place("185761321", Vector2(-8.0 + k * 3.6, 2.5 + (k % 2) * 1.5))
		_table(tp2)

func _table(p: Vector3) -> void:
	world._box(null, p + Vector3(0, 0.74, 0), Vector3(0.9, 0.04, 0.9), world.mat(Color("8c8f96"), 0.4, "tabletop"), true)
	world._box(null, p + Vector3(0, 0.37, 0), Vector3(0.08, 0.74, 0.08), world.mat(Color("3a3d44"), 0.5, "tableleg"), false)
