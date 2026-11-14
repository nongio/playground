## Builds the whole diorama in code: lighting, ortho camera, ink post-process,
## the yard, props, and a few things to poke with the noodle arm.
extends Node3D

const C_LAWN := Color("d3c28e")
const C_LAWN_STRIPE := Color("c4b87f")
const C_DIRT := Color("c9a877")
const C_PATH := Color("dcd9d2")
const C_CURB := Color("b9b6b0")
const C_SLAB_SIDE := Color("9b9892")
const C_BRICK := Color("b0654b")
const C_BRICK_STRIPE := Color("a35a42")
const C_TRIM := Color("ece7dc")
const C_WINDOW := Color("51708a")
const C_FENCE := Color("d9d6cc")
const C_LEAF := Color("6e9a60")
const C_LEAF_DARK := Color("5d8752")
const C_TRUNK := Color("7d5f46")
const C_BALLOON := Color("86aac9")
const C_POT := Color("c57a55")
const C_BIN := Color("4f7a57")

var player := Player.new()
var camera := Camera3D.new()
var cam_rig := Node3D.new()
var hud: Hud
var balloons: Array[Node3D] = []
var popped := 0
var bin: Node3D
var bin_knocked := false
var doorbell: Node3D
var rang := false
var shot_path := ""
var frames := 0
var demo_aim := Vector3(4.2, 1.6, -1.2)

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--screenshot="):
			shot_path = a.trim_prefix("--screenshot=")
		if a.begins_with("--aim="):
			var v := a.trim_prefix("--aim=").split_floats(",")
			demo_aim = Vector3(v[0], v[1], v[2])
	_setup_environment()
	_build_ground()
	_build_house()
	_build_fence()
	_build_props()
	add_child(player)
	player.position = Vector3(-1.5, 0, 1.0)
	player.camera = camera
	var aunt := Person.new()
	aunt.build(Color("c98a9e"), Color("6b5a7a"), Color("b9b2a8"), 1.25)
	add_child(aunt)
	aunt.position = Vector3(3.6, 0, 3.2)
	aunt.rotation.y = deg_to_rad(-130)
	_setup_camera()
	hud = Hud.new()
	add_child(hud)
	if shot_path != "":
		player.forced_aim = demo_aim

func _setup_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("335f80")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, -30, 0)
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.0
	sun.shadow_blur = 1.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)

func _setup_camera() -> void:
	add_child(cam_rig)
	cam_rig.add_child(camera)
	cam_rig.rotation_degrees = Vector3(-38, -38, 0)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 13.5
	camera.position = Vector3(0, 0, 40)
	camera.near = 1.0
	camera.far = 90.0
	camera.current = true

	# fullscreen ink pass lives on the camera so it's never culled
	var quad := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2, 2)
	quad.mesh = qm
	var pm := ShaderMaterial.new()
	pm.shader = preload("res://shaders/ink_post.gdshader")
	quad.material_override = pm
	quad.extra_cull_margin = 16384.0
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.position = Vector3(0, 0, -5)
	camera.add_child(quad)

func _process(delta: float) -> void:
	# camera trails the player loosely so the yard stays framed
	var target := Vector3(player.position.x * 0.55 + 0.5, 0, player.position.z * 0.45 + 0.2)
	cam_rig.position = cam_rig.position.lerp(target, 1.0 - exp(-delta * 3.0))
	_check_interactions()
	_animate_balloons(delta)
	frames += 1
	if shot_path != "" and frames == 90:
		var img := get_viewport().get_texture().get_image()
		img.save_png(shot_path)
		get_tree().quit()

# ---------------------------------------------------------------- world

