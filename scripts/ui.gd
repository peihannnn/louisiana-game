extends CanvasLayer
## Screens on top of the game: objective, interaction prompt, dialogue, camera viewfinder, photos, toasts.

signal dialog_closed

const PAPER := Color("fbf5ee")
const INK := Color("1f2430")
const RED := Color("c8462c")

var objective_title: Label
var objective_text: Label
var prompt_panel: PanelContainer
var prompt_label: Label
var dialog: PanelContainer
var dialog_name: Label
var dialog_text: Label
var dialog_choices: HBoxContainer
var viewfinder: Control
var album: HBoxContainer
var toast_label: Label
var toast_left := 0.0
var fade: ColorRect
var end_card: PanelContainer
var hint: HBoxContainer
var serif: SystemFont
var choice_callbacks: Array = []
var minimap: Control
var map_big := false
var map_polys: Array = []          # [PackedVector2Array, Color]
var map_player := Vector3.ZERO
var map_yaw := 0.0
var map_goal = null                # Vector3 or null
var place_label: Label
const MAP_LO := Vector2(-100, -66)
const MAP_SIZE := 216.0

func _box(bg: Color, radius: int = 6, pad: int = 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.8
	s.content_margin_bottom = pad * 0.8
	s.shadow_color = Color(0.08, 0.1, 0.2, 0.25)
	s.shadow_size = 10
	return s

func _label(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", serif)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l

## A small keyboard key followed by what it does.
func _key_hint(keys: Array, what: String) -> void:
	var group := HBoxContainer.new()
	group.add_theme_constant_override("separation", 3)
	hint.add_child(group)
	for k: String in keys:
		var cap := PanelContainer.new()
		var style := _box(Color(0.16, 0.13, 0.12, 0.55), 5, 7)
		style.set_border_width_all(1)
		style.border_color = Color(1, 1, 1, 0.55)
		style.shadow_size = 0
		cap.add_theme_stylebox_override("panel", style)
		var letter := _label(k, 13, Color.WHITE)
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap.add_child(letter)
		group.add_child(cap)
	var text := _label(" " + what, 14, Color.WHITE)
	text.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	group.add_child(text)

func _ready() -> void:
	serif = SystemFont.new()
	serif.font_names = PackedStringArray(["Palatino", "Georgia", "Times New Roman", "serif"])
	# objective, top left
	var obj := PanelContainer.new()
	obj.add_theme_stylebox_override("panel", _box(Color(0.98, 0.96, 0.93, 0.92)))
	obj.position = Vector2(20, 18)
	obj.custom_minimum_size = Vector2(340, 0)
	add_child(obj)
	var ov := VBoxContainer.new()
	obj.add_child(ov)
	objective_title = _label("Louisiana · The Calder terrace", 13, Color("7a6b5d"))
	ov.add_child(objective_title)
	objective_text = _label("", 18, INK)
	objective_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_text.custom_minimum_size = Vector2(320, 0)
	ov.add_child(objective_text)


	# controls hint, top right
	hint = HBoxContainer.new()
	hint.add_theme_constant_override("separation", 14)
	hint.alignment = BoxContainer.ALIGNMENT_END
	hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hint.position = Vector2(-640, 14)
	hint.size = Vector2(620, 28)
	_key_hint(["W", "A", "S", "D"], "Move")
	_key_hint(["Shift"], "Run")
	_key_hint(["E"], "Interact")
	_key_hint(["F"], "Camera")
	_key_hint(["M"], "Map")
	_key_hint(["Esc"], "Mouse")
	add_child(hint)

	# photo album, under the hint
	album = HBoxContainer.new()
	album.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	album.position = Vector2(-300, 50)
	album.add_theme_constant_override("separation", 8)
	add_child(album)

	# interaction prompt, bottom centre
	prompt_panel = PanelContainer.new()
	prompt_panel.add_theme_stylebox_override("panel", _box(PAPER, 6, 12))
	prompt_label = _label("", 17, INK)
	prompt_panel.add_child(prompt_label)
	prompt_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_panel.visible = false
	add_child(prompt_panel)

	# dialogue
	dialog = PanelContainer.new()
	dialog.add_theme_stylebox_override("panel", _box(PAPER, 8, 22))
	dialog.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	dialog.custom_minimum_size = Vector2(760, 0)
	dialog.visible = false
	add_child(dialog)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	dialog.add_child(dv)
	dialog_name = _label("", 24, INK)
	dv.add_child(dialog_name)
	dialog_text = _label("", 18, Color("2b3040"))
	dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialog_text.custom_minimum_size = Vector2(716, 0)
	dv.add_child(dialog_text)
	dialog_choices = HBoxContainer.new()
	dialog_choices.add_theme_constant_override("separation", 10)
	dv.add_child(dialog_choices)

	# camera viewfinder
	viewfinder = Control.new()
	viewfinder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewfinder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewfinder.visible = false
	add_child(viewfinder)
	var frame := Panel.new()
	var fs := StyleBoxFlat.new()
	fs.bg_color = Color(0, 0, 0, 0)
	fs.border_color = Color(1, 1, 1, 0.85)
	fs.set_border_width_all(3)
	frame.add_theme_stylebox_override("panel", fs)
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.anchor_left = 0.18
	frame.anchor_right = 0.82
	frame.anchor_top = 0.16
	frame.anchor_bottom = 0.84
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewfinder.add_child(frame)
	var cross := _label("+", 34, Color(1, 1, 1, 0.9))
	cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cross.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	viewfinder.add_child(cross)
	var vt := _label("Camera · aim with the mouse · click or Space to take the photo · F to put it away", 15, Color.WHITE)
	vt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	vt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	vt.position.y -= 60
	vt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	viewfinder.add_child(vt)

	# where am I
	place_label = _label("", 15, Color(1, 1, 1, 0.95))
	place_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	place_label.add_theme_constant_override("shadow_offset_y", 1)
	place_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	place_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	place_label.position.y = 22
	add_child(place_label)

	# the museum map, bottom left (M makes it big)
	minimap = Control.new()
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap.draw.connect(_draw_map)
	add_child(minimap)

	# toast
	toast_label = _label("", 17, Color.WHITE)
	var tp := PanelContainer.new()
	tp.add_theme_stylebox_override("panel", _box(Color(0.12, 0.14, 0.19, 0.88), 6, 12))
	tp.add_child(toast_label)
	tp.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	tp.position.y = 90
	tp.name = "Toast"
	tp.modulate.a = 0
	add_child(tp)


	# fade and end card
	fade = ColorRect.new()
	fade.color = Color(1, 0.85, 0.6, 0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	end_card = PanelContainer.new()
	end_card.add_theme_stylebox_override("panel", _box(PAPER, 10, 30))
	end_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	end_card.visible = false
	add_child(end_card)

func _process(delta: float) -> void:
	var tp: Control = get_node("Toast")
	if toast_left > 0:
		toast_left -= delta
		tp.modulate.a = minf(1.0, tp.modulate.a + delta * 4)
	else:
		tp.modulate.a = maxf(0.0, tp.modulate.a - delta * 2)
	tp.position.x = (get_viewport().get_visible_rect().size.x - tp.size.x) / 2.0
	# keep bottom-centred panels centred as their content changes
	var vs := get_viewport().get_visible_rect().size
	prompt_panel.position = Vector2((vs.x - prompt_panel.size.x) / 2.0, vs.y - prompt_panel.size.y - 30)
	dialog.position = Vector2((vs.x - dialog.size.x) / 2.0, vs.y - dialog.size.y - 26)
	end_card.position = (vs - end_card.size) / 2.0
	var ms := 560.0 if map_big else 230.0
	minimap.size = Vector2(ms, ms)
	minimap.position = Vector2(20, vs.y - ms - 20) if not map_big else (vs - minimap.size) / 2.0
	minimap.queue_redraw()
	place_label.position.x = (vs.x - place_label.size.x) / 2.0

func set_objective(text: String) -> void:
	objective_text.text = text

func show_prompt(text: String) -> void:
	prompt_label.text = "E   " + text
	prompt_panel.visible = text != "" and not dialog.visible
	prompt_panel.reset_size()

func toast(text: String, secs: float = 3.0) -> void:
	toast_label.text = text
	(get_node("Toast") as Control).reset_size()
	toast_left = secs

func is_talking() -> bool:
	return dialog.visible

func say(who: String, text: String, choices: Array = []) -> void:
	## choices: Array of [label, Callable] pairs. With none, one "Continue" button.
	dialog_name.text = who
	dialog_text.text = text
	for c in dialog_choices.get_children():
		c.queue_free()
	choice_callbacks = []
	if choices.is_empty():
		choices = [["Continue", Callable()]]
	var i := 0
	for c in choices:
		var b := Button.new()
		b.text = "%d   %s" % [i + 1, c[0]]
		b.add_theme_font_size_override("font_size", 16)
		var st := _box(INK if i == 0 else Color("e9e1d6"), 4, 12)
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", _box(RED if i == 0 else Color("ddd2c4"), 4, 12))
		b.add_theme_stylebox_override("pressed", st)
		b.add_theme_stylebox_override("focus", st)
		b.add_theme_color_override("font_color", Color.WHITE if i == 0 else INK)
		b.add_theme_color_override("font_hover_color", Color.WHITE if i == 0 else INK)
		b.focus_mode = Control.FOCUS_NONE
		var idx := i
		b.pressed.connect(func(): choose(idx))
		dialog_choices.add_child(b)
		choice_callbacks.append(c[1])
		i += 1
	dialog.visible = true
	prompt_panel.visible = false
	dialog.reset_size()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func choose(i: int) -> void:
	if i < 0 or i >= choice_callbacks.size() or not dialog.visible:
		return
	var cb: Callable = choice_callbacks[i]
	dialog.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	dialog_closed.emit()
	if cb.is_valid():
		cb.call()

func add_photo(tex: Texture2D) -> void:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color.WHITE
	s.content_margin_left = 4
	s.content_margin_right = 4
	s.content_margin_top = 4
	s.content_margin_bottom = 12
	s.shadow_color = Color(0, 0, 0, 0.3)
	s.shadow_size = 6
	p.add_theme_stylebox_override("panel", s)
	var r := TextureRect.new()
	r.texture = tex
	r.custom_minimum_size = Vector2(84, 60)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	p.add_child(r)
	p.rotation = randf_range(-0.06, 0.06)
	album.add_child(p)
	album.position.x = -album.size.x - 30

func flash() -> void:
	fade.color = Color(1, 1, 1, 0.85)
	var tw := create_tween()
	tw.tween_property(fade, "color", Color(1, 1, 1, 0), 0.35)

func _close_end() -> void:
	end_card.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func show_end(title: String, text: String) -> void:
	for c in end_card.get_children():
		c.queue_free()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.custom_minimum_size = Vector2(520, 0)
	end_card.add_child(v)
	v.add_child(_label("Louisiana Museum of Modern Art", 13, Color("7a6b5d")))
	v.add_child(_label(title, 34, INK))
	var body := _label(text, 18, Color("2b3040"))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(body)
	var b := Button.new()
	b.text = "Keep wandering"
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_stylebox_override("normal", _box(INK, 4, 12))
	b.add_theme_stylebox_override("hover", _box(RED, 4, 12))
	b.add_theme_color_override("font_color", Color.WHITE)
	b.pressed.connect(_close_end)
	v.add_child(b)
	end_card.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

# ---------------------------------------------------------------- the map
func toggle_map() -> void:
	map_big = not map_big

func set_place(text: String) -> void:
	place_label.text = text
	place_label.reset_size()

func _m(p: Vector2) -> Vector2:
	return (p - MAP_LO) / MAP_SIZE * minimap.size.x

func _draw_map() -> void:
	var sz := minimap.size
	minimap.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.98, 0.96, 0.93, 0.9))
	# the Sound along the east edge
	minimap.draw_rect(Rect2(_m(Vector2(102, -66)), Vector2(sz.x - _m(Vector2(102, -66)).x, sz.y)), Color(0.72, 0.83, 0.92, 0.9))
	for item in map_polys:
		var pts := PackedVector2Array()
		for p in item[0]:
			pts.append(_m(p))
		if pts.size() >= 3:
			minimap.draw_colored_polygon(pts, item[1])
	if map_goal != null:
		var g: Vector3 = map_goal
		var gp := _m(Vector2(g.x, g.z))
		var pulse := 6.0 + 2.0 * sin(Time.get_ticks_msec() * 0.006)
		minimap.draw_circle(gp, pulse, Color(0.85, 0.27, 0.17, 0.9))
		minimap.draw_circle(gp, 2.5, Color.WHITE)
	var pp := _m(Vector2(map_player.x, map_player.z))
	var f := Vector2(-sin(map_yaw), -cos(map_yaw))
	var r := Vector2(f.y, -f.x)
	minimap.draw_colored_polygon(PackedVector2Array([pp + f * 9.0, pp - f * 5.0 + r * 5.5, pp - f * 2.0, pp - f * 5.0 - r * 5.5]), Color(0.12, 0.14, 0.19))
	minimap.draw_string(ThemeDB.fallback_font, Vector2(8, 16), "M  map", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.4, 0.37, 0.33))
