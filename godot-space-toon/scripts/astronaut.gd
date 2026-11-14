## Chunky cartoon astronaut built from primitives. Faces +Z.
class_name Astronaut
extends Node3D

const SUIT := Color("eef0f4")
const ACCENT := Color("ff7a2f")
const VISOR := Color("2b5d7a")
const BOOT := Color("596274")

# set these before adding to the tree to dress the character differently
var suit := SUIT
var accent := ACCENT
var helmet := true
var hair := Color("5a3a2a")
var skin := Color("f2c9a8")

var body_root := Node3D.new()
var legs: Array[MeshInstance3D] = []
var arms: Array[MeshInstance3D] = []
var phase := 0.0

func _ready() -> void:
	add_child(body_root)
	for side in [-1.0, 1.0]:
		var leg := Mat.cyl(body_root, 0.15, 0.6, Vector3(0.19 * side, 0.42, 0.0), suit, 14)
		legs.append(leg)
		Mat.box(leg, Vector3(0.3, 0.2, 0.42), Vector3(0, -0.3, 0.06), BOOT)
		var arm := Mat.capsule(body_root, 0.11, 0.6, Vector3(0.45 * side, 1.08, 0.0), suit)
		arm.rotation.z = 0.25 * side
		arms.append(arm)
		Mat.sphere(arm, 0.13, Vector3(0, -0.32, 0), accent)  # gloves
	Mat.capsule(body_root, 0.36, 0.95, Vector3(0, 1.05, 0), suit)
	Mat.box(body_root, Vector3(0.34, 0.24, 0.1), Vector3(0, 1.08, 0.33), accent)
	Mat.sphere(body_root, 0.04, Vector3(-0.08, 1.1, 0.39), Color("4be3c0"), {"emission_color": Color("2ad1a8")})
	Mat.sphere(body_root, 0.04, Vector3(0.07, 1.1, 0.39), Color("ffd84a"), {"emission_color": Color("f2b400")})
	if not helmet:
		_head()
		return
	Mat.box(body_root, Vector3(0.55, 0.65, 0.3), Vector3(0, 1.15, -0.4), accent)  # backpack
	# big round helmet with a dark visor and a hard painted highlight
	Mat.sphere(body_root, 0.46, Vector3(0, 1.88, 0), suit, {"highlight": 0.5, "highlight_size": 0.985})
	var visor := Mat.sphere(body_root, 0.36, Vector3(0, 1.9, 0.2), VISOR, {"highlight": 1.0, "highlight_size": 0.97, "gloss": 1.0})
	visor.scale = Vector3(1.0, 0.8, 0.65)
	Mat.cyl(body_root, 0.02, 0.4, Vector3(0.22, 2.4, -0.1), BOOT, 6)
	Mat.sphere(body_root, 0.07, Vector3(0.22, 2.62, -0.1), Color("ff4f6d"), {"emission_color": Color("c2183b")})

func _head() -> void:
	# bare-headed crew version: collar, face, swept anime hair
	Mat.cyl(body_root, 0.2, 0.15, Vector3(0, 1.55, 0), accent, 14)
	Mat.sphere(body_root, 0.3, Vector3(0, 1.85, 0.02), skin)
	var h := Mat.sphere(body_root, 0.33, Vector3(0, 1.95, -0.05), hair)
	h.scale = Vector3(1.0, 0.85, 1.05)
	var fringe := Mat.sphere(body_root, 0.2, Vector3(0.08, 2.0, 0.2), hair)
	fringe.scale = Vector3(1.4, 0.7, 0.8)
	for side in [-1.0, 1.0]:
		Mat.sphere(body_root, 0.04, Vector3(0.11 * side, 1.86, 0.29), Color("2a2030"))

func animate(delta: float, speed: float, airborne: bool) -> void:
	if speed > 0.1 and not airborne:
		phase += delta * 9.0
	else:
		phase = lerp(phase, round(phase / PI) * PI, delta * 8.0)
	var s := sin(phase)
	legs[0].rotation.x = s * 0.5
	legs[1].rotation.x = -s * 0.5
	arms[0].rotation.x = -s * 0.5
	arms[1].rotation.x = s * 0.5
	if airborne:  # arms float up in low gravity
		arms[0].rotation.z = lerp(arms[0].rotation.z, -1.1, delta * 5.0)
		arms[1].rotation.z = lerp(arms[1].rotation.z, 1.1, delta * 5.0)
	else:
		arms[0].rotation.z = lerp(arms[0].rotation.z, -0.25, delta * 8.0)
		arms[1].rotation.z = lerp(arms[1].rotation.z, 0.25, delta * 8.0)
	body_root.position.y = abs(s) * 0.06
