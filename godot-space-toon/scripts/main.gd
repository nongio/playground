## Builds the diorama in code: a floating alien planetoid in space, lit with
## hard cel shading and outlined by the ink post-process, seen through an
## isometric orthographic camera.
extends Node3D

const C_GROUND := Color("8fd6b4")
const C_GROUND_DARK := Color("6fbf9f")
const C_ROCK := Color("8c6fc4")
const C_ROCK_DARK := Color("6b52a3")
const C_CLIFF := Color("9a6aa8")
const C_CRYSTAL := Color("ff6fb5")
const C_HAB := Color("eef0f4")
const C_ORANGE := Color("ff7a2f")
const C_GLASS := Color("63c4e8")
const C_SHIP := Color("e84b3c")
const C_CREAM := Color("f6e6c4")
const C_STEM := Color("4aa36d")

var player := Player.new()
var robot := Robot.new()
var camera := Camera3D.new()
var cam_rig := Node3D.new()
var stars_mat: ShaderMaterial
var hud: Hud
var crystals: Array[Node3D] = []
var collected := 0
var beacon_on := false
var beacon_light: ShaderMaterial
var ship: Node3D
var flame: MeshInstance3D
var launched := false
var nag_cooldown := 0.0
var floaters: Array[Node3D] = []
var t := 0.0
var shot_path := ""
var shot_frames := 90
var frames := 0
var anime := false
var zoom := 16.0

func _ready() -> void:
	var start := Vector2(-1.0, 2.5)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--screenshot="):
			shot_path = a.trim_prefix("--screenshot=")
		elif a.begins_with("--pos="):
			var v := a.trim_prefix("--pos=").split_floats(",")
			start = Vector2(v[0], v[1])
		elif a.begins_with("--zoom="):
			zoom = float(a.trim_prefix("--zoom="))
		elif a == "--style=anime":
			anime = true
		elif a.begins_with("--frames="):
			shot_frames = int(a.trim_prefix("--frames="))
	_set_style(anime)
	_setup_environment()
	Mat.painted = true    # backdrop, ground and buildings are "background art"
	_setup_camera()
	_build_planetoid()
	_build_base()
	_build_plants()
	Mat.painted = false   # ship, crystals and characters are "cels"
	_build_ship()
	_build_crystals()
	add_child(player)
	player.position = Vector3(start.x, 0, start.y)
	player.camera = camera
	player.obstacles = [
		[Vector2(4.5, -4.0), 3.4], [Vector2(-0.5, -6.6), 2.2], [Vector2(-5.5, 1.5), 2.0],
		[Vector2(-7.0, -3.2), 0.8], [Vector2(6.0, 4.2), 0.9],
	]
	add_child(robot)
	robot.position = player.position + Vector3(2.2, 0, 0.8)
	robot.target = player
	cam_rig.position = _cam_target()
	camera.size = zoom
	hud = Hud.new()
	add_child(hud)
	_set_style(anime)

func _setup_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("140a2c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -62, 0)
	sun.light_color = Color("fff4e6")
	sun.shadow_enabled = true
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.0
	sun.shadow_blur = 0.3
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)

