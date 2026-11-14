## Hovering sidekick robot that trails the player.
class_name Robot
extends Node3D

var target: Node3D
var t := 0.0
var eye_mat: ShaderMaterial

func _ready() -> void:
	var b := Node3D.new()
	b.name = "Body"
	add_child(b)
	Mat.cyl(b, 0.22, 0.4, Vector3(0, 0.25, 0), Color("6f7b91"), 12, 0.38)  # hover skirt
	Mat.box(b, Vector3(0.8, 0.6, 0.6), Vector3(0, 0.75, 0), Color("a9b8cc"))
	Mat.box(b, Vector3(0.5, 0.2, 0.08), Vector3(0, 0.8, 0.31), Color("3e4a5e"))
	var head := Mat.cyl(b, 0.3, 0.42, Vector3(0, 1.3, 0), Color("c7d3e2"), 20)
	eye_mat = Mat.toon_unique(Color("fff0a0"), {"emission_color": Color("ffcf3a")})
	var eye := Mat.sphere(head, 0.12, Vector3(0, 0.02, 0.27), Color.WHITE)
	eye.material_override = eye_mat
	Mat.cyl(head, 0.02, 0.35, Vector3(0, 0.38, 0), Color("3e4a5e"), 6)
	Mat.sphere(head, 0.06, Vector3(0, 0.57, 0), Color("4be3c0"), {"emission_color": Color("2ad1a8")})
	for s in [-1.0, 1.0]:
		var arm := Mat.cyl(b, 0.05, 0.45, Vector3(0.48 * s, 0.6, 0), Color("6f7b91"), 8)
		arm.rotation.z = 0.3 * s

func _process(delta: float) -> void:
	t += delta
	$Body.position.y = 0.35 + sin(t * 2.5) * 0.12
	if target == null:
		return
	var tp := target.global_position + target.global_basis.x * -1.8 + target.global_basis.z * -0.8
	tp.y = 0
	var p := global_position
	var d := tp - p
	if d.length() > 0.6:
		global_position = p + d * (1.0 - exp(-delta * 1.8))
	var look := target.global_position - global_position
	look.y = 0
	if look.length() > 0.2:
		rotation.y = lerp_angle(rotation.y, atan2(look.x, look.z), delta * 4.0)
	# blink
	var blink := fmod(t, 3.7) < 0.12
	$Body.get_child(3).get_child(0).scale.y = 0.15 if blink else 1.0
