## Level 2: a station hangar. Painted walls and floor (background art) with
## two lined, glossy fighter "cels" parked in front of an open bay door.
extends ToonScene

const C_FLOOR := Color("4d5a68")
const C_FLOOR_LINE := Color("c9d3dc")
const C_WALL := Color("55626f")
const C_PANEL := Color("617080")
const C_TRIM := Color("3a434e")
const C_RUST := Color("7a5a4a")
const C_HAZARD := Color("e8b33a")
const C_WHITE := Color("eef1f6")
const C_ORANGE := Color("f2a03a")
const C_DARK := Color("23262c")

var chief: Character
var talked := false
var boarded := false
var jets: Array[Node3D] = []
var canopy_hinge: Node3D
var nag := 0.0

func _build() -> void:
	zoom = 17.0 if zoom == 16.0 else zoom
	cam_offset = Vector3(-0.5, 1.8, -2.5)
	if start == Vector2.ZERO:
		start = Vector2(1.5, 6.0)
	make_environment(Color("10142a"), Vector3(-52, 28, 0), Color("fff6ea"))
	Mat.painted = true
	_build_room()
	_build_props()
	_build_sky()
	Mat.painted = false
	jets.append(_jet(Vector3(-2.5, 0, 1.5), deg_to_rad(12), Color("2f7fd8"), C_WHITE, C_ORANGE, Color("ff6fb8")))
	jets.append(_jet(Vector3(5.5, 0, -4.5), deg_to_rad(-8), Color("d9343a"), Color("f1e7da"), Color("f2b632"), Color("ffc04a")))
	jets[0].scale = Vector3.ONE * 0.72
	jets[1].scale = Vector3.ONE * 0.66
	_build_crew()
	var kai := Character.new()   # the player: wild dark hair, white suit, blue padded vest
	kai.height = 3.15
	kai.idle = Character.Idle.FIGHT
	player.body = kai
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pose="):   # debug: freeze an attack for screenshots
			kai.attack(a.trim_prefix("--pose="))
			kai.hold_attack = true
	player.rotation.y = deg_to_rad(40)
	if "--walk" in OS.get_cmdline_user_args():
		player.forced_input = Vector2(-1, 0)
	if "--talked" in OS.get_cmdline_user_args():
		talked = true   # debug: skip straight to boarding
	player.bounds = Rect2(-12.8, -8.8, 26.0, 21.5)
	player.obstacles = []
	for j in jets:
		var fwd := Vector2(cos(-j.rotation.y), sin(-j.rotation.y))  # local +x in xz
		for k in [-2.8, 0.0, 2.8]:
			player.obstacles.append([Vector2(j.position.x, j.position.z) + fwd * k * j.scale.x, 1.5 * j.scale.x])
	player.obstacles.append([Vector2(chief.position.x, chief.position.z), 0.7])
	add_child(player)
	player.position = Vector3(start.x, 0, start.y)
	hud = Hud.new()
	hud.tasks = ["Report to Chief Okada", "Board the blue fighter"]
	hud.lines = [
		["OKADA", "She's fuelled, polished, and the canopy only sticks a little."],
		["MECHANIC", "Who left a wrench in the intake? ...Oh. Me."],
		["OKADA", "Bay door's open. Mind the vacuum, it's very rude."],
	]

func follow_amount() -> float:
	return 0.35

# ---------------------------------------------------------------- room

