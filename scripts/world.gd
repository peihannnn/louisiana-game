extends Node3D
## Louisiana and its grounds, built from res://data: the real building footprints (OpenStreetMap),
## floor and roof heights and the ground itself from Denmark's national laser scan.
## Axes: x east toward the Øresund, z south, y up, metres. Sea level is y = 0.

signal nav_ready

## The rooms you can walk into. Every other wing is built as a closed exterior.
## data/route_fixes.json (stairs, ramps, closing walls) is generated for exactly this list.
## The ticket desk, set back from the west door so the doorway stays clear.
const DESK_XZ := Vector2(-50.0, 41.25)

const KEEP_ROOMS := ["185761307", "185761307-1", "185761309", "185761312", "185761315", "185761321",
	"villa_link", "north_corridor", "west_link", "185761305"]

## The West Wing gets its own interior (scripts/westwing.gd): a lower timber ceiling, this far above its floor.
const WEST_WING := "185761312"
const WW_CEILING := 4.4

## Added to every wing's surveyed ceiling height, so rooms don't feel low in third person.
const CEILING_RAISE := 0.8

const C_WHITE := Color("f7ece2")
const C_TIMBER := Color("c07f45")
const C_TILE := Color("c08a78")
const C_POST := Color("38363a")
const C_STONE := Color("ddd2c8")

var site: Dictionary
var hmap: PackedFloat32Array
var X0 := 0.0
var Z0 := 0.0
var COLS := 0
var ROWS := 0
var lake_level := 0.0
var calder_level := 0.0
var closed_polys: Array = []       # footprints of the wings you can't enter (for the map)
var keepout: Array = []            # [Vector2 centre, radius]: stairs and ramps, kept clear of furniture
var jamb_points: Array[Vector2] = [] # door posts, kept clear of plants
var fittings: Array[Vector3] = []
var walkable_footprints_cache: Array = [] # ceiling positions that get a visible light fitting
var rooms: Array = []            # {id, name, poly (PackedVector2Array), center (Vector3)}
var room_by_id := {}
var walls_by_room := {}          # id -> Array of wall records
var body: StaticBody3D
var boat: Node3D
var nav_map: RID
var is_nav_ready := false
var mats := {}
var tex_cache := {}
var rng := RandomNumberGenerator.new()

# ---------------------------------------------------------------- materials
func mat(col: Color, rough: float = 0.85, key: String = "") -> StandardMaterial3D:
	var k: String = key if key != "" else col.to_html() + str(rough)
	if mats.has(k):
		return mats[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mats[k] = m
	return m

## A tiled StandardMaterial3D built from a procedurally painted texture (no external assets).
func textured_mat(tex: ImageTexture, rough: float, key: String) -> StandardMaterial3D:
	if mats.has(key):
		return mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = rough
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mats[key] = m
	return m

static func _hash2(x: float, y: float) -> float:
	var v := sin(x * 127.1 + y * 311.7) * 43758.5453
	return v - floorf(v)

static func _vnoise(x: float, y: float) -> float:
	var ix := floorf(x)
	var iy := floorf(y)
	var fx := x - ix
	var fy := y - iy
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	var a := _hash2(ix, iy)
	var b := _hash2(ix + 1.0, iy)
	var c := _hash2(ix, iy + 1.0)
	var d := _hash2(ix + 1.0, iy + 1.0)
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fy)

## Pale oak boards, laid in a herringbone-ish stagger, with brushed grain streaks.
func wood_floor_texture() -> ImageTexture:
	if tex_cache.has("woodfloor"):
		return tex_cache["woodfloor"]
	var size := 512            # covers 4 x 4 m
	var board_w := 24          # about 19 cm
	var board_len := 256       # 2 m
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	var base := Color("d6a974")
	for y in size:
		# the last board in the tile takes up the remainder, so the texture repeats cleanly
		var row := mini(int(y / float(board_w)), int(size / float(board_w)) - 1)
		var shift := int(_hash2(row, 7.0) * board_len)
		for x in size:
			var sx := (x + shift) % size
			var board := int(sx / float(board_len))
			var tone := (_hash2(row, board + 13.0) - 0.5) * 0.2
			var grain := (_vnoise(sx * 0.018 + row * 17.0, y * 0.45) - 0.5) * 0.14
			var v := tone + grain
			var c := base.lightened(v) if v > 0 else base.darkened(-v)
			if y - row * board_w == 0 or sx % board_len == 0:
				c = c.darkened(0.3)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	tex_cache["woodfloor"] = t
	return t

## Rose-brown stone laid in a running bond, each tile a slightly different tone.
func tile_floor_texture() -> ImageTexture:
	if tex_cache.has("tilefloor"):
		return tex_cache["tilefloor"]
	var size := 512
	var tw := 64
	var th := 32
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	var base := Color("c46a50")
	for y in size:
		var row := int(y / float(th))
		var shift := (row % 2) * 32
		for x in size:
			var sx := (x + shift) % size
			var col := int(sx / float(tw))
			var v := (_hash2(col, row) - 0.5) * 0.22 + (_vnoise(x * 0.09, y * 0.09) - 0.5) * 0.1
			var c := base.lightened(v) if v > 0 else base.darkened(-v)
			if sx % tw < 2 or y % th < 2:
				c = Color("cc9a80")
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	tex_cache["tilefloor"] = t
	return t

## Timber ceiling battens with dark gaps between them.
func slat_ceiling_texture() -> ImageTexture:
	if tex_cache.has("slats"):
		return tex_cache["slats"]
	var size := 512
	var pitch := 32            # 25 cm
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var slat := int(x / float(pitch))
			var v := (_hash2(slat, 3.0) - 0.5) * 0.16 + (_vnoise(x * 0.4, y * 0.015 + slat * 5.0) - 0.5) * 0.12
			var c := C_TIMBER.lightened(v) if v > 0 else C_TIMBER.darkened(-v)
			if x % pitch < 5:
				c = C_TIMBER.darkened(0.55)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	tex_cache["slats"] = t
	return t

## Large pale blush stone tiles (1 m) for the West Wing.
func blush_tile_texture() -> ImageTexture:
	if tex_cache.has("blush"):
		return tex_cache["blush"]
	var size := 512
	var t := 128
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	var base := Color("eed9cf")
	for y in size:
		for x in size:
			var v := (_hash2(int(x / float(t)), int(y / float(t))) - 0.5) * 0.06 + (_vnoise(x * 0.03, y * 0.03) - 0.5) * 0.05
			var c := base.lightened(v) if v > 0 else base.darkened(-v)
			if x % t < 2 or y % t < 2:
				c = Color("d6bfb5")
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var tx := ImageTexture.create_from_image(img)
	tex_cache["blush"] = tx
	return tx

## Fine honey-coloured timber battens for the West Wing ceiling.
func honey_slat_texture() -> ImageTexture:
	if tex_cache.has("honeyslats"):
		return tex_cache["honeyslats"]
	var size := 512
	var pitch := 24            # 19 cm
	var base := Color("c8a072")
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var slat := int(x / float(pitch))
			var v := (_hash2(slat, 5.0) - 0.5) * 0.12 + (_vnoise(x * 0.5, y * 0.02 + slat * 3.0) - 0.5) * 0.1
			var c := base.lightened(v) if v > 0 else base.darkened(-v)
			if x % pitch < 4:
				c = base.darkened(0.25)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var tx := ImageTexture.create_from_image(img)
	tex_cache["honeyslats"] = tx
	return tx

## Softly uneven plaster, so gallery walls aren't a dead-flat colour under the lights.
func plaster_texture(base: Color, key: String) -> ImageTexture:
	if tex_cache.has(key):
		return tex_cache[key]
	var w := 256
	var h := 256
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGB8)
	for y in h:
		for x in w:
			var n := _vnoise(x * 0.06, y * 0.06) * 0.6 + _vnoise(x * 0.2, y * 0.2) * 0.4
			var c := base.lightened((n - 0.5) * 0.07)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	tex_cache[key] = t
	return t

func glass_mat() -> StandardMaterial3D:
	if mats.has("glass"):
		return mats["glass"]
	var g := StandardMaterial3D.new()
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.albedo_color = Color(0.8, 0.9, 0.96, 0.14)
	g.roughness = 0.03
	g.metallic = 0.25
	g.metallic_specular = 0.9
	g.cull_mode = BaseMaterial3D.CULL_DISABLED
	mats["glass"] = g
	return g