func _setup_camera() -> void:
	add_child(cam_rig)
	cam_rig.add_child(camera)
	# classic isometric: 45 deg yaw, ~35 deg pitch
	cam_rig.rotation_degrees = Vector3(-35.264, 45, 0)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 16.0
	camera.position = Vector3(0, 0, 40)
	camera.near = 1.0
	camera.far = 120.0
	camera.current = true

	# starfield backdrop, pinned to the camera
	var bg := MeshInstance3D.new()
	var bq := QuadMesh.new()
	bq.size = Vector2(60, 34)
	bg.mesh = bq
	stars_mat = ShaderMaterial.new()
	stars_mat.shader = preload("res://shaders/starfield.gdshader")
	bg.material_override = stars_mat
	bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bg.position = Vector3(0, 0, -110)
	camera.add_child(bg)

	# ringed planet + moon hanging in the backdrop (lit, so they get cel shading)
	var sky := Node3D.new()
	sky.position = Vector3(-12.5, -4.8, -60)
	camera.add_child(sky)
	var planet := Mat.sphere(sky, 2.6, Vector3.ZERO, Color("f2a65a"), {"shadow_tone": Color("a86a8c"), "highlight": 0.3, "highlight_size": 0.99}, 48, 24)
	planet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ring := Mat.torus(sky, 3.4, 4.8, Vector3.ZERO, Color("f6d9a0"), {"shadow_tone": Color("a77d9a")})
	ring.scale = Vector3(1, 0.05, 1)
	ring.rotation_degrees = Vector3(62, 0, -18)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var moon := Mat.sphere(camera, 0.9, Vector3(-10.5, 4.6, -50), Color("d6d2e8"), {"shadow_tone": Color("8a7fb0")})
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# fullscreen ink/film pass, split by stencil into cel and background pixels
	for sh in [preload("res://shaders/ink_post_cel.gdshader"), preload("res://shaders/ink_post_bg.gdshader")]:
		var quad := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(2, 2)
		quad.mesh = qm
		var pm := ShaderMaterial.new()
		pm.shader = sh
		quad.material_override = pm
		quad.extra_cull_margin = 16384.0
		quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		quad.position = Vector3(0, 0, -5)
		camera.add_child(quad)

func _set_style(a: bool) -> void:
	anime = a
	RenderingServer.global_shader_parameter_set("style_anime", 1.0 if a else 0.0)
	if hud:
		hud.set_style_name("80s anime cel" if a else "Cartoon")

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_TAB:
		_set_style(not anime)
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = max(5.0, zoom / 1.12)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = min(24.0, zoom * 1.12)

func _cam_target() -> Vector3:
	# zoomed out: keep the island framed; zoomed in: centre on the player
	var k: float = lerp(1.0, 0.7, clamp((zoom - 6.0) / 10.0, 0.0, 1.0))
	return Vector3(player.position.x * k, 1.0 * (1.0 - k) * 3.0, player.position.z * k)

func _process(delta: float) -> void:
	t += delta
	cam_rig.position = cam_rig.position.lerp(_cam_target(), 1.0 - exp(-delta * 3.0))
	camera.size = lerp(camera.size, zoom, 1.0 - exp(-delta * 8.0))
	# keep the backdrop filling the view at any zoom
	camera.get_child(0).scale = Vector3.ONE * camera.size / 16.0
	var vp := get_viewport().get_visible_rect().size
	stars_mat.set_shader_parameter("aspect", vp.x / vp.y)
	stars_mat.set_shader_parameter("scroll", Vector2(cam_rig.position.x - cam_rig.position.z, cam_rig.position.x + cam_rig.position.z) * 0.004)
	for f in floaters:
		var ph: float = f.get_meta("ph")
		f.position.y = f.get_meta("y0") + sin(t * 0.9 + ph) * 0.35
		f.rotation.y += delta * 0.2
	for c in crystals:
		if c.visible and not c.has_meta("taken"):
			c.rotation.y += delta * 0.8
	if beacon_light:
		var e := Color("401018")
		if beacon_on:
			e = Color("ff3355") if fmod(t, 1.0) < 0.5 else Color("5a1020")
		beacon_light.set_shader_parameter("emission_color", e)
	nag_cooldown -= delta
	_check_interactions()
	frames += 1
	if shot_path != "" and frames == shot_frames:
		get_viewport().get_texture().get_image().save_png(shot_path)
		get_tree().quit()

# ---------------------------------------------------------------- world

