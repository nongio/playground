## 80s-anime style human built from lofted body parts on a simple joint rig.
## Realistic ~7-heads-tall proportions, clumped hair, padded vest with lacing,
## high collar, gloves and boots. Faces +Z, feet on y = 0.
## Configure the exported-ish vars before adding to the tree.
class_name Character
extends Node3D

enum Hair { WILD, LONG, SPIKY, FLAT }

var height := 3.0             # total height in world units
var bulk := 1.0               # width multiplier (1.5 = heavy-set)
var female := false
var hair_style := Hair.WILD
var hair := Color("3a2a2e")
var skin := Color("f3cfb3")
var suit := Color("eef0f4")       # base jumpsuit
var vest := Color("3a8fc8")       # padded vest
var vest_pad := Color("6ab3e0")   # quilted pads / lacing panel
var collar := Color("e0503a")     # inner collar
var gloves := Color("d8dde6")
var boots := Color("3d5a8a")
var belt := Color("2b2f3a")
var long_coat := false            # vest becomes a hip-length coat
var auto_idle := true             # breathe/idle by itself (NPCs)

var body_root := Node3D.new()
var torso := Node3D.new()
var head := Node3D.new()
var hips: Array[Node3D] = []
var knees: Array[Node3D] = []
var shoulders: Array[Node3D] = []
var elbows: Array[Node3D] = []
var phase := 0.0
var t := 0.0
var _blink := 0.0
var _lids: Array[MeshInstance3D] = []

const UPRIGHT := Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0))

func _ready() -> void:
	var k := height / 3.0
	body_root.scale = Vector3.ONE * k
	add_child(body_root)
	var w := bulk
	var hipw := (0.24 if female else 0.22) * w

	# ---- legs (hip -> knee -> boot)
	for s in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(0.11 * s * w, 1.5, 0)
		body_root.add_child(hip)
		hips.append(hip)
		_vloft(hip, [[-0.7, 0.0, 0.085 * w, 0.09 * w], [-0.35, 0.01, 0.11 * w, 0.115 * w], [0.0, 0.0, 0.13 * w, 0.13 * w]], suit)
		var knee := Node3D.new()
		knee.position = Vector3(0, -0.7, 0)
		hip.add_child(knee)
		knees.append(knee)
		_vloft(knee, [[-0.66, 0.0, 0.06 * w, 0.065 * w], [-0.4, -0.01, 0.075 * w, 0.085 * w], [0.02, 0.0, 0.085 * w, 0.09 * w]], suit)
		# boot shaft + foot
		_vloft(knee, [[-0.8, 0.02, 0.085 * w, 0.1 * w], [-0.55, 0.0, 0.082 * w, 0.09 * w], [-0.3, 0.0, 0.09 * w, 0.1 * w]], boots)
		var foot := Mat.box(knee, Vector3(0.15 * w, 0.1, 0.3), Vector3(0, -0.75, 0.08), boots)
		foot.scale = Vector3(1, 1, 1)
		Mat.box(knee, Vector3(0.17 * w, 0.06, 0.12), Vector3(0, -0.34, 0.04), boots.lightened(0.15))  # boot cuff

	# ---- pelvis + torso (torso pivots for breathing / lean)
	_vloft(body_root, [[1.32, 0.0, hipw * 0.9, 0.13 * w], [1.5, 0.0, hipw, 0.14 * w], [1.72, 0.0, hipw * 0.85, 0.13 * w]], suit)
	torso.position = Vector3(0, 1.7, 0)
	body_root.add_child(torso)
	var waist := (0.17 if female else 0.19) * w
	var chest := (0.23 if female else 0.27) * w
	var shoulder := (0.25 if female else 0.3) * w
	_vloft(torso, [[-0.06, 0.0, waist, 0.13 * w], [0.2, 0.01, chest * 0.92, 0.15 * w], [0.45, 0.02, chest, 0.16 * w],
		[0.68, 0.0, shoulder, 0.14 * w], [0.78, 0.0, 0.12 * w, 0.1 * w]], suit)
	# belt
	var bt := Mat.torus(torso, waist * 0.95, waist * 1.12, Vector3(0, 0.0, 0), belt)
	bt.scale = Vector3(1, 0.6, 0.13 * w / waist * 1.1)
	Mat.box(torso, Vector3(0.12, 0.08, 0.04), Vector3(0, 0.0, 0.15 * w), Color("e8c24a"))

	# ---- padded vest / coat over the suit
	var vb := -0.45 if long_coat else 0.0
	_vloft(torso, [[vb, 0.0, (hipw if long_coat else waist) * 1.18, 0.16 * w], [0.2, 0.01, chest * 1.08, 0.18 * w],
		[0.45, 0.02, chest * 1.12, 0.19 * w], [0.66, 0.0, shoulder * 1.04, 0.165 * w], [0.74, 0.0, 0.17 * w, 0.13 * w]], vest)
	# quilted chest pads and the laced front panel
	for s in [-1.0, 1.0]:
		for r in 2:
			var pad := Mat.box(torso, Vector3(0.1 * w, 0.12, 0.05), Vector3(0.12 * s * w, 0.42 - r * 0.17, 0.17 * w + 0.02), vest_pad)
			pad.rotation.y = -0.25 * s
		# shoulder pad
		var sp := Mat.sphere(torso, 0.12 * w, Vector3(shoulder * 0.9 * s, 0.66, 0), vest)
		sp.scale = Vector3(1.0, 0.6, 1.1)
	Mat.box(torso, Vector3(0.07, 0.6, 0.03), Vector3(0, 0.3, 0.185 * w + 0.01), vest_pad)
	for i in 5:
		Mat.box(torso, Vector3(0.1, 0.018, 0.03), Vector3(0, 0.08 + i * 0.12, 0.2 * w + 0.01), Color("f4f2ea"))
	# high collar: outer vest colour, coloured inner
	Mat.cyl(torso, 0.13 * w, 0.18, Vector3(0, 0.82, 0), vest, 18, 0.15 * w)
	Mat.cyl(torso, 0.1 * w, 0.2, Vector3(0, 0.83, 0.005), collar, 18, 0.115 * w)

	# ---- arms (shoulder -> elbow -> glove)
	for s in [-1.0, 1.0]:
		var sh := Node3D.new()
		sh.position = Vector3((shoulder + 0.02) * s, 0.63, 0)
		sh.rotation.z = 0.12 * s
		torso.add_child(sh)
		shoulders.append(sh)
		_vloft(sh, [[-0.52, 0.0, 0.065 * w, 0.07 * w], [-0.2, 0.0, 0.08 * w, 0.085 * w], [0.05, 0.0, 0.09 * w, 0.09 * w]], suit)
		var el := Node3D.new()
		el.position = Vector3(0, -0.52, 0)
		sh.add_child(el)
		elbows.append(el)
		_vloft(el, [[-0.46, 0.0, 0.055 * w, 0.055 * w], [-0.2, 0.0, 0.065 * w, 0.065 * w], [0.03, 0.0, 0.068 * w, 0.07 * w]], suit)
		# glove: cuff + hand + thumb
		Mat.cyl(el, 0.075 * w, 0.14, Vector3(0, -0.42, 0), gloves, 12, 0.068 * w)
		var hand := Mat.box(el, Vector3(0.07 * w, 0.17, 0.11 * w), Vector3(0, -0.57, 0.01), gloves)
		hand.rotation.x = 0.1
		Mat.box(el, Vector3(0.04, 0.08, 0.04), Vector3(-0.035 * s, -0.53, 0.06), gloves)

	# ---- head
	head.position = Vector3(0, 0.84, 0.0)
	torso.add_child(head)
	Mat.cyl(head, 0.065 * w, 0.14, Vector3(0, 0.0, 0), skin, 12)  # neck
	var jaw := 0.12 * w if not female else 0.105
	_vloft(head, [[0.04, 0.05, 0.05, 0.05], [0.09, 0.04, jaw, 0.12], [0.17, 0.01, 0.145, 0.155],
		[0.29, 0.0, 0.158, 0.17], [0.39, -0.01, 0.15, 0.165], [0.47, -0.02, 0.08, 0.09], [0.5, -0.02, 0.02, 0.02]], skin)
	_face()
	_hair()