# ---------------------------------------------------------------- loading
func build() -> void:
	rng.seed = 1958
	site = JSON.parse_string(FileAccess.get_file_as_string("res://data/site.json"))
	_raise_ceilings()
	walkable_footprints_cache = walkable_footprints()
	var t: Dictionary = site["terrain"]
	X0 = t["x0"]
	Z0 = t["z0"]
	COLS = int(t["cols"])
	ROWS = int(t["rows"])
	hmap = FileAccess.get_file_as_bytes("res://data/height.bin").to_float32_array()
	lake_level = site["lake"]["level"]
	calder_level = site["calder"]["level"]
	body = StaticBody3D.new()
	body.collision_layer = 1
	add_child(body)
	_terrain()
	_water()
	_buildings()
	_villa()
	_repairs()
	_route_fixes()
	_solids()
	_terrace()
	_trees()
	_bounds()

func is_kept(id: String) -> bool:
	return id in KEEP_ROOMS

## Floor height of a footprint at p: flat rooms have one height, sloping corridors are interpolated.
func poly_floor(poly: PackedVector2Array, fy: PackedFloat32Array, p: Vector2) -> float:
	var lo := fy[0]
	var hi := fy[0]
	for y in fy:
		lo = minf(lo, y)
		hi = maxf(hi, y)
	if hi - lo < 0.01:
		return lo
	var idx := Geometry2D.triangulate_polygon(poly)
	for k in range(0, idx.size(), 3):
		var a := poly[idx[k]]
		var b := poly[idx[k + 1]]
		var c := poly[idx[k + 2]]
		if Geometry2D.point_is_inside_triangle(p, a, b, c):
			var den := (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y)
			if absf(den) < 1e-9:
				break
			var wa := ((b.y - c.y) * (p.x - c.x) + (c.x - b.x) * (p.y - c.y)) / den
			var wb := ((c.y - a.y) * (p.x - c.x) + (a.x - c.x) * (p.y - c.y)) / den
			return wa * fy[idx[k]] + wb * fy[idx[k + 1]] + (1.0 - wa - wb) * fy[idx[k + 2]]
	var near := 0
	for k in poly.size():
		if poly[k].distance_squared_to(p) < poly[near].distance_squared_to(p):
			near = k
	return fy[near]

## Every walkable footprint: [poly, corner heights, floor lift], villa included.
func walkable_footprints() -> Array:
	var out: Array = []
	for b in site["buildings"]:
		if not is_kept(b["id"]):
			continue
		var poly := PackedVector2Array()
		var fy := PackedFloat32Array()
		for p in b["floor"]:
			poly.append(Vector2(float(p[0]), float(p[2])))
			fy.append(float(p[1]))
		out.append([poly, fy, 0.03 if b["kind"] == "corridor" else 0.045])
	var vp := PackedVector2Array()
	for p in site["villa"]["poly"]:
		vp.append(v2(p))
	var g: float = site["villa"]["ground"]
	out.append([vp, PackedFloat32Array([g, g, g, g]), 0.04])
	return out

## Is p inside, or within d metres of, a room you can walk into?
func near_kept(p: Vector2, d: float) -> bool:
	for f in walkable_footprints_cache:
		var poly: PackedVector2Array = f[0]
		if Geometry2D.is_point_in_polygon(p, poly):
			return true
		for k in poly.size():
			var q := Geometry2D.get_closest_point_to_segment(p, poly[k], poly[(k + 1) % poly.size()])
			if q.distance_to(p) < d:
				return true
	return false

func _raise_ceilings() -> void:
	for b in site["buildings"]:
		b["h"] = float(b["h"]) + CEILING_RAISE
		if not b["ramp"]:
			b["roof_y"] = float(b["roof_y"]) + CEILING_RAISE
	for w in site["walls"]:
		w[6] = float(w[6]) + CEILING_RAISE
		w[7] = float(w[7]) + CEILING_RAISE

## Closes the gaps between neighbouring footprints, listed in data/repairs.json: wall above
## openings, posts where walls stop short of each other, and floor under the slivers between rooms.
## (Made from site.json; it needs remaking if that file changes.)
func _repairs() -> void:
	var fix: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/repairs.json"))
	var s_lintel := _new_st()
	for r in fix["lintels"]:
		var a := Vector2(float(r[0]), float(r[1]))
		var b := Vector2(float(r[2]), float(r[3]))
		if not near_kept((a + b) / 2.0, 0.3):
			continue
		var y0 := float(r[4]) + CEILING_RAISE * float(r[5])
		var y1 := float(r[6]) + CEILING_RAISE * float(r[7]) + 0.05
		var n := (b - a).orthogonal().normalized()
		_slab(s_lintel, a, b, y0, y0, y1, y1, n, 0.3, true)
	_commit(s_lintel, mat(C_WHITE, 0.9, "lintel"))
	for r in fix["jambs"]:
		if not near_kept(Vector2(float(r[0]), float(r[1])), 0.3):
			continue
		jamb_points.append(Vector2(float(r[0]), float(r[1])))
		var y0 := float(r[2]) - 0.2
		var y1 := float(r[3]) + CEILING_RAISE * float(r[4])
		var glazed := int(r[6]) == 1
		var side := 0.28 if glazed else 0.36
		var m := mat(C_POST, 0.5, "post") if glazed else mat(C_WHITE, 0.9, "lintel")
		_box(null, Vector3(float(r[0]), (y0 + y1) / 2.0, float(r[1])), Vector3(side, y1 - y0, side), m, true, float(r[5]))
	var s_wood := _new_st()
	var s_tile := _new_st()
	var strip_faces := PackedVector3Array()
	for r in fix["bridges"]:
		var a := Vector2(float(r[0]), float(r[1]))
		var b := Vector2(float(r[2]), float(r[3]))
		var n := Vector2(float(r[4]), float(r[5]))
		# only between two rooms you can walk into, and only where their floors meet level
		var other := _walkable_at((a + b) / 2.0 + n * 0.4)
		if other.is_empty() or not near_kept((a + b) / 2.0, 0.05):
			continue
		var oy := poly_floor(other[0], other[1], (a + b) / 2.0 + n * 0.4) + float(other[2])
		if absf(oy - (float(r[6]) + float(r[7])) / 2.0) > 0.15:
			continue
		var strip := PackedVector2Array([a - n * 0.1, b - n * 0.1, b + n * 0.6, a + n * 0.6])
		var ya := float(r[6])
		var yb := float(r[7])
		# just under the real floors, so it only shows where there was a hole
		strip_faces += _cap(s_tile if int(r[8]) == 1 else s_wood, strip, PackedFloat32Array([ya, yb, yb, ya]), 1.0, 0.015)
	if not strip_faces.is_empty():
		var scs := CollisionShape3D.new()
		var sshape := ConcavePolygonShape3D.new()
		sshape.backface_collision = true
		sshape.set_faces(strip_faces)
		scs.shape = sshape
		body.add_child(scs)
	_commit(s_wood, textured_mat(wood_floor_texture(), 0.38, "wood"), false)
	_commit(s_tile, textured_mat(tile_floor_texture(), 0.55, "tile"), false)

func _walkable_at(p: Vector2) -> Array:
	for f in walkable_footprints_cache:
		if Geometry2D.is_point_in_polygon(p, f[0]):
			return f
	return []