func _build_planetoid() -> void:
	# flat top + tapered rocky underside, low-poly on purpose
	Mat.cyl(self, 11.5, 0.6, Vector3(0, -0.3, 0), C_GROUND, 56)
	Mat.cyl(self, 11.5, 0.8, Vector3(0, -1.0, 0), C_CLIFF, 14, 11.6)
	var under := Mat.cyl(self, 3.0, 8.0, Vector3(0, -5.4, 0), C_CLIFF, 9, 11.5, {"shadow_tone": Color("6a4d8a")})
	under.rotation.y = 0.3
	Mat.cyl(self, 1.0, 3.0, Vector3(0.5, -10.8, 0.4), C_ROCK_DARK, 7, 3.0)
	# ground spots
	for s in [[Vector3(-3, 0, 6), 1.6], [Vector3(7.5, 0, -0.5), 1.2], [Vector3(-8, 0, 3.5), 0.9], [Vector3(2.0, 0, 7.5), 0.7]]:
		var d := Mat.cyl(self, s[1], 0.04, s[0] + Vector3(0, 0.02, 0), C_GROUND_DARK, 28)
		d.scale.z = 0.7
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# craters: a raised rim around a darker floor
	for c in [[Vector3(2.5, 0, 3.0), 1.7], [Vector3(-6.5, 0, 6.0), 1.1], [Vector3(7.2, 0, -5.8), 1.0]]:
		var rim := Mat.torus(self, c[1], c[1] + 0.5, c[0] + Vector3(0, 0.0, 0), C_GROUND)
		rim.scale.y = 0.6
		var floor_ := Mat.cyl(self, c[1] + 0.05, 0.05, c[0] + Vector3(0, 0.02, 0), C_GROUND_DARK.darkened(0.12), 28)
		floor_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# loose rocks drifting around the island
	for i in 9:
		var a := TAU * i / 9.0 + 0.4
		var r := 14.0 + (i % 3) * 1.6
		var rock := Mat.sphere(self, 0.6 + (i % 4) * 0.25, Vector3(cos(a) * r, -1.5 + (i % 3) * 1.2, sin(a) * r), C_ROCK if i % 2 else C_ROCK_DARK, {}, 6, 3)
		rock.scale = Vector3(1.2, 0.8, 1.0)
		rock.set_meta("ph", i * 1.7)
		rock.set_meta("y0", rock.position.y)
		floaters.append(rock)

func _build_base() -> void:
	# main habitat dome with an orange band, round door and porthole windows
	var hab := Node3D.new()
	hab.position = Vector3(4.5, 0, -4.0)
	add_child(hab)
	Mat.cyl(hab, 3.2, 0.5, Vector3(0, 0.25, 0), Color("b9c0cf"), 40)
	Mat.dome(hab, 3.0, Vector3(0, 0.5, 0), C_HAB, {"highlight": 0.35, "highlight_size": 0.99})
	var band := Mat.torus(hab, 2.95, 3.25, Vector3(0, 0.65, 0), C_ORANGE)
	band.scale.y = 0.8
	var door := Mat.cyl(hab, 0.75, 0.3, Vector3(0, 1.3, 2.75), Color("596274"), 24)
	door.rotation.x = PI * 0.5
	var door_in := Mat.cyl(door, 0.6, 0.1, Vector3(0, 0.15, 0), C_ORANGE, 24)
	for a in [-0.9, 0.9, 1.9]:
		var n := Vector3(sin(a) * 2.6, 1.5, cos(a) * 2.6).normalized()
		var w := Mat.cyl(hab, 0.42, 0.2, Vector3(0, 0.5, 0) + n * 2.98, C_HAB.darkened(0.1), 20)
		w.quaternion = Quaternion(Vector3.UP, n)
		Mat.cyl(w, 0.32, 0.06, Vector3(0, 0.1, 0), C_GLASS, 20, -1.0, {"highlight": 1.0, "highlight_size": 0.97})
	# satellite dish on top
	Mat.cyl(hab, 0.08, 0.6, Vector3(0.8, 3.6, -0.5), Color("596274"), 8)
	var dish := Mat.dome(hab, 0.7, Vector3(0.8, 4.0, -0.5), C_HAB)
	dish.rotation_degrees = Vector3(150, 30, 0)

	# little dome + connecting tube
	var pod := Node3D.new()
	pod.position = Vector3(-0.5, 0, -6.6)
	add_child(pod)
	Mat.dome(pod, 1.8, Vector3.ZERO, C_GLASS, {"highlight": 1.0, "highlight_size": 0.98, "shadow_tone": Color("5c66a8")})
	var bush := Mat.sphere(pod, 0.7, Vector3(0.2, 0.3, 0.3), C_STEM)
	bush.scale.y = 0.8
	var pt := Mat.torus(pod, 1.75, 2.0, Vector3(0, 0.05, 0), C_HAB)
	pt.scale.y = 0.6
	var tube := Mat.cyl(self, 0.45, 3.2, Vector3(2.0, 0.6, -5.3), C_HAB, 20)
	tube.rotation = Vector3(0, -atan2(1.3, 3.0), PI * 0.5)
	for i in 3:
		var ring := Mat.torus(tube, 0.42, 0.56, Vector3(0, -1.0 + i, 0), C_ORANGE)
		ring.scale.y = 1.4

	# beacon tower (interactive)
	var bt := Node3D.new()
	bt.position = Vector3(-7.0, 0, -3.2)
	add_child(bt)
	Mat.cyl(bt, 0.6, 0.4, Vector3(0, 0.2, 0), Color("596274"), 8)
	Mat.cyl(bt, 0.2, 3.6, Vector3(0, 2.2, 0), Color("b9c0cf"), 8)
	for y in [1.2, 2.2, 3.2]:
		Mat.torus(bt, 0.2, 0.4, Vector3(0, y, 0), C_ORANGE)
	beacon_light = Mat.toon_unique(Color("ff5a74"), {"emission_color": Color("401018")})
	var bl := Mat.sphere(bt, 0.32, Vector3(0, 4.2, 0), Color.WHITE)
	bl.material_override = beacon_light
	bt.name = "Beacon"

	# supply crates
	for c in [[Vector3(7.5, 0.35, 0.2), 0.3], [Vector3(8.2, 0.35, 1.0), -0.2], [Vector3(7.8, 1.05, 0.6), 0.6]]:
		var cr := Mat.box(self, Vector3(0.7, 0.7, 0.7), c[0], C_CREAM)
		cr.rotation.y = c[1]
		Mat.box(cr, Vector3(0.74, 0.15, 0.74), Vector3(0, 0.0, 0), C_ORANGE)