func _face() -> void:
	var dark := Color("1e1a26")
	for s in [-1.0, 1.0]:
		var white := Mat.sphere(head, 0.046, Vector3(0.062 * s, 0.25, 0.145), Color("fbfaf6"), {}, 12, 6)
		white.scale = Vector3(1.0, 0.75 if female else 0.6, 0.35)
		var iris := Mat.sphere(head, 0.026, Vector3(0.06 * s, 0.248, 0.158), Color("2c3a5a") if not female else Color("3a6a9a"), {}, 10, 6)
		iris.scale = Vector3(0.9, 1.1, 0.4)
		var lid := Mat.box(head, Vector3(0.1, 0.022, 0.03), Vector3(0.062 * s, 0.275, 0.15), dark)
		lid.rotation.z = -0.12 * s
		_lids.append(lid)
		var brow := Mat.box(head, Vector3(0.09, 0.018, 0.03), Vector3(0.065 * s, 0.31, 0.15), hair.darkened(0.3))
		brow.rotation.z = (0.18 if not female else -0.05) * s
	var nose := Mat.cyl(head, 0.025, 0.07, Vector3(0, 0.19, 0.165), skin.darkened(0.06), 4, 0.0)
	nose.rotation.x = PI * 0.5 + 0.5
	Mat.box(head, Vector3(0.07 if not female else 0.05, 0.012, 0.02), Vector3(0, 0.12, 0.14), Color("8a4a4a"))

func _clump(at: Vector3, dir: Vector3, length: float, radius: float) -> void:
	var d := dir.normalized()
	var c := Mat.cyl(head, radius, length, Vector3.ZERO, hair, 6, 0.0)
	c.quaternion = Quaternion(Vector3.UP, d)
	c.position = at + d * length * 0.5