## Stairs, ramps and closing walls on the walking route, from data/route_fixes.json.
## Ramps join floors that differ by up to 0.7 m; stairs take the two big drops off the north wing
## corridor; walls close the other drops. Each has a visible mesh and the same collision.
func _route_fixes() -> void:
	var fix: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/route_fixes.json"))
	if Array(fix["keep"]) != KEEP_ROOMS:
		push_warning("data/route_fixes.json was made for a different KEEP_ROOMS list; regenerate it")
	var s_wood := _new_st()
	var s_tile := _new_st()
	var s_blush := _new_st()
	for r in fix["ramps"]:
		var q: Array = r["quad"]
		var c: Array[Vector3] = []
		for v in q:
			c.append(Vector3(float(v[0]), float(v[2]), float(v[1])))
		var room: Dictionary = room_by_id.get(String(r["room"]), {})
		var st := s_tile if room.get("kind", "") == "corridor" else s_wood
		if String(r["room"]) == WEST_WING:
			st = s_blush
		var n := (c[1] - c[0]).cross(c[3] - c[0]).normalized()
		if n.y < 0:
			n = -n
		_quad(st, c[0], c[1], c[2], c[3], n)
		_quad(st, c[0], c[3], c[2], c[1], n)
		var pts := PackedVector3Array()
		for v in c:
			pts.append(v)
			pts.append(v + Vector3.DOWN * 0.5)
		var cs := CollisionShape3D.new()
		var cv := ConvexPolygonShape3D.new()
		cv.points = pts
		cs.shape = cv
		body.add_child(cs)
		var mid := (c[0] + c[1] + c[2] + c[3]) / 4.0
		keepout.append([Vector2(mid.x, mid.z), c[0].distance_to(c[2]) / 2.0 + 0.3])
	_commit(s_wood, textured_mat(wood_floor_texture(), 0.38, "wood"), false)
	_commit(s_tile, textured_mat(tile_floor_texture(), 0.55, "tile"), false)
	_commit(s_blush, textured_mat(blush_tile_texture(), 0.5, "blush"), false)
	var s_steps := _new_st()
	for r in fix["stairs"]:
		var a := Vector2(float(r["a"][0]), float(r["a"][1]))
		var b := Vector2(float(r["b"][0]), float(r["b"][1]))
		var dir := Vector2(float(r["dir"][0]), float(r["dir"][1]))
		var top := float(r["top"])
		var bottom := float(r["bottom"])
		var run := float(r["run"])
		var steps := maxi(2, int(ceil((top - bottom) / 0.18)))
		var rise := (top - bottom) / steps
		var tread := run / steps
		var width := a.distance_to(b)
		var rot := atan2(-(b.y - a.y), b.x - a.x)
		var mid := (a + b) / 2.0
		for k in steps - 1:
			var surf := top - (k + 1) * rise
			var c := mid + dir * (k + 0.5) * tread
			var hgt := surf - (bottom - 0.05)
			_post(s_steps, Vector3(c.x, bottom - 0.05 + hgt / 2.0, c.y), Vector3(width, hgt, tread), rot)
		# collision: one smooth slope through the middle of each step
		var pts := PackedVector3Array()
		# it starts level with the floor above and runs 0.4 m over it, so there's no lip to climb
		for e in [a, b]:
			var back: Vector2 = e - dir * 0.4
			var foot: Vector2 = e + dir * run
			pts.append(Vector3(back.x, top, back.y))
			pts.append(Vector3(e.x, top, e.y))
			pts.append(Vector3(foot.x, bottom, foot.y))
			pts.append(Vector3(back.x, bottom - 0.1, back.y))
			pts.append(Vector3(foot.x, bottom - 0.1, foot.y))
		var cs := CollisionShape3D.new()
		var cv := ConvexPolygonShape3D.new()
		cv.points = pts
		cs.shape = cv
		body.add_child(cs)
		# low side walls, so nobody walks off the edge of the stairs
		var s_side := s_steps
		for e in [a, b]:
			var foot: Vector2 = e + dir * run
			var inward: Vector2 = (mid - e).normalized()
			var p0: Vector2 = e - inward * 0.08
			var p1: Vector2 = foot - inward * 0.08
			_slab(s_side, p0, p1, bottom - 0.05, bottom - 0.05, top + 0.9, bottom + 0.9, inward, 0.16, true)
		keepout.append([mid + dir * run * 0.5, run * 0.5 + width * 0.5 + 0.8])
	_commit(s_steps, textured_mat(wood_floor_texture(), 0.38, "wood"))
	var s_close := _new_st()
	for r in fix["closures"]:
		var a := Vector2(float(r[0]), float(r[1]))
		var b := Vector2(float(r[2]), float(r[3]))
		var n := Vector2(float(r[6]), float(r[7]))
		_slab(s_close, a, b, float(r[4]), float(r[4]), float(r[5]), float(r[5]), n, 0.3, true)
	_commit(s_close, mats["white"])

## Cuts a roof's overhang away where it would poke into a neighbouring room with a higher ceiling.
func _trim_overhang(roof: PackedVector2Array, mine: Dictionary) -> Array:
	var pieces: Array = [roof]
	for other in site["buildings"]:
		if other["ramp"] or other["id"] == mine["id"]:
			continue
		if float(other["roof_y"]) < float(mine["roof_y"]) + 0.1:
			continue
		var cut := PackedVector2Array()
		for p in other["floor"]:
			cut.append(Vector2(float(p[0]), float(p[2])))
		var next: Array = []
		for piece in pieces:
			var result := Geometry2D.clip_polygons(piece, cut)
			var has_hole := false
			for r in result:
				if Geometry2D.is_polygon_clockwise(r) != Geometry2D.is_polygon_clockwise(piece):
					has_hole = true
			if has_hole:
				next.append(piece)
			else:
				next.append_array(result)
		pieces = next
	return pieces

## Height you stand at: the floor inside a room you can walk into, otherwise the ground.
func ground_y(x: float, z: float) -> float:
	var p := Vector2(x, z)
	for f in walkable_footprints_cache:
		if Geometry2D.is_point_in_polygon(p, f[0]):
			return poly_floor(f[0], f[1], p) + float(f[2])
	return terrain_y(x, z)

func terrain_y(x: float, z: float) -> float:
	var fx := clampf(x - X0, 0.0, COLS - 1.001)
	var fz := clampf(z - Z0, 0.0, ROWS - 1.001)
	var i := int(fx)
	var j := int(fz)
	var tx := fx - i
	var tz := fz - j
	var a := hmap[j * COLS + i] * (1.0 - tx) + hmap[j * COLS + i + 1] * tx
	var b := hmap[(j + 1) * COLS + i] * (1.0 - tx) + hmap[(j + 1) * COLS + i + 1] * tx
	return a * (1.0 - tz) + b * tz

func v2(p) -> Vector2:
	return Vector2(float(p[0]), float(p[1]))

func room_at(p: Vector3) -> Dictionary:
	var q := Vector2(p.x, p.z)
	for r in rooms:
		if Geometry2D.is_point_in_polygon(q, r["poly"]):
			return r
	return {}

# ---------------------------------------------------------------- ground
const TERRAIN_SHADER := """
shader_type spatial;
render_mode cull_back;
uniform sampler2D hmap : filter_linear, repeat_disable;
uniform sampler2D cmap : source_color, filter_linear, repeat_disable;
uniform vec2 origin;
uniform vec2 gsize;
uniform bool apron = false;
varying vec3 wp;
float hs(vec2 xz) { return textureLod(hmap, (xz - origin + 0.5) / gsize, 0.0).r; }
float height(vec2 xz) {
	if (!apron) return hs(xz);
	vec2 c = clamp(xz, origin, origin + gsize - 1.0);
	float he = hs(c);
	float od = length(xz - c);
	float target = (xz.x > 160.0 && he < 1.0) ? -3.0 : 12.0;
	float h = mix(he, target, smoothstep(0.0, 1.0, od / 160.0));
	if (od > 0.0 && h < 0.25) h = -1.2 - min(2.0, (0.25 - h) * 4.0);
	if (od <= 0.0) h -= 3.0;
	return h;
}
void vertex() {
	vec2 xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	float e = apron ? 8.0 : 1.0;
	float h = height(xz);
	VERTEX.y = h;
	float hx = height(xz + vec2(e, 0.0)) - height(xz - vec2(e, 0.0));
	float hz = height(xz + vec2(0.0, e)) - height(xz - vec2(0.0, e));
	NORMAL = normalize(vec3(-hx / (2.0 * e), 1.0, -hz / (2.0 * e)));
	wp = vec3(xz.x, h, xz.y);
}
float n2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(n2(i), n2(i + vec2(1.0, 0.0)), f.x), mix(n2(i + vec2(0.0, 1.0)), n2(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec3 col;
	if (apron) {
		col = vec3(0.2, 0.33, 0.07);
		if (wp.y < 1.6) col = vec3(0.79, 0.66, 0.5);
		if (wp.y < -0.6) col = vec3(0.19, 0.31, 0.36);
	} else {
		col = texture(cmap, (wp.xz - origin + 0.5) / gsize).rgb;
	}
	float n = vn(wp.xz * 0.35) * 0.6 + vn(wp.xz * 1.9) * 0.4;
	col *= 0.88 + 0.22 * n;
	ALBEDO = col;
	ROUGHNESS = 0.96;
}
"""

