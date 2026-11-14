## Player: walks the yard, hops, and reaches with a noodle arm toward the mouse.
class_name Player
extends Node3D

const SPEED := 4.2
const MAX_REACH := 7.5
const ARM_HEIGHT := 1.5

var person := Person.new()
var arm := NoodleArm.new()
var camera: Camera3D
var bounds := Rect2(-9.3, -5.0, 18.6, 11.2)  # x/z walkable area
var vel_y := 0.0
var reach := 0.0            # 0 = arm hanging, 1 = fully extended to target
var reaching := false
var aim := Vector3.ZERO
var forced_aim = null       # Vector3 for screenshot/demo mode

func _ready() -> void:
	person.build(Color("8d9196"), Color("3c4a5c"), Color("4a3326"), 1.35)
	add_child(person)
	add_child(arm)

func _physics_process(delta: float) -> void:
	var input := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if Input.is_physical_key_pressed(KEY_A): input.x -= 1
	if Input.is_physical_key_pressed(KEY_D): input.x += 1
	if Input.is_physical_key_pressed(KEY_W): input.y -= 1
	if Input.is_physical_key_pressed(KEY_S): input.y += 1
	input = input.limit_length(1.0)

	# move relative to the camera so "up" is up the screen
	var move := Vector3.ZERO
	if camera:
		var f := -camera.global_basis.z
		f.y = 0
		f = f.normalized()
		var r := camera.global_basis.x
		r.y = 0
		r = r.normalized()
		move = (r * input.x - f * input.y) * SPEED
	position.x = clamp(position.x + move.x * delta, bounds.position.x, bounds.end.x)
	position.z = clamp(position.z + move.z * delta, bounds.position.y, bounds.end.y)

	# hop
	if Input.is_physical_key_pressed(KEY_SPACE) and position.y <= 0.0:
		vel_y = 5.0
	vel_y -= 18.0 * delta
	position.y = max(0.0, position.y + vel_y * delta)
	if position.y <= 0.0:
		vel_y = max(vel_y, 0.0)

	# aim at the mouse, projected onto a plane at arm height
	if forced_aim != null:
		aim = forced_aim
		reaching = true
	elif camera:
		var mp := get_viewport().get_mouse_position()
		var plane := Plane(Vector3.UP, ARM_HEIGHT)
		var hit = plane.intersects_ray(camera.project_ray_origin(mp), camera.project_ray_normal(mp))
		if hit != null:
			aim = hit
		reaching = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)

	var to_aim := aim - global_position
	to_aim.y = 0
	var face_dir := Vector3(move.x, 0, move.z)
	if reaching and to_aim.length() > 0.3:
		face_dir = to_aim
	if face_dir.length() > 0.1:
		var target_yaw := atan2(face_dir.x, face_dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, delta * 12.0)

	person.animate_walk(delta, move.length())
	reach = move_toward(reach, 1.0 if reaching else 0.0, delta * (2.5 if reaching else 4.0))
	_update_arm(delta)

func _update_arm(delta: float) -> void:
	var b := global_basis
	var shoulder := global_position + b * Vector3(-0.38, ARM_HEIGHT + 0.25, 0.0)
	var rest := global_position + b * Vector3(-0.55, 0.8, 0.15)
	var target := aim
	var off := target - shoulder
	if off.length() > MAX_REACH:
		target = shoulder + off.normalized() * MAX_REACH
	var e := ease(reach, -2.2)
	arm.shoulder = shoulder
	arm.hand = rest.lerp(target, e)
	arm.forward = b.z
	arm.bend_up = Vector3.UP * (0.3 + e)
	arm.time += delta
	arm.rebuild()

func hand_position() -> Vector3:
	return arm.hand