func _build_ship() -> void:
	# retro rocket: bulbous body, cream nose, three fins, porthole
	ship = Node3D.new()
	ship.position = Vector3(-5.5, 0, 1.5)
	add_child(ship)
	var pad := Mat.cyl(ship, 2.0, 0.2, Vector3(0, 0.1, 0), Color("596274"), 8)
	pad.rotation.y = PI / 8
	Mat.cyl(ship, 1.5, 0.06, Vector3(0, 0.22, 0), Color("ffd84a"), 8).rotation.y = PI / 8
	var hull := Mat.sphere(ship, 1.1, Vector3(0, 2.6, 0), C_SHIP, {"highlight": 0.6, "highlight_size": 0.985, "gloss": 0.35})
	hull.scale = Vector3(1, 1.9, 1)
	Mat.cyl(ship, 0.62, 1.3, Vector3(0, 5.0, 0), C_CREAM, 24, 0.0)
	var band := Mat.torus(ship, 1.0, 1.2, Vector3(0, 3.2, 0), C_CREAM)
	band.scale.y = 0.7
	var port := Mat.cyl(ship, 0.4, 0.2, Vector3(0, 3.0, 1.0), C_CREAM, 20)
	port.rotation.x = PI * 0.5
	Mat.cyl(port, 0.3, 0.05, Vector3(0, 0.1, 0), C_GLASS, 20, -1.0, {"highlight": 1.0, "highlight_size": 0.96, "gloss": 1.0})
	for i in 3:
		var fin := Node3D.new()
		fin.rotation.y = TAU * i / 3.0 + 0.4
		ship.add_child(fin)
		var f := Mat.box(fin, Vector3(0.14, 1.5, 1.0), Vector3(0, 1.2, 1.25), C_CREAM)
		f.rotation.x = -0.35
		Mat.box(fin, Vector3(0.1, 0.9, 0.12), Vector3(0, 0.5, 1.75), Color("596274"))
	Mat.cyl(ship, 0.45, 0.4, Vector3(0, 0.75, 0), Color("596274"), 16, 0.6)
	flame = Mat.cyl(ship, 0.05, 1.4, Vector3(0, -0.1, 0), Color("ffd84a"), 12, 0.45, {"emission_color": Color("ff9a1f")})
	flame.visible = false

