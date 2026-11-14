## 80s-anime style starfighter built from procedural meshes: a lofted
## superellipse hull, tapered wing/fin prisms, cheek pods, spike rows and gear.
## Nose points along local +X; wheels touch y = 0.
class_name Starfighter
extends Node3D

var main := Color("2f86e0")
var trim := Color("e6eef8")
var accent := Color("f2a33a")
var glass := Color("ff6fb5")
var dark := Color("1c2230")
var metal := Color("8d96a6")
var spikes_top := 4
var spikes_bottom := 3
var hinge: Node3D

# hull sections: [x, centre y, half width, half height]
const HULL := [
	[-4.9, 0.05, 0.78, 0.48],
	[-3.6, 0.10, 0.92, 0.58],
	[-1.6, 0.16, 1.18, 0.74],
	[0.4, 0.16, 1.30, 0.84],
	[2.2, 0.08, 1.12, 0.74],
	[3.6, -0.02, 0.80, 0.52],
	[4.8, -0.08, 0.42, 0.30],
	[5.7, -0.12, 0.06, 0.06],
]
const CANOPY := [
	[0.0, 0.0, 0.26, 0.12],
	[0.7, 0.16, 0.66, 0.58],
	[1.9, 0.14, 0.68, 0.60],
	[3.0, -0.06, 0.46, 0.36],
	[3.7, -0.24, 0.06, 0.06],
]

func _ready() -> void:
	var b := Node3D.new()
	b.position.y = 2.0
	add_child(b)

	# hull: blue top, white belly with a wavy split, white chevron livery
	var hull := MeshInstance3D.new()
	hull.mesh = loft(HULL)
	hull.material_override = Mat.toon(main, {"paint2": trim, "paint2_below": -0.12,
		"chevron": Vector4(-0.9, 0.32, 1.1, 1.0)})
	b.add_child(hull)

	for s in [-1.0, 1.0]:
		# black intake "mouth" with a pale lip, under the canopy line
		var lip := Mat.capsule(b, 0.33, 2.8, Vector3(2.5, -0.02, 0.86 * s), trim)
		lip.rotation.z = PI * 0.5
		lip.scale = Vector3(1, 1, 0.6)
		var mouth := Mat.capsule(b, 0.25, 2.5, Vector3(2.6, -0.02, 0.97 * s), dark)
		mouth.rotation.z = PI * 0.5
		mouth.scale = Vector3(1, 1, 0.45)
		# orange cheek cannon pods
		var pod := Mat.capsule(b, 0.3, 2.0, Vector3(2.4, -0.5, 1.08 * s), accent, {"gloss": 0.6})
		pod.rotation.z = PI * 0.5
		var muzzle := Mat.cyl(b, 0.15, 0.08, Vector3(3.41, -0.5, 1.08 * s), dark, 14)
		muzzle.rotation.z = PI * 0.5
		# swept wing with a long tip rail
		var wing := MeshInstance3D.new()
		wing.mesh = wing_mesh(3.4, 1.1, 2.4, 3.4, 0.16, s)
		wing.material_override = Mat.toon(trim)
		wing.position = Vector3(0.4, -0.18, 1.0 * s)
		b.add_child(wing)
		var rail := Mat.cyl(b, 0.06, 3.2, Vector3(-2.6, -0.18, 4.4 * s), main, 10)
		rail.rotation.z = PI * 0.5
		Mat.sphere(b, 0.11, Vector3(-1.0, -0.18, 4.4 * s), main)
		Mat.sphere(b, 0.11, Vector3(-4.2, -0.18, 4.4 * s), main)
		Mat.box(b, Vector3(1.2, 0.17, 0.5), Vector3(-2.6, -0.18, 4.15 * s), main)
		# canted twin tail fins
		var fin := MeshInstance3D.new()
		fin.mesh = wing_mesh(2.3, 0.9, 1.5, 2.0, 0.12, 1.0)
		fin.material_override = Mat.toon(main, {"paint2": trim, "paint2_below": -100.0,
			"chevron": Vector4(-1.4, 0.18, -0.45, 1.0)})
		fin.position = Vector3(-2.5, 0.45, 0.5 * s)
		fin.rotation.x = -(PI * 0.5 - 0.35) * s
		b.add_child(fin)
		# horizontal stabiliser
		var stab := MeshInstance3D.new()
		stab.mesh = wing_mesh(1.6, 0.7, 1.0, 1.5, 0.1, s)
		stab.material_override = Mat.toon(trim)
		stab.position = Vector3(-3.3, -0.05, 0.7 * s)
		b.add_child(stab)
		# engines
		var eng := Mat.cyl(b, 0.42, 0.7, Vector3(-4.95, 0.02, 0.42 * s), metal, 18, 0.36)
		eng.rotation.z = -PI * 0.5
		var glow := Mat.cyl(b, 0.3, 0.04, Vector3(-5.31, 0.02, 0.42 * s), Color("ffb36a"), 18, -1.0, {"emission_color": Color("ff7a2a")})
		glow.rotation.z = PI * 0.5
		# main landing gear
		_gear(b, Vector3(-1.2, 0, 1.25 * s), 0.38)

	_gear(b, Vector3(3.3, 0, 0), 0.3)

	# rows of blade-like spikes along the spine and belly
	for i in spikes_top:
		var x := -3.9 + i * 1.0
		var top: float = _sample(HULL, x)[0] + _sample(HULL, x)[2]
		_spike(b, Vector3(x, top - 0.1, 0), 0.5, 1.25 - i * 0.12)
	for i in spikes_bottom:
		var x := -3.4 + i * 1.1
		var bot: float = _sample(HULL, x)[0] - _sample(HULL, x)[2]
		_spike(b, Vector3(x, bot + 0.1, 0), PI - 0.5, 0.9)

	# big glossy bubble canopy on a rear hinge, cockpit seat under it
	Mat.box(b, Vector3(0.7, 0.8, 0.7), Vector3(1.3, 0.75, 0), Color("6a2a34"))
	Mat.box(b, Vector3(1.0, 0.25, 0.9), Vector3(2.3, 0.75, 0), Color("4a1e28"))
	hinge = Node3D.new()
	hinge.position = Vector3(-0.1, 0.72, 0)
	b.add_child(hinge)
	var can := MeshInstance3D.new()
	can.mesh = loft(CANOPY, 32, 28)
	can.material_override = Mat.toon(glass, {"gloss": 1.0, "highlight": 1.0, "highlight_size": 0.97})
	hinge.add_child(can)
	var frame := Mat.box(hinge, Vector3(0.16, 0.5, 0.9), Vector3(0.05, 0.12, 0), main)