func _terrain() -> void:
	var hb := FileAccess.get_file_as_bytes("res://data/height.bin")
	var himg := Image.create_from_data(COLS, ROWS, false, Image.FORMAT_RF, hb)
	var cimg := Image.create_from_data(COLS, ROWS, false, Image.FORMAT_RGB8, FileAccess.get_file_as_bytes("res://data/color.bin"))
	var sh := Shader.new()
	sh.code = TERRAIN_SHADER
	for apron in [false, true]:
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("hmap", ImageTexture.create_from_image(himg))
		m.set_shader_parameter("cmap", ImageTexture.create_from_image(cimg))
		m.set_shader_parameter("origin", Vector2(X0, Z0))
		m.set_shader_parameter("gsize", Vector2(COLS, ROWS))
		m.set_shader_parameter("apron", apron)
		var pm := PlaneMesh.new()
		if apron:
			pm.size = Vector2(4400, 4400)
			pm.subdivide_width = 274
			pm.subdivide_depth = 274
		else:
			pm.size = Vector2(COLS - 1, ROWS - 1)
			pm.subdivide_width = COLS - 2
			pm.subdivide_depth = ROWS - 2
		pm.custom_aabb = AABB(Vector3(-pm.size.x / 2.0, -30, -pm.size.y / 2.0), Vector3(pm.size.x, 90, pm.size.y))
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.material_override = m
		mi.position = Vector3(X0 + (COLS - 1) / 2.0, 0, Z0 + (ROWS - 1) / 2.0)
		if apron:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	# collision: a 513 x 513 height field
	var t: Dictionary = site["terrain"]
	var cn := int(t["cn"])
	var shape := HeightMapShape3D.new()
	shape.map_width = cn
	shape.map_depth = cn
	var hdata := FileAccess.get_file_as_bytes("res://data/collide.bin").to_float32_array()
	# inside the rooms the floors below carry you; the 1 m ground grid stays just under them
	var cx0 := float(t["cx0"])
	var cz0 := float(t["cz0"])
	for f in walkable_footprints_cache:
		var poly: PackedVector2Array = f[0]
		var lo := poly[0]
		var hi := poly[0]
		for q in poly:
			lo = lo.min(q)
			hi = hi.max(q)
		for j in range(maxi(0, int(floor(lo.y - cz0))), mini(cn, int(ceil(hi.y - cz0)) + 1)):
			for i in range(maxi(0, int(floor(lo.x - cx0))), mini(cn, int(ceil(hi.x - cx0)) + 1)):
				var q := Vector2(cx0 + i, cz0 + j)
				if Geometry2D.is_point_in_polygon(q, poly):
					var y := poly_floor(poly, f[1], q) + float(f[2]) - 0.08
					hdata[j * cn + i] = minf(hdata[j * cn + i], y)
	shape.map_data = hdata
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = Vector3(float(t["cx0"]) + (cn - 1) / 2.0, 0, float(t["cz0"]) + (cn - 1) / 2.0)
	body.add_child(cs)

# ---------------------------------------------------------------- water
const WATER_SHADER := """
shader_type spatial;
render_mode specular_schlick_ggx;
uniform vec3 deep : source_color = vec3(0.13, 0.37, 0.66);
uniform vec3 near_col : source_color = vec3(0.33, 0.6, 0.82);
uniform float wave = 1.0;
void fragment() {
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * 0.7;
	vec3 n = vec3(
		(sin(w.x * 0.45 + t) * 0.05 + sin(w.z * 0.9 - t * 1.4) * 0.04 + sin((w.x + w.z) * 2.3 + t * 2.1) * 0.02) * wave,
		1.0,
		(cos(w.z * 0.5 + t * 0.8) * 0.05 + sin((w.x - w.z) * 1.7 + t * 1.6) * 0.03) * wave);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n), 0.0)).xyz);
	float far_k = clamp(length(w.xz - CAMERA_POSITION_WORLD.xz) / 400.0, 0.0, 1.0);
	ALBEDO = mix(near_col, deep, 0.45 + far_k * 0.4);
	ROUGHNESS = 0.06;
	SPECULAR = 0.7;
}
"""

func _water() -> void:
	var sh := Shader.new()
	sh.code = WATER_SHADER
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(9000, 9000)
	sea.mesh = pm
	sea.position = Vector3(0, 0, 0)
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sea.material_override = sm
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	# the lake, still and darker
	var lm := ShaderMaterial.new()
	lm.shader = sh
	lm.set_shader_parameter("deep", Color("2f5a6a"))
	lm.set_shader_parameter("near_col", Color("5c8a8e"))
	lm.set_shader_parameter("wave", 0.35)
	var poly := PackedVector2Array()
	for p in site["lake"]["poly"]:
		poly.append(v2(p))
	var ys := PackedFloat32Array()
	ys.resize(poly.size())
	ys.fill(lake_level)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_cap(st, poly, ys, 1.0)
	var lake := MeshInstance3D.new()
	lake.mesh = st.commit()
	lake.material_override = lm
	lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lake)
	# Sweden: a low hazy coast across the Sound
	var coast := StandardMaterial3D.new()
	coast.albedo_color = Color("8b97b3")
	coast.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 20:
		var h := 9.0 + 8.0 * absf(sin(i * 1.7))
		_box(null, Vector3(2700 + sin(i) * 60, h / 2 - 2, -2200 + i * 230), Vector3(90, h, 250), coast, false)
	boat = Node3D.new()
	boat.position = Vector3(240, 0, -40)
	add_child(boat)
	_box(boat, Vector3(0, 0.3, 0), Vector3(1.4, 0.7, 4.6), mat(Color.WHITE, 0.4), false)
	var sail := CSGPolygon3D.new()
	sail.polygon = PackedVector2Array([Vector2(0, 0), Vector2(3.0, 0), Vector2(0, 8)])
	sail.depth = 0.05
	sail.material = mat(Color("fbf8f2"), 0.6)
	sail.position = Vector3(0, 0.7, 1.4)
	sail.rotation.y = PI / 2
	boat.add_child(sail)
	_box(boat, Vector3(0, 4.6, 0), Vector3(0.1, 8.4, 0.1), mat(Color("8a6a4a")), false)