func _hair() -> void:
	var cap := Mat.sphere(head, 0.18, Vector3(0, 0.38, -0.04), hair)
	cap.scale = Vector3(1.05, 0.72, 1.1)
	match hair_style:
		Hair.WILD:
			# heavy swept mass: clumps flaring out and down at the back and sides
			for i in 9:
				var th := deg_to_rad(105.0 + i * 19.0)
				_clump(Vector3(sin(th) * 0.15, 0.32, cos(th) * 0.15), Vector3(sin(th) * 0.8, -0.55, cos(th) * 0.8 - 0.25), 0.36, 0.085)
			for i in 6:
				var th := deg_to_rad(120.0 + i * 24.0)
				_clump(Vector3(sin(th) * 0.12, 0.42, cos(th) * 0.12), Vector3(sin(th) * 0.6, 0.35, cos(th) * 0.6 - 0.4), 0.26, 0.08)
			for i in 5:  # bangs flicking out over the forehead
				var th := deg_to_rad(-44.0 + i * 22.0)
				_clump(Vector3(sin(th) * 0.13, 0.45, 0.1), Vector3(sin(th) * 0.6, -0.55, 0.9), 0.17, 0.06)
		Hair.LONG:
			for i in 9:  # long fall down the back past the shoulders
				var th := deg_to_rad(95.0 + i * 21.0)
				_clump(Vector3(sin(th) * 0.15, 0.36, cos(th) * 0.15), Vector3(sin(th) * 0.22, -1.0, cos(th) * 0.22 - 0.12), 0.95, 0.09)
			for s in [-1.0, 1.0]:  # side locks framing the face
				_clump(Vector3(0.16 * s, 0.36, 0.06), Vector3(0.25 * s, -1.0, 0.08), 0.62, 0.06)
				_clump(Vector3(0.16 * s, 0.34, -0.02), Vector3(0.2 * s, -1.0, -0.05), 0.75, 0.08)
			for i in 6:
				var th := deg_to_rad(-40.0 + i * 16.0)
				_clump(Vector3(sin(th) * 0.13, 0.45, 0.1), Vector3(sin(th) * 0.4, -0.6, 0.9), 0.15, 0.05)
		Hair.SPIKY:
			for i in 12:
				var th := deg_to_rad(i * 30.0 + 15.0)
				var front := cos(th) > 0.6
				var dir := Vector3(sin(th) * 0.7, 0.55, cos(th) * 0.7 - 0.25) if not front else Vector3(sin(th) * 0.4, -0.6, 0.8)
				_clump(Vector3(sin(th) * 0.14, 0.42, cos(th) * 0.14), dir, 0.27 if not front else 0.13, 0.08)
		Hair.FLAT:
			var top := Mat.sphere(head, 0.19, Vector3(0, 0.43, -0.02), hair)
			top.scale = Vector3(1.0, 0.45, 1.05)
			for s in [-1.0, 1.0]:
				Mat.box(head, Vector3(0.04, 0.12, 0.08), Vector3(0.155 * s, 0.25, 0.03), hair)  # sideburns

func _vloft(parent: Node3D, sections: Array, color: Color) -> MeshInstance3D:
	# sections: [height, forward offset, half width, half depth], height ascending
	var mi := MeshInstance3D.new()
	mi.mesh = Starfighter.loft(sections, 20, 12, 2.2)
	mi.basis = UPRIGHT
	mi.material_override = Mat.toon(color)
	parent.add_child(mi)
	return mi

func _process(delta: float) -> void:
	t += delta
	_blink -= delta
	var closed := _blink < 0.12 and _blink > 0.0
	if _blink < 0.0:
		_blink = randf_range(2.5, 5.0)
	for l in _lids:
		l.scale.y = 3.5 if closed else 1.0
	if auto_idle:
		animate(delta, 0.0, false)

func animate(delta: float, speed: float, airborne: bool) -> void:
	if speed > 0.1 and not airborne:
		phase += delta * speed * 1.75
	else:
		phase = lerp(phase, round(phase / PI) * PI, delta * 6.0)
	var s := sin(phase)
	var walk: float = clamp(speed / 3.0, 0.0, 1.0)
	for i in 2:
		var sg := -1.0 if i == 0 else 1.0
		var leg := s * sg
		hips[i].rotation.x = -leg * 0.55 * walk + (-0.6 if airborne else 0.0)
		knees[i].rotation.x = max(0.0, sin(phase * sg + 1.3) * sg) * 0.9 * walk + (1.0 if airborne else 0.0)
		shoulders[i].rotation.x = leg * 0.45 * walk + sin(t * 1.6 + i) * 0.02
		elbows[i].rotation.x = -0.25 - 0.25 * walk
	# breathing + walk bob + slight forward lean when moving
	torso.rotation.x = 0.08 * walk
	torso.scale.y = 1.0 + sin(t * 2.0) * 0.008
	body_root.position.y = abs(cos(phase)) * 0.05 * walk
	head.rotation.y = sin(t * 0.4) * 0.15 * (1.0 - walk)