func _build_ground() -> void:
	var water := MeshInstance3D.new()
	var wp := PlaneMesh.new()
	wp.size = Vector2(240, 240)
	water.mesh = wp
	var wm := ShaderMaterial.new()
	wm.shader = preload("res://shaders/water.gdshader")
	water.material_override = wm
	water.position.y = -1.4
	add_child(water)

	# raised block the whole lot sits on
	Mat.box(self, Vector3(24, 1.4, 22), Vector3(0, -0.85, -0.5), C_SLAB_SIDE)
	# footpath + curb along the street side
	Mat.box(self, Vector3(24, 0.1, 3.2), Vector3(0, -0.12, 8.9), C_PATH)
	Mat.box(self, Vector3(24, 0.16, 0.35), Vector3(0, -0.1, 10.4), C_CURB)
	# lawn
	Mat.box(self, Vector3(20, 0.3, 15.4), Vector3(0, -0.15, -0.5), C_LAWN,
		{"stripe_mix": 1.0, "stripe_color": C_LAWN_STRIPE, "stripe_width": 1.1, "stripe_angle": 0.0})
	# worn dirt patches
	for p in [[Vector3(-1.5, 0, 1.0), Vector2(2.6, 1.6)], [Vector3(2.5, 0, 0.0), Vector2(1.6, 1.1)],
			[Vector3(-5.5, 0, -2.5), Vector2(1.8, 1.2)], [Vector3(5.5, 0, 3.5), Vector2(1.3, 0.9)]]:
		var d := Mat.cyl(self, 1.0, 0.06, p[0] + Vector3(0, 0.03, 0), C_DIRT, 28)
		d.scale = Vector3(p[1].x, 1, p[1].y)
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# a dirt track worn into the lawn (cricket pitch)
	var track := Mat.box(self, Vector3(1.3, 0.06, 7.0), Vector3(-1.5, 0.03, -2.0), C_DIRT)
	track.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# stumps
	for i in 3:
		Mat.cyl(self, 0.04, 0.75, Vector3(-1.75 + i * 0.25, 0.37, -5.2), C_TRIM, 8)
	Mat.box(self, Vector3(0.7, 0.05, 0.05), Vector3(-1.5, 0.76, -5.2), C_TRUNK)

func _build_house() -> void:
	var h := Node3D.new()
	h.position = Vector3(5.5, 0, -7.0)
	add_child(h)
	Mat.box(h, Vector3(9, 4.4, 3.0), Vector3(0, 2.2, -0.5), C_BRICK,
		{"stripe_mix": 0.6, "stripe_color": C_BRICK_STRIPE, "stripe_width": 0.18, "stripe_angle": PI * 0.5})
	# bricks rows: horizontal stripes need y, so fake them with thin courses
	for i in 11:
		Mat.box(h, Vector3(9.04, 0.04, 3.04), Vector3(0, 0.4 + i * 0.36, -0.5), C_BRICK_STRIPE)
	# roof gutter + slab
	Mat.box(h, Vector3(9.6, 0.25, 3.6), Vector3(0, 4.5, -0.4), C_TRIM)
	Mat.box(h, Vector3(9.4, 0.35, 3.4), Vector3(0, 4.75, -0.45), Color("8b8f94"))
	# back step / verandah
	Mat.box(h, Vector3(3.0, 0.3, 1.6), Vector3(-1.2, 0.15, 1.7), Color("c9c3b6"))
	Mat.box(h, Vector3(2.0, 0.15, 0.6), Vector3(-1.2, 0.075, 2.8), Color("c9c3b6"))
	# door
	Mat.box(h, Vector3(1.1, 2.2, 0.12), Vector3(-1.2, 1.4, 1.02), C_TRIM)
	Mat.box(h, Vector3(0.9, 2.0, 0.14), Vector3(-1.2, 1.4, 1.03), Color("6a8a72"))
	Mat.sphere(h, 0.06, Vector3(-0.85, 1.35, 1.12), Color("e3c25a"))
	# doorbell (interactive)
	doorbell = Mat.box(h, Vector3(0.18, 0.26, 0.08), Vector3(-0.35, 1.6, 1.05), Color("e7c84f"))
	# windows
	for x in [1.6, 3.3]:
		Mat.box(h, Vector3(1.3, 1.5, 0.1), Vector3(x, 2.4, 1.02), C_TRIM)
		Mat.box(h, Vector3(1.1, 1.3, 0.12), Vector3(x, 2.4, 1.03), C_WINDOW)
		Mat.box(h, Vector3(0.06, 1.3, 0.14), Vector3(x, 2.4, 1.04), C_TRIM)
		Mat.box(h, Vector3(1.5, 0.1, 0.3), Vector3(x, 1.62, 1.1), C_TRIM)
	# downpipe
	Mat.cyl(h, 0.07, 4.4, Vector3(-4.3, 2.2, 1.1), C_TRIM, 8)
	# pot plants along the wall
	for i in 4:
		var px := 0.9 + i * 0.9
		Mat.cyl(h, 0.28 - (i % 2) * 0.06, 0.5, Vector3(px, 0.25, 1.45), C_POT, 14)
		var leaf := Mat.sphere(h, 0.42 - (i % 2) * 0.1, Vector3(px, 0.75, 1.45), C_LEAF if i % 2 == 0 else C_LEAF_DARK)
		leaf.scale = Vector3(1, 1.25, 1)

