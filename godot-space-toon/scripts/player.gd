## Player: walks the planetoid with floaty low-gravity hops.
class_name Player
extends Node3D

const SPEED := 4.5
const GRAVITY := 6.5
const JUMP := 5.2

var body: Node3D = Astronaut.new()   # or a Character; anything with animate()
var camera: Camera3D
var world_radius := 10.6
var bounds := Rect2()        # if set, clamp to this x/z rect instead of the radius
var obstacles: Array = []    # [Vector2 center, float radius]
var vel_y := 0.0
var frozen := false
var forced_input := Vector2.ZERO   # debug/demo: walk without keys

func _ready() -> void:
	add_child(body)
	if body is Astronaut:
		body.scale = Vector3.ONE * 1.15
	if body is Character:
		body.auto_idle = false

func _unhandled_input(e: InputEvent) -> void:
	if frozen or not (e is InputEventKey and e.pressed and not e.echo):
		return
	if body.has_method("attack"):
		if e.physical_keycode == KEY_J:
			body.attack("punch")
		elif e.physical_keycode == KEY_K:
			body.attack("kick")

func _physics_process(delta: float) -> void:
	if frozen:
		return
	var input := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): input.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): input.x += 1
	if Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): input.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): input.y += 1
	if forced_input != Vector2.ZERO:
		input = forced_input
	input = input.limit_length(1.0)

	# camera-relative movement so "up" is up the screen
	var move := Vector3.ZERO
	if camera:
		var f := -camera.global_basis.z
		f.y = 0
		var r := camera.global_basis.x
		r.y = 0
		move = (r.normalized() * input.x - f.normalized() * input.y) * SPEED
	var p := Vector2(position.x, position.z) + Vector2(move.x, move.z) * delta
	for o in obstacles:
		var d: Vector2 = p - o[0]
		if d.length() < o[1]:
			p = o[0] + d.normalized() * o[1]
	if bounds.has_area():
		p = p.clamp(bounds.position, bounds.end)
	elif p.length() > world_radius:
		p = p.normalized() * world_radius
	position.x = p.x
	position.z = p.y

	var airborne := position.y > 0.01
	if Input.is_physical_key_pressed(KEY_SPACE) and not airborne:
		vel_y = JUMP
	vel_y -= GRAVITY * delta
	position.y = max(0.0, position.y + vel_y * delta)
	if position.y <= 0.0:
		vel_y = max(vel_y, 0.0)

	if move.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(move.x, move.z), delta * 10.0)
	body.animate(delta, move.length(), airborne)
