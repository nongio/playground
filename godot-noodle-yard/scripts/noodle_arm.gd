## A stretchy tube arm: a bezier from the shoulder to the hand, rebuilt as a
## tube mesh every frame. The ink post-process outlines it for free.
class_name NoodleArm
extends Node3D

const SEGMENTS := 40
const SIDES := 10

var radius := 0.085
var shoulder := Vector3.ZERO      # world space
var hand := Vector3.ZERO          # world space
var bend_up := Vector3.UP
var forward := Vector3.FORWARD
var time := 0.0

var _mesh := ArrayMesh.new()
var _mi := MeshInstance3D.new()
var _hand_mi: MeshInstance3D

func _ready() -> void:
	top_level = true
	_mi.mesh = _mesh
	_mi.material_override = Mat.toon(Person.SKIN, {"mid_threshold": 0.15})
	add_child(_mi)
	_hand_mi = Mat.sphere(self, 0.13, Vector3.ZERO, Person.SKIN)

func bezier(t: float) -> Vector3:
	var d := hand - shoulder
	var length := d.length()
	var side := d.cross(Vector3.UP).normalized()
	var p1 := shoulder + forward * length * 0.35 + bend_up * length * 0.22
	var p2 := hand - d.normalized() * length * 0.35 + bend_up * length * 0.12 \
		+ side * sin(time * 3.0) * length * 0.08
	var u := 1.0 - t
	return u * u * u * shoulder + 3.0 * u * u * t * p1 + 3.0 * u * t * t * p2 + t * t * t * hand

func rebuild() -> void:
	global_transform = Transform3D.IDENTITY
	_hand_mi.position = hand
	var pts := PackedVector3Array()
	for i in SEGMENTS + 1:
		pts.append(bezier(float(i) / SEGMENTS))

	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	var n := Vector3.UP
	for i in pts.size():
		var t := (pts[min(i + 1, pts.size() - 1)] - pts[max(i - 1, 0)]).normalized()
		# parallel transport keeps the tube from twisting
		n = (n - t * n.dot(t))
		if n.length_squared() < 1e-5:
			n = t.cross(Vector3.RIGHT)
		n = n.normalized()
		var b := t.cross(n)
		# slightly thicker at the shoulder, a wrist pinch before the hand
		var k := float(i) / SEGMENTS
		var r := radius * (1.15 - 0.25 * k)
		for s in SIDES:
			var a := TAU * s / SIDES
			var dir := n * cos(a) + b * sin(a)
			verts.append(pts[i] + dir * r)
			norms.append(dir)
	for i in SEGMENTS:
		for s in SIDES:
			var a := i * SIDES + s
			var b2 := i * SIDES + (s + 1) % SIDES
			var c := a + SIDES
			var d := b2 + SIDES
			idx.append_array([a, c, b2, b2, c, d])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = idx
	_mesh.clear_surfaces()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