func _build_room() -> void:
	# floor + painted markings
	Mat.box(self, Vector3(28.6, 0.4, 25.0), Vector3(0, -0.2, 1.8), C_FLOOR)
	Mat.box(self, Vector3(28.6, 1.6, 25.0), Vector3(0, -1.2, 1.8), C_TRIM)   # deck slab edge
	for j in [[Vector3(-2.5, 0.01, 1.5), 4.6], [Vector3(5.5, 0.01, -4.5), 4.2]]:
		var ring := Mat.torus(self, j[1], j[1] + 0.18, j[0], C_FLOOR_LINE)
		ring.scale.y = 0.05
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 8:
		var s := Mat.box(self, Vector3(0.12, 0.02, 2.2), Vector3(-11.0 + i * 0.0, 0.01, -6.0 + i * 2.6), C_FLOOR_LINE)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# hazard stripes along the bay door threshold
	for i in 20:
		var h := Mat.box(self, Vector3(0.5, 0.02, 0.6), Vector3(-0.75 + i * 0.5, 0.01, -9.4), C_HAZARD if i % 2 == 0 else C_DARK)
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# back wall with the bay door opening (x -1..9, y 0..7.5)
	_wall_x(-14.0, -1.0, 0.0, 10.0)
	_wall_x(9.0, 14.0, 0.0, 10.0)
	_wall_x(-1.0, 9.0, 7.5, 10.0)
	# left wall
	Mat.box(self, Vector3(0.6, 10, 24), Vector3(-14.3, 5.0, 1.0), C_WALL)
	for i in 6:
		var z := -8.0 + i * 3.8
		Mat.box(self, Vector3(0.2, 3.8, 3.4), Vector3(-13.9, 3.0, z), C_PANEL)
		Mat.box(self, Vector3(0.25, 0.3, 3.6), Vector3(-13.9, 6.5, z), C_TRIM)
		var lamp := Mat.box(self, Vector3(0.15, 0.25, 1.6), Vector3(-13.85, 8.2, z), Color("fff1c8"), {"emission_color": Color("d8c48a")})
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# giant toothed rings framing the bay door
	var ring_c := Vector3(4.0, 3.75, -9.6)
	for r in [[5.7, 6.5, C_RUST], [6.5, 7.0, C_TRIM]]:
		var rg := Mat.torus(self, r[0], r[1], ring_c, r[2])
		rg.rotation.x = PI * 0.5
		rg.scale.y = 0.9
	for i in 22:
		var a := TAU * i / 22.0
		var tooth := Mat.box(self, Vector3(0.8, 0.9, 0.9), ring_c + Vector3(cos(a), sin(a), 0) * 7.2, C_TRIM)
		tooth.rotation.z = a
	# outside: launch deck sticking out into space
	Mat.box(self, Vector3(10, 0.5, 9), Vector3(4.0, -0.25, -14.5), C_TRIM)
	for i in 4:
		var l := Mat.box(self, Vector3(0.15, 0.03, 8.0), Vector3(1.5 + i * 1.7, 0.01, -14.5), Color("7fc8ff"), {"emission_color": Color("3a7fb8")})
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _wall_x(x0: float, x1: float, y0: float, y1: float) -> void:
	var w := x1 - x0
	var h := y1 - y0
	Mat.box(self, Vector3(w, h, 0.6), Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, -10.3), C_WALL)
	# panel grid
	var cols := int(max(1.0, round(w / 2.6)))
	var rows := int(max(1.0, round(h / 3.0)))
	for c in cols:
		for r in rows:
			var pw := w / cols
			var ph := h / rows
			Mat.box(self, Vector3(pw - 0.25, ph - 0.25, 0.1),
				Vector3(x0 + pw * (c + 0.5), y0 + ph * (r + 0.5), -9.97), C_PANEL if (c + r) % 3 else C_PANEL.darkened(0.08))

func _build_props() -> void:
	# crates and a fuel cart along the left wall
	for c in [[Vector3(-12.2, 0.6, -7.5), 1.2, 0.1], [Vector3(-12.0, 0.6, -6.1), 1.2, -0.2], [Vector3(-12.1, 1.8, -6.8), 1.1, 0.3],
			[Vector3(-11.8, 0.5, 8.5), 1.0, 0.4]]:
		var cr := Mat.box(self, Vector3.ONE * c[1], c[0], Color("8a7a5a"))
		cr.rotation.y = c[2]
		Mat.box(cr, Vector3(1.04, 0.15, 1.04), Vector3(0, 0.3, 0), Color("6a5a3e"))
	var cart := Node3D.new()
	cart.position = Vector3(-9.0, 0, 5.5)
	cart.rotation.y = 0.5
	add_child(cart)
	Mat.box(cart, Vector3(2.4, 0.5, 1.2), Vector3(0, 0.55, 0), C_HAZARD)
	Mat.cyl(cart, 0.45, 1.8, Vector3(-0.2, 1.25, 0), Color("c8ccd2"), 16).rotation.z = PI * 0.5
	for x in [-0.8, 0.8]:
		for z in [-0.6, 0.6]:
			Mat.cyl(cart, 0.25, 0.15, Vector3(x, 0.25, z), C_DARK, 12).rotation.x = PI * 0.5
	# control console with glowing screens by the door
	var con := Node3D.new()
	con.position = Vector3(11.0, 0, -8.7)
	add_child(con)
	Mat.box(con, Vector3(3.0, 1.1, 1.0), Vector3(0, 0.55, 0), C_TRIM)
	var top := Mat.box(con, Vector3(3.0, 0.15, 1.2), Vector3(0, 1.2, 0.1), C_PANEL)
	top.rotation.x = 0.4
	for i in 3:
		Mat.box(con, Vector3(0.8, 0.5, 0.06), Vector3(-1.0 + i, 1.7, -0.3), Color("7fe0c8"), {"emission_color": Color("2a9a88")})
	# tool chest
	Mat.box(self, Vector3(1.4, 1.2, 0.8), Vector3(-6.0, 0.6, -9.3), Color("c0453a"))
	Mat.box(self, Vector3(1.42, 0.06, 0.82), Vector3(-6.0, 0.8, -9.3), C_TRIM)