func _spike(parent: Node3D, pos: Vector3, lean: float, h: float) -> void:
	var sp := Mat.cyl(parent, 0.3, h, Vector3.ZERO, trim, 4, 0.02)
	sp.scale = Vector3(1.0, 1.0, 0.22)
	var piv := Node3D.new()
	piv.position = pos
	piv.rotation.z = lean
	parent.add_child(piv)
	sp.reparent(piv, false)
	sp.position = Vector3(0, h * 0.5, 0)

func _gear(b: Node3D, at: Vector3, wheel_r: float) -> void:
	# at.x/z in body space; computes strut length down to the floor
	var wheel_y := -2.0 + wheel_r
	var top: float = _sample(HULL, at.x)[0] - _sample(HULL, at.x)[2] * 0.7
	var len := top - wheel_y
	Mat.cyl(b, 0.11, len, Vector3(at.x, wheel_y + len * 0.5, at.z), metal, 10)
	Mat.cyl(b, 0.06, len * 0.6, Vector3(at.x + 0.2, wheel_y + len * 0.55, at.z), Color("c9ced8"), 8)
	Mat.box(b, Vector3(0.36, 0.3, 0.3), Vector3(at.x, wheel_y + len * 0.35, at.z), metal)
	for dz in ([-0.17, 0.17] if wheel_r > 0.32 else [0.0]):
		var w := Mat.cyl(b, wheel_r, 0.24, Vector3(at.x, wheel_y, at.z + dz), dark, 18)
		w.rotation.x = PI * 0.5
		var hub := Mat.cyl(w, wheel_r * 0.45, 0.26, Vector3.ZERO, metal, 12)

# ---------------------------------------------------------------- mesh builders

static func _cr(p0: float, p1: float, p2: float, p3: float, t: float) -> float:
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t * t * t)