func _build_fence() -> void:
	var f := Node3D.new()
	f.position = Vector3(0, 0, 6.9)
	add_child(f)
	var x := -9.9
	while x < 5.0:
		var hgt := 1.6 + sin(x * 3.7) * 0.03
		Mat.box(f, Vector3(0.14, hgt, 0.05), Vector3(x, hgt * 0.5, 0), C_FENCE)
		x += 0.17
	for y in [0.35, 1.25]:
		Mat.box(f, Vector3(15.0, 0.1, 0.08), Vector3(-2.45, y, -0.07), C_FENCE.darkened(0.08))
	# gate post + letterbox on the street side
	Mat.box(f, Vector3(0.18, 1.8, 0.18), Vector3(5.1, 0.9, 0), C_FENCE.darkened(0.1))
	Mat.cyl(self, 0.05, 1.1, Vector3(6.3, 0.55, 7.6), Color("6c6f73"), 8)
	Mat.box(self, Vector3(0.5, 0.45, 0.7), Vector3(6.3, 1.3, 7.6), C_TRIM)
	Mat.box(self, Vector3(0.05, 0.3, 0.08), Vector3(6.57, 1.5, 7.75), Color("c0473a"))

func _build_props() -> void:
	for t in [Vector3(-8.0, 0, -5.2), Vector3(8.8, 0, 5.0), Vector3(-8.5, 0, 9.0)]:
		_tree(t)
	# bin (interactive)
	bin = Node3D.new()
	bin.position = Vector3(-6.5, 0, 4.8)
	add_child(bin)
	Mat.cyl(bin, 0.38, 1.0, Vector3(0, 0.5, 0), C_BIN, 16)
	Mat.cyl(bin, 0.42, 0.1, Vector3(0, 1.05, 0), C_BIN.darkened(0.15), 16)
	# balloons tied along the fence (interactive)
	for p in [Vector3(-7.0, 0, 6.6), Vector3(-6.4, 0, 6.7), Vector3(-0.5, 0, 6.6), Vector3(4.6, 0, 6.6)]:
		var b := Node3D.new()
		b.position = p
		add_child(b)
		var ball := Mat.sphere(b, 0.38, Vector3(0, 2.6, 0), C_BALLOON)
		ball.scale = Vector3(1, 1.18, 1)
		Mat.cyl(b, 0.012, 1.4, Vector3(0, 1.6, 0), Color("6b6b6b"), 4)
		b.set_meta("phase", randf() * TAU)
		balloons.append(b)

func _tree(pos: Vector3) -> void:
	var t := Node3D.new()
	t.position = pos
	add_child(t)
	Mat.cyl(t, 0.16, 2.2, Vector3(0, 1.1, 0), C_TRUNK, 10)
	for s in [[Vector3(0, 2.8, 0), 1.3], [Vector3(0.8, 2.3, 0.3), 0.9], [Vector3(-0.7, 2.4, -0.2), 0.95], [Vector3(0.1, 3.6, -0.2), 0.85]]:
		Mat.sphere(t, s[1], s[0], C_LEAF)

# ---------------------------------------------------------------- toys

func _animate_balloons(delta: float) -> void:
	for b in balloons:
		if not b.visible:
			continue
		var ph: float = b.get_meta("phase") + delta * 1.3
		b.set_meta("phase", ph)
		b.rotation.z = sin(ph) * 0.06
		b.rotation.x = cos(ph * 0.8) * 0.05

func _check_interactions() -> void:
	if player.reach < 0.6:
		return
	var hand := player.hand_position()
	for b in balloons:
		if b.visible and hand.distance_to(b.global_position + Vector3(0, 2.6, 0)) < 0.65:
			_pop(b)
	if not bin_knocked and hand.distance_to(bin.global_position + Vector3(0, 0.7, 0)) < 0.8:
		bin_knocked = true
		var tw := create_tween().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_property(bin, "rotation:x", -PI * 0.5, 0.6)
		tw.parallel().tween_property(bin, "position:y", 0.38, 0.6)
		hud.complete(1, 40)
		hud.say("AUNT", "That bin had a rich inner life, you know.")
	if not rang and hand.distance_to(doorbell.global_position) < 0.6:
		rang = true
		var tw := create_tween()
		tw.tween_property(doorbell, "scale", Vector3(1.4, 1.4, 1.4), 0.08)
		tw.tween_property(doorbell, "scale", Vector3.ONE, 0.2)
		hud.complete(2, 25)
		hud.say("AUNT", "Nobody rings that bell. Nobody's rung it since '94.")

func _pop(b: Node3D) -> void:
	popped += 1
	var tw := create_tween()
	tw.tween_property(b, "scale", Vector3(1.4, 1.4, 1.4), 0.06)
	tw.tween_callback(func(): b.visible = false)
	hud.set_task_text(0, "Pop the party balloons (%d/%d)" % [popped, balloons.size()])
	if popped == balloons.size():
		hud.complete(0, 60)
		hud.say("AUNT", "Those were for the party. There is no party now.")
	else:
		hud.add_money(5)