func _build_crystals() -> void:
	# crystal clusters (collectible)
	for p in [Vector3(-2.5, 0, -2.0), Vector3(1.5, 0, 6.5), Vector3(8.5, 0, 3.0),
			Vector3(-8.5, 0, -0.5), Vector3(0.5, 0, -2.6), Vector3(-4.0, 0, 7.5)]:
		var cl := Node3D.new()
		cl.position = p
		add_child(cl)
		for k in 3:
			var h := 1.7 - k * 0.4
			var c := Mat.cyl(cl, 0.36 - k * 0.06, h, Vector3(0, h * 0.5, 0), C_CRYSTAL, 5, 0.0,
				{"emission_color": Color("5a1038"), "shadow_tone": Color("9a5ac8")})
			c.position += Vector3(0.38 * (k - 1), 0, 0.2 * (k % 2))
			c.rotation.z = (k - 1) * 0.35
		crystals.append(cl)

func _build_plants() -> void:
	# alien plants: bulb stalks and spotted mushrooms
	for i in 7:
		var a := TAU * i / 7.0 + 0.2
		var p := Vector3(cos(a) * 9.6, 0, sin(a) * 9.6)
		if p.distance_to(Vector3(4.5, 0, -4)) < 4.5:
			continue
		var plant := Node3D.new()
		plant.position = p
		add_child(plant)
		if i % 2 == 0:
			for k in 3:
				var h := 1.0 + k * 0.45
				var st := Mat.cyl(plant, 0.11, h, Vector3(0.3 * (k - 1), h * 0.5, 0), C_STEM, 6)
				st.rotation.z = (k - 1) * -0.2
				Mat.sphere(plant, 0.22, Vector3(0.3 * (k - 1) - sin((k - 1) * -0.2) * h * 0.5, h, 0), Color("ffe35a"), {"emission_color": Color("6a5200")}).scale = Vector3.ONE * 1.3
		else:
			Mat.cyl(plant, 0.15, 0.8, Vector3(0, 0.4, 0), C_CREAM, 10)
			var cap := Mat.sphere(plant, 0.6, Vector3(0, 0.85, 0), Color("ff5f6d"))
			cap.scale.y = 0.55
			for s in 3:
				var sa := s * 2.1
				Mat.sphere(cap, 0.1, Vector3(cos(sa) * 0.35, 0.42, sin(sa) * 0.35), C_CREAM)

# ---------------------------------------------------------------- gameplay

func _flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func _check_interactions() -> void:
	if launched:
		return
	for c in crystals:
		if c.visible and not c.has_meta("taken") and _flat_dist(player.position, c.position) < 1.1:
			c.set_meta("taken", true)
			collected += 1
			var tw := create_tween()
			tw.tween_property(c, "position:y", 1.5, 0.3)
			tw.parallel().tween_property(c, "scale", Vector3(0.01, 0.01, 0.01), 0.3)
			tw.tween_callback(func(): c.visible = false)
			hud.set_task_text(0, "Collect fuel crystals (%d/%d)" % [collected, crystals.size()])
			hud.add_money(10)
			if collected == crystals.size():
				hud.complete(0, 50)
				hud.say("B0LT", "Six crystals! The ship should be fully fuelled now.")
	if not beacon_on and _flat_dist(player.position, Vector3(-7.0, 0, -3.2)) < 1.6:
		beacon_on = true
		hud.complete(1, 30)
		hud.say("B0LT", "Beacon online. Hello, whoever's listening!")
	if _flat_dist(player.position, ship.position) < 2.7:
		if collected < crystals.size():
			if nag_cooldown <= 0.0:
				nag_cooldown = 5.0
				hud.say("B0LT", "No fuel, no flight. Find the pink crystals.")
		else:
			_launch()

func _launch() -> void:
	launched = true
	player.frozen = true
	player.visible = false
	robot.target = null
	hud.complete(2, 100)
	hud.say("B0LT", "Wait for meeee!")
	flame.visible = true
	var tw := create_tween()
	tw.tween_property(ship, "position:y", 0.3, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(ship, "position:y", 40.0, 3.0).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
