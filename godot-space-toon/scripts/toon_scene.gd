## Base for every level: isometric ortho camera, starfield backdrop, the
## stencil-split ink/film pass, style toggle, zoom, scene switching, HUD and
## headless screenshot args. Subclasses build the world in _build().
class_name ToonScene
extends Node3D

const SCENES := ["res://main.tscn", "res://hangar.tscn"]
static var anime := false
static var _args_read := false

var player := Player.new()
var camera := Camera3D.new()
var cam_rig := Node3D.new()
var stars_mat: ShaderMaterial
var hud: Hud
var sun: DirectionalLight3D
var zoom := 16.0
var cam_offset := Vector3.ZERO
var start := Vector2.ZERO
var t := 0.0
var shot_path := ""
var shot_frames := 90
var frames := 0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--screenshot="):
			shot_path = a.trim_prefix("--screenshot=")
		elif a.begins_with("--pos="):
			var v := a.trim_prefix("--pos=").split_floats(",")
			start = Vector2(v[0], v[1])
		elif a.begins_with("--zoom="):
			zoom = float(a.trim_prefix("--zoom="))
		elif a.begins_with("--frames="):
			shot_frames = int(a.trim_prefix("--frames="))
		elif a == "--style=anime" and not _args_read:
			anime = true
	_args_read = true
	RenderingServer.global_shader_parameter_set("style_anime", 1.0 if anime else 0.0)
	_setup_camera()
	_build()
	player.camera = camera
	cam_rig.position = _cam_target()
	camera.size = zoom
	if hud == null:
		hud = Hud.new()
	add_child(hud)
	_set_style(anime)

## Override: build the level. `start` holds the --pos override if one was given.
func _build() -> void:
	pass

func make_environment(bg: Color, sun_rot: Vector3, sun_color := Color("fff4e6")) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = bg
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = sun_rot
	sun.light_color = sun_color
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
	camera.position = Vector3(0, 0, 40)
	camera.near = 1.0
	camera.far = 120.0
	camera.current = true

	# starfield backdrop, pinned to the camera (child 0)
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
	if e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode == KEY_TAB:
			_set_style(not anime)
		elif e.physical_keycode == KEY_1 or e.physical_keycode == KEY_2:
			var path: String = SCENES[0 if e.physical_keycode == KEY_1 else 1]
			if path != scene_file_path:
				get_tree().call_deferred("change_scene_to_file", path)
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = max(5.0, zoom / 1.12)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = min(24.0, zoom * 1.12)

## How much the camera follows the player when zoomed out (1 = always centred).
func follow_amount() -> float:
	return 0.7

func _cam_target() -> Vector3:
	var k: float = lerp(1.0, follow_amount(), clamp((zoom - 6.0) / 10.0, 0.0, 1.0))
	var close: float = 1.0 - clamp((zoom - 6.0) / 6.0, 0.0, 1.0)
	return Vector3(player.position.x * k, (1.0 - k) * 3.0 + close * 2.3, player.position.z * k) + cam_offset * clamp((zoom - 6.0) / 10.0, 0.0, 1.0)

func _process(delta: float) -> void:
	t += delta
	cam_rig.position = cam_rig.position.lerp(_cam_target(), 1.0 - exp(-delta * 3.0))
	camera.size = lerp(camera.size, zoom, 1.0 - exp(-delta * 8.0))
	camera.get_child(0).scale = Vector3.ONE * camera.size / 16.0
	var vp := get_viewport().get_visible_rect().size
	stars_mat.set_shader_parameter("aspect", vp.x / vp.y)
	stars_mat.set_shader_parameter("scroll", Vector2(cam_rig.position.x - cam_rig.position.z, cam_rig.position.x + cam_rig.position.z) * 0.004)
	_tick(delta)
	frames += 1
	if shot_path != "" and frames == shot_frames:
		get_viewport().get_texture().get_image().save_png(shot_path)
		get_tree().quit()

## Override: per-frame level logic.
func _tick(_delta: float) -> void:
	pass
