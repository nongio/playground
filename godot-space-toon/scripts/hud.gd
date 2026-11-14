## Screen UI: controls strip, sticky-note task list, cash tag and subtitles.
class_name Hud
extends CanvasLayer

const NAVY := Color("24124a")
const NEON := Color("59f0d0")
const NOTE := Color("141a2e")
const INK := Color("b8fbe8")

var task_labels: Array[Label] = []
var money := 0
var money_label: Label
var sub_name: Label
var sub_line: Label
var style_label: Label
var lines := [
	["B0LT", "Scanners say this rock is 40% crystal, 60% suspicious."],
	["B0LT", "Remember: low gravity. Hop responsibly."],
	["B0LT", "I'm not scared. My eye just does that."],
]
var line_i := 0
var tasks := ["Collect fuel crystals (0/6)", "Switch on the beacon", "Board the rocket"]

func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_controls(root)
	_note(root)
	_subtitle(root)
	say(lines[0][0], lines[0][1])
	var timer := Timer.new()
	timer.wait_time = 6.0
	timer.autostart = true
	timer.timeout.connect(_next_line)
	add_child(timer)

func _box(color: Color, border := Color(0, 0, 0, 0), radius := 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(10)
	if border.a > 0:
		s.set_border_width_all(2)
		s.border_color = border
	return s

func _controls(root: Control) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _box(NAVY, NEON, 6))
	p.position = Vector2(14, 12)
	root.add_child(p)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	p.add_child(hb)
	for c in [["WASD", "Move"], ["SPACE", "Hop"], ["J / K", "Punch / Kick"], ["WHEEL", "Zoom"], ["1 / 2", "Scene"], ["TAB", "Style"]]:
		var vb := VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_child(vb)
		var key := Label.new()
		key.text = c[0]
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key.add_theme_font_size_override("font_size", 11)
		key.add_theme_color_override("font_color", NAVY)
		var ks := _box(NEON, Color(0, 0, 0, 0), 3)
		ks.set_content_margin_all(2)
		ks.content_margin_left = 6
		ks.content_margin_right = 6
		key.add_theme_stylebox_override("normal", ks)
		vb.add_child(key)
		var act := Label.new()
		act.text = c[1]
		act.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		act.add_theme_font_size_override("font_size", 15)
		act.add_theme_color_override("font_color", Color("e8eef4"))
		vb.add_child(act)
		if c[0] == "TAB":
			style_label = act

func _note(root: Control) -> void:
	var holder := Control.new()
	holder.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	holder.position = Vector2(-300, 14)
	root.add_child(holder)

	var tag := PanelContainer.new()
	var ts := _box(Color("ffd84a"), Color("2a1a00"), 3)
	ts.set_content_margin_all(4)
	ts.content_margin_left = 10
	ts.content_margin_right = 10
	tag.add_theme_stylebox_override("panel", ts)
	tag.position = Vector2(-150, 4)
	tag.rotation = deg_to_rad(-3)
	holder.add_child(tag)
	money_label = Label.new()
	money_label.add_theme_color_override("font_color", Color("2a1a00"))
	money_label.add_theme_font_size_override("font_size", 18)
	tag.add_child(money_label)
	add_money(0)

	var note := PanelContainer.new()
	var ns := _box(NOTE, NEON, 6)
	ns.shadow_color = Color(0, 0, 0, 0.25)
	ns.shadow_size = 4
	ns.shadow_offset = Vector2(3, 4)
	ns.set_content_margin_all(14)
	note.add_theme_stylebox_override("panel", ns)
	note.custom_minimum_size = Vector2(270, 0)
	note.rotation = 0.0
	holder.add_child(note)
	var vb := VBoxContainer.new()
	note.add_child(vb)
	for t in tasks:
		var l := Label.new()
		l.text = "•  " + t
		l.add_theme_color_override("font_color", INK)
		l.add_theme_font_size_override("font_size", 16)
		vb.add_child(l)
		task_labels.append(l)

func _subtitle(root: Control) -> void:
	var p := PanelContainer.new()
	var s := _box(Color(0.08, 0.05, 0.16, 0.85), NEON, 6)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", s)
	p.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.position.y -= 18
	root.add_child(p)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	p.add_child(hb)
	sub_name = Label.new()
	sub_name.add_theme_font_size_override("font_size", 16)
	sub_name.add_theme_color_override("font_color", Color("ffd84a"))
	hb.add_child(sub_name)
	sub_line = Label.new()
	sub_line.add_theme_font_size_override("font_size", 16)
	sub_line.add_theme_color_override("font_color", Color("e9e4d8"))
	hb.add_child(sub_line)

func say(who: String, text: String) -> void:
	sub_name.text = who
	sub_line.text = text

func _next_line() -> void:
	line_i = (line_i + 1) % lines.size()
	say(lines[line_i][0], lines[line_i][1])

func set_task_text(i: int, t: String) -> void:
	task_labels[i].text = "•  " + t

func complete(i: int, reward: int) -> void:
	var l := task_labels[i]
	l.text = "✓  " + l.text.substr(3)
	l.add_theme_color_override("font_color", Color(INK, 0.45))
	add_money(reward)

func add_money(n: int) -> void:
	money += n
	money_label.text = "CR %d" % money

func set_style_name(n: String) -> void:
	if style_label:
		style_label.text = n