# ---------------------------------------------------------------- geometry helpers
func _box(parent: Node, center: Vector3, size: Vector3, m: Material, collide: bool = true, rot_y: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = center
	mi.rotation.y = rot_y
	(parent if parent else self).add_child(mi)
	if collide:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		cs.position = center if parent == null else (parent as Node3D).to_global(center)
		cs.rotation.y = rot_y
		body.add_child(cs)
	return mi

## A flat or sloped polygon: triangulated on x-z, each corner at its own height (+lift).
func _cap(st: SurfaceTool, poly: PackedVector2Array, ys: PackedFloat32Array, up: float, lift: float = 0.0, uv_angle: float = 0.0) -> PackedVector3Array:
	var faces := PackedVector3Array()
	var idx := Geometry2D.triangulate_polygon(poly)
	if idx.is_empty():
		return faces
	for k in range(0, idx.size(), 3):
		var tri := [idx[k], idx[k + 1], idx[k + 2]]
		if up < 0:
			tri = [idx[k], idx[k + 2], idx[k + 1]]
		var pts: Array[Vector3] = []
		for v in tri:
			pts.append(Vector3(poly[v].x, ys[v] + lift, poly[v].y))
		var n := (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized()
		if n.y * up < 0:
			n = -n
		for p in pts:
			st.set_normal(n)
			st.set_uv(Vector2(p.x, p.z).rotated(uv_angle) * 0.25)
			st.add_vertex(p)
			faces.append(p)
	return faces

## Texture rotation that lines a room's pattern up with its longest side.
func _run_angle(poly: PackedVector2Array) -> float:
	var longest := Vector2.ZERO
	for k in poly.size():
		var side := poly[(k + 1) % poly.size()] - poly[k]
		if side.length() > longest.length():
			longest = side
	return PI / 2.0 - longest.angle()

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	for p in [a, b, c, a, c, d]:
		st.set_normal(n)
		st.set_uv(Vector2(p.x + p.z, p.y) * 0.25)
		st.add_vertex(p)

## A thick slab between two points on the ground: bottom ya/yb, top ta/tb at each end. n points inward.
func _slab(st: SurfaceTool, a: Vector2, b: Vector2, ya: float, yb: float, ta: float, tb: float, n: Vector2, thick: float, collide: bool) -> void:
	var o := -n * thick / 2.0
	var i := n * thick / 2.0
	var ao := Vector3(a.x + o.x, 0, a.y + o.y)
	var bo := Vector3(b.x + o.x, 0, b.y + o.y)
	var ai := Vector3(a.x + i.x, 0, a.y + i.y)
	var bi := Vector3(b.x + i.x, 0, b.y + i.y)
	var up := Vector3.UP
	var n3 := Vector3(n.x, 0, n.y)
	var d3 := Vector3(b.x - a.x, 0, b.y - a.y).normalized()
	var A0 := ao + up * ya
	var B0 := bo + up * yb
	var B1 := bo + up * tb
	var A1 := ao + up * ta
	var C0 := ai + up * ya
	var D0 := bi + up * yb
	var D1 := bi + up * tb
	var C1 := ai + up * ta
	_quad(st, A0, B0, B1, A1, -n3)
	_quad(st, C0, D0, D1, C1, n3)
	_quad(st, A1, B1, D1, C1, up)
	_quad(st, A0, A1, C1, C0, -d3)
	_quad(st, B0, B1, D1, D0, d3)
	if collide:
		var cs := CollisionShape3D.new()
		var cv := ConvexPolygonShape3D.new()
		cv.points = PackedVector3Array([A0, B0, B1, A1, C0, D0, D1, C1])
		cs.shape = cv
		body.add_child(cs)

func _post(st: SurfaceTool, p: Vector3, size: Vector3, rot_y: float) -> void:
	var bas := Basis(Vector3.UP, rot_y)
	var hx := bas.x * size.x / 2.0
	var hy := Vector3.UP * size.y / 2.0
	var hz := bas.z * size.z / 2.0
	var c := [p - hx - hy - hz, p + hx - hy - hz, p + hx + hy - hz, p - hx + hy - hz, p - hx - hy + hz, p + hx - hy + hz, p + hx + hy + hz, p - hx + hy + hz]
	_quad(st, c[0], c[1], c[2], c[3], -bas.z)
	_quad(st, c[5], c[4], c[7], c[6], bas.z)
	_quad(st, c[4], c[0], c[3], c[7], -bas.x)
	_quad(st, c[1], c[5], c[6], c[2], bas.x)
	_quad(st, c[3], c[2], c[6], c[7], Vector3.UP)
	_quad(st, c[4], c[5], c[1], c[0], Vector3.DOWN)

func _commit(st: SurfaceTool, m: Material, shadows: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func _new_st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

# ---------------------------------------------------------------- the buildings (Bo & Wohlert)
# ---------------------------------------------------------------- interior light
const LAMP_SPACING := 5.0
const LAMP_ENERGY := 0.6
const LAMP_RANGE := 8.0

## Evenly spaced warm lamps just under the ceiling of any room shape. ceil_y has one height per corner.
func _ceiling_lamps(poly: PackedVector2Array, ceil_y: PackedFloat32Array, energy: float = LAMP_ENERGY, tint: Color = Color("ffe8c8"), fitted: bool = true) -> void:
	var lo := poly[0]
	var hi := poly[0]
	for p in poly:
		lo = lo.min(p)
		hi = hi.max(p)
	var placed: Array[Vector2] = []
	# first pass keeps clear of the walls; the second fills narrow passages the first one missed
	for inset in [1.0, 0.3]:
		var x := lo.x + 0.5
		while x < hi.x:
			var z := lo.y + 0.5
			while z < hi.y:
				var c := Vector2(x, z)
				z += 0.5
				var ok := true
				for off in [Vector2.ZERO, Vector2(inset, 0), Vector2(-inset, 0), Vector2(0, inset), Vector2(0, -inset)]:
					if not Geometry2D.is_point_in_polygon(c + off, poly):
						ok = false
						break
				if not ok:
					continue
				for q in placed:
					if c.distance_to(q) < LAMP_SPACING:
						ok = false
						break
				if ok:
					placed.append(c)
			x += 0.5
	for c in placed:
		# sloping corridors: take the ceiling height of the nearest corner
		var near := 0
		for k in poly.size():
			if c.distance_squared_to(poly[k]) < c.distance_squared_to(poly[near]):
				near = k
		var l := OmniLight3D.new()
		l.position = Vector3(c.x, ceil_y[near] - 0.6, c.y)
		l.light_color = tint
		l.light_energy = energy
		l.light_specular = 0.2
		l.omni_range = LAMP_RANGE
		# switch off far-away lamps so the renderer isn't overloaded
		l.distance_fade_enabled = true
		l.distance_fade_begin = 35.0
		l.distance_fade_length = 10.0
		add_child(l)
		if fitted:
			fittings.append(Vector3(c.x, ceil_y[near] - 0.015, c.y))

## A wing you can't enter: a white volume with a roof, cut back wherever it overlaps a room you can.
func _closed_block(b: Dictionary, s_wall: SurfaceTool, s_top: SurfaceTool) -> void:
	var poly := PackedVector2Array()
	var fy := PackedFloat32Array()
	for p in b["floor"]:
		poly.append(Vector2(float(p[0]), float(p[2])))
		fy.append(float(p[1]))
	var pieces: Array = [poly]
	for f in walkable_footprints_cache:
		var next: Array = []
		for piece in pieces:
			var result := Geometry2D.clip_polygons(piece, f[0])
			var holed := false
			for r in result:
				if Geometry2D.is_polygon_clockwise(r) != Geometry2D.is_polygon_clockwise(piece):
					holed = true
			next.append_array([piece] if holed else result)
		pieces = next
	var ramp: bool = b["ramp"]
	var h: float = b["h"]
	for piece: PackedVector2Array in pieces:
		if absf(_area(piece)) < 0.5:
			continue
		closed_polys.append(piece)
		var tops := PackedFloat32Array()
		for q in piece:
			tops.append((poly_floor(poly, fy, q) + h) if ramp else float(b["roof_y"]))
		_cap(s_top, piece, tops, 1.0, 0.32)
		for k in piece.size():
			var a := piece[k]
			var c := piece[(k + 1) % piece.size()]
			if a.distance_to(c) < 0.02:
				continue
			var n := (c - a).orthogonal().normalized()
			var mid := (a + c) / 2.0
			if not Geometry2D.is_point_in_polygon(mid + n * 0.05, piece):
				n = -n
			var k2 := (k + 1) % piece.size()
			var ya := poly_floor(poly, fy, a) - 1.2
			var yc := poly_floor(poly, fy, c) - 1.2
			# set back inside its own footprint, so it never pokes into a neighbouring room
			_slab(s_wall, a + n * 0.16, c + n * 0.16, ya, yc, tops[k] + 0.32, tops[k2] + 0.32, n, 0.3, true)

func _buildings() -> void:
	var s_wall := _new_st()
	var s_glass := _new_st()
	var s_timber := _new_st()
	var s_roof := _new_st()
	var s_grass := _new_st()
	var s_floor := _new_st()
	var s_wood := _new_st()
	var s_post := _new_st()
	var s_ceiling := _new_st()
	var s_blush := _new_st()
	var s_trim := _new_st()
	var roof_faces := PackedVector3Array()
	var floor_faces := PackedVector3Array()
	var s_closed := _new_st()
	var s_closed_top := _new_st()
	var s_closed_grass := _new_st()
	for b in site["buildings"]:
		if not is_kept(b["id"]):
			_closed_block(b, s_closed, s_closed_grass if b["id"] == "east_wing" else s_closed_top)
			continue
		var poly := PackedVector2Array()
		var fy := PackedFloat32Array()
		for p in b["floor"]:
			poly.append(Vector2(float(p[0]), float(p[2])))
			fy.append(float(p[1]))
		var id: String = b["id"]
		var c: Array = b["center"]
		var r := {"id": id, "name": b["name"], "poly": poly, "center": Vector3(float(c[0]), float(c[1]), float(c[2])), "kind": b["kind"]}
		rooms.append(r)
		room_by_id[id] = r
		walls_by_room[id] = []
		# floor: rose tiles in the corridors, pale wood in the galleries
		# wood sits a touch above stone, so overlapping floors don't flicker through each other
		var floor_st := s_blush if id == WEST_WING else (s_floor if b["kind"] == "corridor" else s_wood)
		floor_faces += _cap(floor_st, poly, fy, 1.0, 0.03 if b["kind"] == "corridor" else 0.045, _run_angle(poly))
		# roof: timber ceiling under a white slab with an overhang; the East Wing is grassed over
		var h: float = b["h"]
		var rp := poly
		var ry := PackedFloat32Array()
		var ramp: bool = b["ramp"]
		if not ramp:
			var grown := Geometry2D.offset_polygon(poly, 0.5 if b["kind"] == "corridor" else 0.7, Geometry2D.JOIN_MITER)
			if grown.size() > 0:
				rp = grown[0]
		var pieces: Array = [rp] if ramp else _trim_overhang(rp, b)
		for piece: PackedVector2Array in pieces:
			rp = piece
			ry = PackedFloat32Array()
			for k in rp.size():
				if ramp:
					ry.append(fy[k] + h)
				else:
					ry.append(float(b["roof_y"]))
			roof_faces.append_array(_cap(s_ceiling, rp, ry, -1.0, 0.0, _run_angle(poly)))
			var top_st := s_grass if id == "east_wing" else s_roof
			roof_faces.append_array(_cap(top_st, rp, ry, 1.0, 0.32))
			for k in rp.size():
				var a3 := Vector3(rp[k].x, ry[k], rp[k].y)
				var k2 := (k + 1) % rp.size()
				var b3 := Vector3(rp[k2].x, ry[k2], rp[k2].y)
				var dd := (b3 - a3)
				var nn := Vector3(dd.z, 0, -dd.x).normalized()
				var drop := Vector3.DOWN * (0.14 if b["kind"] == "corridor" else 0.0)
				_quad(s_timber, a3 + drop, b3 + drop, b3 + Vector3.UP * 0.2, a3 + Vector3.UP * 0.2, nn)
				_quad(top_st, a3 + Vector3.UP * 0.2, b3 + Vector3.UP * 0.2, b3 + Vector3.UP * 0.32, a3 + Vector3.UP * 0.32, nn)
		# ceiling lamps spread across every room, corridors included
		var ceil_y := PackedFloat32Array()
		for k in poly.size():
			ceil_y.append(fy[k] + h if ramp else float(b["roof_y"]))
		if id == WEST_WING:
			# soft hidden fill under the new ceiling; the track lights do the visible work
			for k in poly.size():
				ceil_y[k] = fy[k] + WW_CEILING
			_ceiling_lamps(poly, ceil_y, 0.2, Color("f1e3e3"), false)
		else:
			_ceiling_lamps(poly, ceil_y, 0.4 if b["kind"] == "corridor" else LAMP_ENERGY)
		# keeps the random sequence (and so the planting outside) as it was before
		if b["kind"] != "corridor":
			for q in clampi(int(absf(_area(poly)) / 260.0), 1, 4):
				_random_inside(poly)
	var rcs := CollisionShape3D.new()
	var rshape := ConcavePolygonShape3D.new()
	rshape.backface_collision = true
	rshape.set_faces(roof_faces)
	rcs.shape = rshape
	body.add_child(rcs)
	# walls: whitewash, or full-height glass between slim posts with timber beams running out through it
	var fcs := CollisionShape3D.new()
	var fshape := ConcavePolygonShape3D.new()
	fshape.backface_collision = true
	fshape.set_faces(floor_faces)
	fcs.shape = fshape
	body.add_child(fcs)
	for w in site["walls"]:
		if not is_kept(String(w[11])):
			continue
		var a := Vector2(float(w[0]), float(w[1]))
		var bb := Vector2(float(w[2]), float(w[3]))
		var ya: float = w[4]
		var yb: float = w[5]
		var ta: float = w[6]
		var tb: float = w[7]
		var n := Vector2(float(w[8]), float(w[9]))
		var glass := int(w[10]) == 1
		var bid: String = w[11]
		if walls_by_room.has(bid):
			walls_by_room[bid].append(w)
		if glass:
			_slab(s_wall, a, bb, ya - 1.2, yb - 1.2, ya + 0.28, yb + 0.28, n, 0.26, false)
			var A := Vector3(a.x, ya + 0.28, a.y)
			var B := Vector3(bb.x, yb + 0.28, bb.y)
			_quad(s_glass, A, B, Vector3(bb.x, tb, bb.y), Vector3(a.x, ta, a.y), Vector3(n.x, 0, n.y))
			# window frame: sill and head rails, plus a transom on tall glazing
			_slab(s_post, a, bb, ya + 0.27, yb + 0.27, ya + 0.35, yb + 0.35, n, 0.12, false)
			_slab(s_post, a, bb, ta - 0.09, tb - 0.09, ta, tb, n, 0.12, false)
			if ta - ya > 3.0:
				_slab(s_post, a, bb, ya + 2.42, yb + 2.42, ya + 2.47, yb + 2.47, n, 0.08, false)
			# collision for the glass, so nobody walks through it
			var cs := CollisionShape3D.new()
			var cv := ConvexPolygonShape3D.new()
			var o := Vector3(n.x, 0, n.y) * 0.1
			cv.points = PackedVector3Array([A - o, B - o, Vector3(bb.x, tb, bb.y) - o, Vector3(a.x, ta, a.y) - o, A + o, B + o, Vector3(bb.x, tb, bb.y) + o, Vector3(a.x, ta, a.y) + o])
			cs.shape = cv
			body.add_child(cs)
			var L := a.distance_to(bb)
			var rot := atan2(-(bb.y - a.y), bb.x - a.x)
			var np := maxi(1, int(round(L / 2.4)))
			for k in np + 1:
				var t := k / float(np)
				var p := a.lerp(bb, t)
				var y0 := lerpf(ya, yb, t)
				var y1 := lerpf(ta, tb, t)
				_post(s_post, Vector3(p.x, (y0 + y1) / 2.0, p.y), Vector3(0.09, y1 - y0, 0.09), rot)
			var nbm := maxi(1, int(round(L / 1.2)))
			for k in nbm + 1:
				var t := k / float(nbm)
				var p := a.lerp(bb, t)
				var y1 := lerpf(ta, tb, t)
				_post(s_timber, Vector3(p.x + n.x * 0.2, y1 - 0.18, p.y + n.y * 0.2), Vector3(0.16, 0.36, 1.6), rot)
		else:
			_slab(s_wall, a, bb, ya - 1.2, yb - 1.2, ta, tb, n, 0.32, true)
			# a skirting board at the floor and a shadow line under the ceiling
			var face := n * 0.17
			_slab(s_trim, a + face, bb + face, ya + 0.02, yb + 0.02, ya + 0.13, yb + 0.13, n, 0.03, false)
			_slab(s_trim, a + face, bb + face, ta - 0.07, tb - 0.07, ta, tb, n, 0.02, false)
	var grass := mat(Color("7c9a46"), 1.0, "grassroof")
	_commit(s_wall, textured_mat(plaster_texture(C_WHITE, "wallplaster"), 0.85, "white"))
	_commit(s_glass, glass_mat(), false)
	_commit(s_timber, mat(C_TIMBER, 0.55, "timber"))
	_commit(s_roof, mat(Color("ece6de"), 0.9, "roof"))
	_commit(s_grass, grass)
	_commit(s_floor, textured_mat(tile_floor_texture(), 0.55, "tile"), false)
	_commit(s_wood, textured_mat(wood_floor_texture(), 0.38, "wood"), false)
	_commit(s_post, mat(C_POST, 0.5, "post"))
	_commit(s_closed, mats["white"])
	_commit(s_closed_top, mat(Color("ece6de"), 0.9, "roof"))
	_commit(s_closed_grass, grass)
	_commit(s_ceiling, textured_mat(slat_ceiling_texture(), 0.7, "slats"))
	_commit(s_blush, textured_mat(blush_tile_texture(), 0.5, "blush"), false)
	_commit(s_trim, mat(Color("6e6258"), 0.6, "trim"), false)

func _area(poly: PackedVector2Array) -> float:
	var a := 0.0
	for i in poly.size():
		var p := poly[i]
		var q := poly[(i + 1) % poly.size()]
		a += p.x * q.y - q.x * p.y
	return a / 2.0

func _random_inside(poly: PackedVector2Array) -> Vector2:
	var lo := poly[0]
	var hi := poly[0]
	for p in poly:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	for tries in 60:
		var q := Vector2(rng.randf_range(lo.x, hi.x), rng.randf_range(lo.y, hi.y))
		if Geometry2D.is_point_in_polygon(q, poly):
			return q
	return (lo + hi) / 2.0

# ---------------------------------------------------------------- the Old Villa (1855)
func _villa() -> void:
	var V: Dictionary = site["villa"]
	var P := PackedVector2Array()
	for p in V["poly"]:
		P.append(v2(p))
	var y0: float = V["ground"]
	var eave: float = V["eave"]
	var ridge: float = V["ridge"]
	var center := (P[0] + P[1] + P[2] + P[3]) / 4.0
	var s_wall := _new_st()
	for w in V["walls"]:
		var wa := Vector2(float(w[0]), float(w[1]))
		var wb := Vector2(float(w[2]), float(w[3]))
		var wn := Vector2(wb.y - wa.y, -(wb.x - wa.x)).normalized()
		if wn.dot(center - (wa + wb) / 2.0) < 0:
			wn = -wn
		_slab(s_wall, wa, wb, y0 - 1.5, y0 - 1.5, y0 + eave, y0 + eave, wn, 0.5, true)
	# lintels over every doorway, and a door frame on the park front
	for dr in V["doors"]:
		var di := int(dr[0])
		var dp0 := P[di]
		var dp1 := P[(di + 1) % 4]
		var du := (dp1 - dp0).normalized()
		var da := dp0 + du * float(dr[1])
		var db := dp0 + du * float(dr[2])
		var dn := Vector2(du.y, -du.x)
		if dn.dot(center - (da + db) / 2.0) < 0:
			dn = -dn
		_slab(s_wall, da, db, y0 + 2.7, y0 + 2.7, y0 + eave, y0 + eave, dn, 0.5, true)
	_commit(s_wall, mat(C_WHITE, 0.9, "white"))
	# ground floor: wooden floor, white ceiling (the first floor above)
	var ys := PackedFloat32Array([y0, y0, y0, y0])
	var s_floor := _new_st()
	var vff := _cap(s_floor, P, ys, 1.0, 0.04)
	var vcs := CollisionShape3D.new()
	var vshape := ConcavePolygonShape3D.new()
	vshape.backface_collision = true
	vshape.set_faces(vff)
	vcs.shape = vshape
	body.add_child(vcs)
	_commit(s_floor, textured_mat(wood_floor_texture(), 0.38, "villafloor"), false)
	var s_ceil := _new_st()
	var cf := PackedVector3Array()
	cf.append_array(_cap(s_ceil, P, ys, -1.0, 3.3))
	cf.append_array(_cap(s_ceil, P, ys, 1.0, 3.55))
	_commit(s_ceil, mat(C_WHITE, 0.9, "white"))
	var ccs := CollisionShape3D.new()
	var cshape := ConcavePolygonShape3D.new()
	cshape.backface_collision = true
	cshape.set_faces(cf)
	ccs.shape = cshape
	body.add_child(ccs)
	# hipped roof: eaves overhang 0.7 m, ridge along the long axis
	var o: PackedVector2Array = Geometry2D.offset_polygon(P, 0.7, Geometry2D.JOIN_MITER)[0]
	if o.size() != 4:
		o = P
	var L01 := o[0].distance_to(o[1])
	var L12 := o[1].distance_to(o[2])
	var rq := [o[0], o[1], o[2], o[3]] if L01 >= L12 else [o[1], o[2], o[3], o[0]]
	var short := minf(L01, L12)
	var mA: Vector2 = (rq[0] + rq[3]) / 2.0
	var mB: Vector2 = (rq[1] + rq[2]) / 2.0
	var dir := (mB - mA).normalized()
	var r1 := mA + dir * short / 2.0
	var r2 := mB - dir * short / 2.0
	var ye := y0 + eave
	var yr := y0 + ridge + 0.4
	var v: Array[Vector3] = []
	for c in rq:
		v.append(Vector3(c.x, ye, c.y))
	v.append(Vector3(r1.x, yr, r1.y))
	v.append(Vector3(r2.x, yr, r2.y))
	var s_roof := _new_st()
	for tri in [[0, 1, 5], [0, 5, 4], [1, 2, 5], [2, 3, 4], [2, 4, 5], [3, 0, 4]]:
		var A: Vector3 = v[tri[0]]
		var B: Vector3 = v[tri[1]]
		var Cc: Vector3 = v[tri[2]]
		var nn := (B - A).cross(Cc - A).normalized()
		if nn.y < 0:
			nn = -nn
		for pnt in [A, B, Cc]:
			s_roof.set_normal(nn)
			s_roof.add_vertex(pnt)
	_commit(s_roof, mat(Color("5d6470"), 0.95, "slate"))
	var eb := _new_st()
	var oy := PackedFloat32Array([ye, ye, ye, ye])
	_cap(eb, o, oy, -1.0, -0.22)
	_commit(eb, mat(C_WHITE, 0.9, "white"))
	# windows on both floors, chimneys
	var win := mat(Color("4d6272"), 0.25, "window")
	var frame := mat(Color("e8e1d8"), 0.8, "frame")
	for i in 4:
		var p := P[i]
		var qq := P[(i + 1) % 4]
		var L := p.distance_to(qq)
		var u := (qq - p) / L
		var nrm := Vector2(u.y, -u.x)
		if nrm.dot(center - (p + qq) / 2.0) > 0:
			nrm = -nrm
		var rot := atan2(-(qq.y - p.y), qq.x - p.x)
		var nwin := int((L - 2.0) / 3.1)
		for k in nwin:
			var t := (L - (nwin - 1) * 3.1) / 2.0 + k * 3.1
			var door := false
			for dr in V["doors"]:
				if int(dr[0]) == i and t > float(dr[0 + 1]) - 1.0 and t < float(dr[2]) + 1.0:
					door = true
			for fy in [1.1, 4.0]:
				if door and fy < 2.0:
					continue
				var pos := p + u * t + nrm * 0.27
				_box(null, Vector3(pos.x, y0 + fy + 0.95, pos.y), Vector3(1.25, 2.0, 0.08), frame, false, rot)
				var gp := pos + nrm * 0.02
				_box(null, Vector3(gp.x, y0 + fy + 0.95, gp.y), Vector3(1.0, 1.75, 0.06), win, false, rot)
				var sp := pos + nrm * 0.1
				_box(null, Vector3(sp.x, y0 + fy - 0.05, sp.y), Vector3(1.4, 0.1, 0.24), frame, false, rot)
	for sgn in [-0.28, 0.28]:
		var cpos: Vector2 = center + (r2 - r1) * float(sgn)
		_box(null, Vector3(cpos.x, y0 + ridge + 0.6, cpos.y), Vector3(0.9, 2.4, 0.9), mat(C_WHITE, 0.9, "white"), false)
	var vr := {"id": "villa", "name": "The Old Villa", "poly": P, "center": Vector3(center.x, y0, center.y), "kind": "villa"}
	rooms.push_front(vr)
	room_by_id["villa"] = vr
	walls_by_room["villa"] = []
	var cy := y0 + 3.3
	_ceiling_lamps(P, PackedFloat32Array([cy, cy, cy, cy]))

# ---------------------------------------------------------------- outbuildings (offices, workshops)
func _solids() -> void:
	var s := _new_st()
	var top := _new_st()
	for so in site["solids"]:
		var poly := PackedVector2Array()
		for p in so["poly"]:
			poly.append(v2(p))
		var y0: float = so["y0"]
		var h: float = so["h"]
		var c := Vector2.ZERO
		for p in poly:
			c += p
		c /= poly.size()
		for i in poly.size():
			var a := poly[i]
			var b := poly[(i + 1) % poly.size()]
			var n := Vector2(b.y - a.y, -(b.x - a.x)).normalized()
			if n.dot(c - (a + b) / 2.0) < 0:
				n = -n
			_slab(s, a, b, y0 - 1.5, y0 - 1.5, y0 + h, y0 + h, n, 0.3, true)
		var ys := PackedFloat32Array()
		ys.resize(poly.size())
		ys.fill(y0 + h)
		_cap(top, poly, ys, 1.0)
	_commit(s, mat(C_WHITE, 0.9, "white"))
	_commit(top, mat(Color("ece6de"), 0.9, "roof"))

# ---------------------------------------------------------------- the Calder terrace
func _terrace() -> void:
	var poly := PackedVector2Array()
	for p in site["calder"]["poly"]:
		poly.append(v2(p))
	var ys := PackedFloat32Array([calder_level, calder_level, calder_level, calder_level])
	var st := _new_st()
	_cap(st, poly, ys, 1.0, 0.06)
	var pave := StandardMaterial3D.new()
	pave.albedo_color = C_STONE
	pave.roughness = 0.9
	_commit(st, pave, false)

# ---------------------------------------------------------------- trees: every crown from the laser scan, with real dappled shade
func _leaf_texture() -> ImageTexture:
	var img := Image.create_empty(256, 256, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var greens := [Color("5f8a38"), Color("78a043"), Color("9bbf4e"), Color("c8d25a"), Color("4c7434")]
	for i in 120:
		var cx := rng.randf_range(18, 238)
		var cy := rng.randf_range(18, 238)
		var rx := rng.randf_range(9, 17)
		var ry := rx * rng.randf_range(0.45, 0.6)
		var a := rng.randf_range(0, PI)
		var col: Color = greens[rng.randi_range(0, greens.size() - 1)]
		var ca := cos(a)
		var sa := sin(a)
		for y in range(int(cy - rx), int(cy + rx)):
			for x in range(int(cx - rx), int(cx + rx)):
				if x < 0 or y < 0 or x > 255 or y > 255:
					continue
				var dx := x - cx
				var dy := y - cy
				var u := (dx * ca + dy * sa) / rx
				var w := (-dx * sa + dy * ca) / ry
				if u * u + w * w < 1.0:
					img.set_pixel(x, y, col.lightened((1.0 - u) * 0.06))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _crown_mesh(seed_v: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var st := _new_st()
	for c in 90:
		var dir := Vector3(r.randf_range(-1, 1), r.randf_range(-0.55, 1), r.randf_range(-1, 1)).normalized()
		var pos := Vector3(dir.x, dir.y * 0.7, dir.z) * r.randf_range(0.35, 1.0)
		var nrm := Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)).normalized()
		var t1 := nrm.cross(Vector3.UP if absf(nrm.y) < 0.9 else Vector3.RIGHT).normalized()
		var t2 := nrm.cross(t1)
		var s := r.randf_range(0.26, 0.4)
		var top_k := clampf(pos.y + 0.5, 0.0, 1.0)
		var col := Color(0.72, 0.78, 0.68).lerp(Color(1.08, 1.05, 0.9), top_k)
		var corners := [pos - t1 * s - t2 * s, pos + t1 * s - t2 * s, pos + t1 * s + t2 * s, pos - t1 * s + t2 * s]
		var uvs := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_color(col)
			st.set_normal((corners[k] as Vector3).normalized())
			st.set_uv(uvs[k])
			st.add_vertex(corners[k])
	return st.commit()

## For a tree near a building: [new trunk position, narrower crown radius], or [] if it's in open park.
## The trunk stays 1.8 m clear of every footprint (so doorways stay open) and the crown stops
## short of walls and roof overhangs.
func _tree_fit(p: Vector2, cr: float) -> Array:
	var best := 1e9
	var best_q := p
	var inside := false
	var polys: Array = closed_polys.duplicate()
	for f in walkable_footprints_cache:
		polys.append(f[0])
	for so in site["solids"]:
		var sp := PackedVector2Array()
		for q in so["poly"]:
			sp.append(v2(q))
		polys.append(sp)
	for poly: PackedVector2Array in polys:
		if Geometry2D.is_point_in_polygon(p, poly):
			inside = true
		for k in poly.size():
			var q := Geometry2D.get_closest_point_to_segment(p, poly[k], poly[(k + 1) % poly.size()])
			var d := q.distance_to(p)
			if d < best:
				best = d
				best_q = q
	var reach := cr * 1.4 + 1.0
	if best > reach and not inside:
		return []
	var out := p
	var dist := best
	if inside or best < 1.8:
		var away := (p - best_q).normalized() if best > 0.01 else Vector2.RIGHT
		if inside:
			away = -away
		out = best_q + away * 1.8
		dist = 1.8
	return [out, clampf((dist - 0.9) / 1.4, 0.7, cr)]

func _trees() -> void:
	var leaf := StandardMaterial3D.new()
	leaf.albedo_texture = _leaf_texture()
	leaf.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	leaf.alpha_scissor_threshold = 0.5
	leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaf.vertex_color_use_as_albedo = true
	leaf.roughness = 0.9
	leaf.backlight_enabled = true
	leaf.backlight = Color(0.35, 0.45, 0.15)
	var crowns: Array[ArrayMesh] = [_crown_mesh(1), _crown_mesh(2), _crown_mesh(3)]
	var lists: Array = [[], [], []]
	var trunks: Array = []
	for t in site["trees"]:
		var x: float = t[0]
		var z: float = t[2]
		var y: float = ground_y(x, z) if t[1] == null else float(t[1])
		var th: float = t[3]
		var r: float = t[4]
		var cr := maxf(r, 2.2)
		var crh := cr
		var crown_y := y + th - cr * 0.55
		var spin := rng.randf() * TAU
		var fit := _tree_fit(Vector2(x, z), cr)
		if not fit.is_empty():
			x = fit[0].x
			z = fit[0].y
			y = ground_y(x, z)
			crh = fit[1]
			# keep the lowest leaves above head and camera height near the buildings
			crown_y = maxf(y + th - cr * 0.55, y + 2.9 + cr * 0.8 * 0.95)
		var tr := Transform3D(Basis(Vector3.UP, spin).scaled(Vector3(crh, cr * 0.8, crh)), Vector3(x, crown_y, z))
		lists[rng.randi_range(0, 2)].append(tr)
		var trunk_h := maxf(1.5, th - cr * 0.9)
		trunks.append(Transform3D(Basis().scaled(Vector3(0.18 + cr * 0.025, trunk_h, 0.18 + cr * 0.025)), Vector3(x, y + trunk_h / 2.0, z)))
		if absf(x) < 160 and z > -170 and z < 220:
			var cs := CollisionShape3D.new()
			var cy := CylinderShape3D.new()
			cy.radius = 0.35
			cy.height = 3.0
			cs.shape = cy
			cs.position = Vector3(x, y + 1.0, z)
			body.add_child(cs)
	for k in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = crowns[k]
		mm.instance_count = lists[k].size()
		for i in lists[k].size():
			mm.set_instance_transform(i, lists[k][i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = leaf
		add_child(mmi)
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.6
	cyl.bottom_radius = 1.0
	cyl.height = 1.0
	cyl.radial_segments = 8
	var tm := MultiMesh.new()
	tm.transform_format = MultiMesh.TRANSFORM_3D
	tm.mesh = cyl
	tm.instance_count = trunks.size()
	for i in trunks.size():
		tm.set_instance_transform(i, trunks[i])
	var tmi := MultiMeshInstance3D.new()
	tmi.multimesh = tm
	tmi.material_override = mat(Color("6a5646"), 0.95, "bark")
	add_child(tmi)

func _bounds() -> void:
	for spec in [[Vector3(150, 10, 30), Vector3(1, 60, 500)], [Vector3(-185, 10, 30), Vector3(1, 60, 500)], [Vector3(0, 10, -215), Vector3(400, 60, 1)], [Vector3(0, 10, 265), Vector3(400, 60, 1)]]:
		var wall := _box(null, spec[0], spec[1], mat(Color.WHITE), true)
		wall.visible = false

# ---------------------------------------------------------------- paths for visitors
func bake_navigation() -> void:
	nav_map = get_world_3d().navigation_map
	NavigationServer3D.map_set_cell_size(nav_map, 0.2)
	NavigationServer3D.map_set_cell_height(nav_map, 0.2)
	var nm := NavigationMesh.new()
	nm.cell_size = 0.2
	nm.cell_height = 0.2
	nm.agent_radius = 0.4  # 0.28 m capsules, with room to spare at door posts
	nm.agent_height = 1.7
	nm.agent_max_climb = 0.45
	nm.agent_max_slope = 42.0
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	nm.filter_baking_aabb = AABB(Vector3(-110, -3, -75), Vector3(225, 40, 230))
	var src := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, src, self)
	NavigationServer3D.bake_from_source_geometry_data_async(nm, src, _on_baked.bind(nm))

func _on_baked(nm: NavigationMesh) -> void:
	var region := NavigationRegion3D.new()
	region.navigation_mesh = nm
	add_child(region)
	is_nav_ready = true
	nav_ready.emit()

func nav_path(from_pos: Vector3, to_pos: Vector3) -> PackedVector3Array:
	if not is_nav_ready:
		return PackedVector3Array()
	# the park makes a large mesh: let the search cover all of it, or long walks stop part-way
	var q := NavigationPathQueryParameters3D.new()
	q.map = nav_map
	q.start_position = from_pos
	q.target_position = to_pos
	q.path_search_max_polygons = 0
	var r := NavigationPathQueryResult3D.new()
	NavigationServer3D.query_path(q, r)
	return r.path