func _build_sky() -> void:
	# A planet behind the bay door. With an ortho camera, anything further along
	# the view direction stays lined up with the door no matter how the camera pans.
	var view_dir := Vector3(-1, -1, -1).normalized()
	var sky := Node3D.new()
	sky.position = Vector3(4.0, 3.0, -10.0) + view_dir * 42.0
	add_child(sky)
	var planet := Mat.sphere(sky, 6.5, Vector3.ZERO, Color("5aa0d8"), {"shadow_tone": Color("4a4a90")}, 48, 24)
	planet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in [[Vector3(0, 1.5, 0), 0.22], [Vector3(0, -2.2, 0), 0.16]]:
		var cloud := Mat.sphere(sky, 6.56, c[0] * 0.0, Color("eaf2ff"), {"shadow_tone": Color("8a8ac0")}, 48, 24)
		cloud.scale = Vector3(1, c[1], 1)
		cloud.position = c[0]
		cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ---------------------------------------------------------------- cels

func _jet(pos: Vector3, yaw: float, main: Color, trim: Color, accent: Color, glass: Color) -> Node3D:
	var j := Starfighter.new()
	j.main = main
	j.trim = trim
	j.accent = accent
	j.glass = glass
	j.position = pos
	j.rotation.y = yaw
	add_child(j)
	j.set_meta("hinge", j.hinge)
	return j

func _build_crew() -> void:
	# Chief Okada: heavyweight bruiser, shaved head and beard, sleeveless coat
	chief = Character.new()
	chief.height = 3.4
	chief.bulk = 1.4
	chief.hair_style = Character.Hair.BALD_BEARD
	chief.idle = Character.Idle.ARMS_CROSSED
	chief.bare_arms = true
	chief.long_coat = true
	chief.hair = Color("3a3238")
	chief.skin = Color("b07a58")
	chief.suit = Color("3a3f52")
	chief.vest = Color("23293f")
	chief.vest_pad = Color("c46a2a")
	chief.collar = Color("e88a3a")
	chief.gloves = Color("5a4030")
	chief.boots = Color("1c1e26")
	add_child(chief)
	chief.position = Vector3(4.2, 0, 3.0)
	chief.rotation.y = deg_to_rad(35)
	# Ren: ace pilot, long blonde hair, red bodysuit with white armour panels
	var ren := Character.new()
	ren.female = true
	ren.height = 2.95
	ren.hair_style = Character.Hair.LONG
	ren.idle = Character.Idle.HAND_ON_HIP
	ren.hair = Color("f2c85a")
	ren.eye_color = Color("2a6aa8")
	ren.suit = Color("c8283c")
	ren.vest = Color("f2eee6")
	ren.vest_pad = Color("c8283c")
	ren.collar = Color("1c2030")
	ren.gloves = Color("f2eee6")
	ren.boots = Color("f2eee6")
	add_child(ren)
	ren.position = Vector3(2.7, 0, 3.3)
	ren.rotation.y = deg_to_rad(15)
	# Pip: kid mechanic, red spiky hair, green overalls
	var pip := Character.new()
	pip.height = 2.3
	pip.hair_style = Character.Hair.SPIKY
	pip.hair = Color("d2402e")
	pip.suit = Color("6e9a62")
	pip.vest = Color("e8b33a")
	pip.vest_pad = Color("6e9a62")
	pip.collar = Color("e8e2cc")
	pip.gloves = Color("3a3a3a")
	pip.boots = Color("5a4a3a")
	add_child(pip)
	pip.position = Vector3(5.3, 0, 4.6)
	pip.rotation.y = deg_to_rad(70)

# ---------------------------------------------------------------- logic

func _tick(delta: float) -> void:
	nag -= delta
	var pp := Vector2(player.position.x, player.position.z)
	if not talked and pp.distance_to(Vector2(chief.position.x, chief.position.z)) < 1.9:
		talked = true
		hud.complete(0, 20)
		hud.say("OKADA", "There you are. Blue bird's yours today. Don't scratch her.")
		var look := player.position - chief.position
		create_tween().tween_property(chief, "rotation:y", atan2(look.x, look.z), 0.4)
	var j := jets[0]
	var side := j.position + j.global_basis.z * 2.2 + j.global_basis.x * 0.8
	if not boarded and pp.distance_to(Vector2(side.x, side.z)) < 1.8:
		if not talked:
			if nag <= 0.0:
				nag = 5.0
				hud.say("OKADA", "Oi! Report in before you climb into my aircraft.")
		else:
			_board(j)

func _board(j: Node3D) -> void:
	boarded = true
	hud.complete(1, 50)
	hud.say("OKADA", "Canopy's up. Go on, she won't bite. Much.")
	var hinge: Node3D = j.get_meta("hinge")
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(hinge, "rotation:z", 1.1, 0.9)
	tw.tween_callback(func(): player.visible = false; player.frozen = true)
