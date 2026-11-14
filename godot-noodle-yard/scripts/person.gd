## Simple chunky illustrated person built from primitives.
class_name Person
extends Node3D

const SKIN := Color("f1c7a5")

var body_root: Node3D
var legs: Array[MeshInstance3D] = []
var walk_phase := 0.0

func build(shirt: Color, shorts: Color, hair: Color, scale_f := 1.0) -> void:
	body_root = Node3D.new()
	add_child(body_root)
	body_root.scale = Vector3.ONE * scale_f
	for side in [-1.0, 1.0]:
		var leg := Mat.cyl(body_root, 0.09, 0.62, Vector3(0.14 * side, 0.31, 0.0), SKIN, 10)
		legs.append(leg)
		Mat.box(leg, Vector3(0.2, 0.1, 0.3), Vector3(0, -0.3, 0.06), Color("efefe8"))
	Mat.box(body_root, Vector3(0.48, 0.28, 0.32), Vector3(0, 0.72, 0), shorts)
	Mat.capsule(body_root, 0.27, 0.78, Vector3(0, 1.05, 0), shirt)
	Mat.sphere(body_root, 0.24, Vector3(0, 1.62, 0.02), SKIN)
	var h := Mat.sphere(body_root, 0.255, Vector3(0, 1.69, -0.04), hair)
	h.scale = Vector3(1.0, 0.75, 1.0)
	# nose so facing direction reads from far away
	Mat.sphere(body_root, 0.05, Vector3(0, 1.6, 0.25), SKIN.darkened(0.05))

func animate_walk(delta: float, speed: float) -> void:
	if speed > 0.1:
		walk_phase += delta * 11.0
	else:
		walk_phase = lerp(walk_phase, round(walk_phase / PI) * PI, delta * 10.0)
	var s := sin(walk_phase)
	if legs.size() == 2:
		legs[0].rotation.x = s * 0.6
		legs[1].rotation.x = -s * 0.6
	body_root.position.y = abs(s) * 0.05