## Smoothly interpolated [cy, hw, hh] at a given x.
static func _sample(sections: Array, x: float) -> Array:
	var n := sections.size()
	x = clamp(x, sections[0][0], sections[n - 1][0])
	var i := 0
	while i < n - 2 and x > sections[i + 1][0]:
		i += 1
	var t: float = (x - sections[i][0]) / (sections[i + 1][0] - sections[i][0])
	var out := []
	for k in [1, 2, 3]:
		var p0: float = sections[max(i - 1, 0)][k]
		var p1: float = sections[i][k]
		var p2: float = sections[i + 1][k]
		var p3: float = sections[min(i + 2, n - 1)][k]
		out.append(max(_cr(p0, p1, p2, p3, t), 0.0) if k > 1 else _cr(p0, p1, p2, p3, t))
	return out

## Loft a closed superellipse tube through the sections (x ascending), with a tail cap.
static func loft(sections: Array, ring := 40, samples := 56, expo := 2.6) -> ArrayMesh:
	var x0: float = sections[0][0]
	var x1: float = sections[sections.size() - 1][0]
	var grid := []
	var centers := []
	for i in samples:
		var x: float = lerp(x0, x1, float(i) / (samples - 1))
		var s := _sample(sections, x)
		var row := []
		for j in ring:
			var a := TAU * j / ring
			var c := cos(a)
			var sn := sin(a)
			var z: float = s[1] * sign(c) * pow(abs(c), 2.0 / expo)
			var y: float = s[0] + s[2] * sign(sn) * pow(abs(sn), 2.0 / expo)
			row.append(Vector3(x, y, z))
		grid.append(row)
		centers.append(Vector3(x, s[0], 0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var normals := []
	for i in samples:
		var nrow := []
		for j in ring:
			var along: Vector3 = grid[min(i + 1, samples - 1)][j] - grid[max(i - 1, 0)][j]
			var around: Vector3 = grid[i][(j + 1) % ring] - grid[i][(j - 1 + ring) % ring]
			var n := along.cross(around).normalized()
			if n.dot(grid[i][j] - centers[i]) < 0.0:
				n = -n
			nrow.append(n)
		normals.append(nrow)
	for i in samples - 1:
		for j in ring:
			var j2 := (j + 1) % ring
			_tri(st, grid[i][j], grid[i + 1][j], grid[i][j2], normals[i][j], normals[i + 1][j], normals[i][j2])
			_tri(st, grid[i][j2], grid[i + 1][j], grid[i + 1][j2], normals[i][j2], normals[i + 1][j], normals[i + 1][j2])
	# flat tail cap
	for j in ring:
		var j2 := (j + 1) % ring
		_tri(st, centers[0], grid[0][j], grid[0][j2], Vector3.LEFT, Vector3.LEFT, Vector3.LEFT)
	return st.commit()

## Add a triangle wound so it faces along its normals (Godot front faces are clockwise).
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3) -> void:
	if (b - a).cross(c - a).dot(na + nb + nc) > 0.0:
		var tv := b; b = c; c = tv
		var tn := nb; nb = nc; nc = tn
	st.set_normal(na); st.add_vertex(a)
	st.set_normal(nb); st.add_vertex(b)
	st.set_normal(nc); st.add_vertex(c)

## Tapered, swept, flat-shaded wing prism. Root leading edge at origin, span along side*Z.
static func wing_mesh(root: float, tip: float, sweep: float, span: float, thick: float, side: float) -> ArrayMesh:
	var z := span * side
	var rt := thick * 0.5
	var tt := thick * 0.25
	var p := [
		Vector3(0, rt, 0), Vector3(-root, rt * 0.4, 0), Vector3(-sweep - tip, tt * 0.4, z), Vector3(-sweep, tt, z),     # top
		Vector3(0, -rt, 0), Vector3(-root, -rt * 0.4, 0), Vector3(-sweep - tip, -tt * 0.4, z), Vector3(-sweep, -tt, z), # bottom
	]
	var centroid := Vector3.ZERO
	for v in p:
		centroid += v
	centroid /= 8.0
	var quads := [[0, 1, 2, 3], [7, 6, 5, 4], [0, 3, 7, 4], [1, 5, 6, 2], [3, 2, 6, 7], [0, 4, 5, 1]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in quads:
		var a: Vector3 = p[q[0]]
		var b: Vector3 = p[q[1]]
		var c: Vector3 = p[q[2]]
		var d: Vector3 = p[q[3]]
		var n := (b - a).cross(c - a).normalized()
		if n.dot((a + b + c + d) * 0.25 - centroid) < 0.0:
			n = -n
		_tri(st, a, b, c, n, n, n)
		_tri(st, a, c, d, n, n, n)
	return st.commit()
