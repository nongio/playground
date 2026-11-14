## Fighting-game style human (think late-90s 3D fighters): heroic ~8-heads
## proportions, sculpted muscle volumes, big fists and boots, chunky hair
## locks, an angular face, bold colour blocking and strong idle poses
## (bouncing fight stance, arms crossed, hand on hip) plus punch/kick moves.
## Built from lofted parts on a joint rig. Faces +Z, feet on y = 0.
## Set the vars below before adding to the tree.
class_name Character
extends Node3D

enum Hair { WILD, LONG, SPIKY, BALD_BEARD, FLAT }
enum Idle { RELAXED, FIGHT, ARMS_CROSSED, HAND_ON_HIP }

var height := 3.0
var bulk := 1.0               # 1.4 = heavyweight
var female := false
var hair_style := Hair.WILD
var idle := Idle.RELAXED
var hair := Color("2e2328")
var skin := Color("f1c9aa")
var eye_color := Color("3a2a22")
var suit := Color("eef0f4")       # base bodysuit / trousers
var vest := Color("2f86e0")       # padded vest / coat
var vest_pad := Color("8cc8f0")   # quilted pads / laced panel
var collar := Color("e0503a")
var gloves := Color("26304a")
var boots := Color("26304a")
var belt := Color("1c2030")
var long_coat := false
var bare_arms := false
var auto_idle := true             # animate by itself (NPCs)
var hold_attack := false          # debug: freeze an attack at its peak

var body_root := Node3D.new()
var torso := Node3D.new()
var head := Node3D.new()
var hips: Array[Node3D] = []
var knees: Array[Node3D] = []
var ankles: Array[Node3D] = []
var shoulders: Array[Node3D] = []
var elbows: Array[Node3D] = []
var phase := 0.0
var t := 0.0
var stance := 0.0      # 0 = walking, 1 = idle pose fully applied
var attack_kind := ""
var attack_t := 0.0
var _blink := 2.0
var _lids: Array[MeshInstance3D] = []
var _base_shoulder_z := 0.12

const UPRIGHT := Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0))
const ATTACK_TIME := {"punch": 0.32, "kick": 0.5}

func _ready() -> void:
	body_root.scale = Vector3.ONE * height / 3.0
	add_child(body_root)
	t = randf() * 10.0
	var w := bulk
	var f := female
	var arm_col := skin if bare_arms else suit

	# ---------------- legs: hip -> knee -> ankle
	var hipw := (0.215 if f else 0.2) * w
	for s in [-1.0, 1.0]:
		var hip := _joint(body_root, Vector3((0.118 if f else 0.13) * s * w, 1.56, 0))
		hips.append(hip)
		var tw := 0.9 if f else 1.0
		_vloft(hip, [[-0.72, 0.0, 0.068 * w, 0.075 * w], [-0.55, 0.018, 0.088 * w * tw, 0.1 * w],
			[-0.3, 0.022, 0.1 * w * tw, 0.115 * w], [-0.05, 0.0, 0.105 * w * tw, 0.118 * w], [0.06, 0.0, 0.095 * w, 0.105 * w]], suit)
		var knee := _joint(hip, Vector3(0, -0.72, 0))
		knees.append(knee)
		_vloft(knee, [[-0.7, 0.0, 0.05 * w, 0.055 * w], [-0.45, -0.015, 0.068 * w, 0.075 * w],
			[-0.2, -0.022, 0.08 * w, 0.09 * w], [0.04, 0.0, 0.075 * w, 0.078 * w]], suit)
		# chunky boot shaft with a turned-down cuff
		_vloft(knee, [[-0.72, 0.01, 0.075 * w, 0.085 * w], [-0.5, 0.0, 0.08 * w, 0.09 * w], [-0.28, -0.01, 0.092 * w, 0.1 * w]], boots)
		Mat.box(knee, Vector3(0.2 * w, 0.06, 0.22 * w), Vector3(0, -0.27, -0.005), boots.lightened(0.18))
		var ankle := _joint(knee, Vector3(0, -0.7, 0))
		ankles.append(ankle)
		Mat.box(ankle, Vector3(0.16 * w, 0.13, 0.34 * w), Vector3(0, -0.075, 0.08), boots)
		Mat.box(ankle, Vector3(0.17 * w, 0.05, 0.36 * w), Vector3(0, -0.125, 0.085), boots.darkened(0.35))  # sole

	# ---------------- pelvis
	_vloft(body_root, [[1.4, 0.0, hipw * 0.92, 0.13 * w], [1.58, 0.0, hipw, 0.14 * w], [1.84, 0.0, (0.15 if f else 0.17) * w, 0.12 * w]], suit)

	# ---------------- torso (pivot at the waist so it can twist and lean)
	torso.position = Vector3(0, 1.82, 0)
	body_root.add_child(torso)
	var waist := (0.14 if f else 0.17) * w
	var shw := (0.2 if f else 0.27) * w
	var body_sections := [[-0.08, 0.0, waist, 0.12 * w], [0.12, 0.01, waist * 1.15, 0.13 * w]]
	if f:
		body_sections += [[0.3, 0.035, 0.19 * w, 0.15 * w], [0.4, 0.05, 0.2 * w, 0.16 * w], [0.52, 0.01, 0.19 * w, 0.125 * w]]
	else:
		body_sections += [[0.3, 0.025, 0.25 * w, 0.15 * w], [0.42, 0.035, 0.265 * w, 0.158 * w], [0.54, 0.01, 0.27 * w, 0.14 * w]]
	body_sections += [[0.63, -0.005, shw * 0.82, 0.12 * w], [0.7, 0.0, 0.09 * w, 0.08 * w]]
	_vloft(torso, body_sections, suit)
	# trapezius slope from neck to shoulders: the classic fighter silhouette
	var trap := Mat.sphere(torso, 0.1, Vector3(0, 0.62, -0.025), suit, {}, 16, 8)
	trap.scale = Vector3((1.4 if f else 2.3) * w, 0.62, 1.05 * w)

	# belt with a big buckle
	var bt := Mat.torus(torso, waist * 0.98, waist * 1.14, Vector3(0, 0.0, 0), belt)
	bt.scale = Vector3(1, 0.7, 0.13 * w / waist * 1.08)
	Mat.box(torso, Vector3(0.13, 0.1, 0.04), Vector3(0, 0.0, 0.135 * w), Color("e8c24a"))

	# padded vest / long coat with colour-blocked panels
	var vb := -0.5 if long_coat else -0.02
	var vw := 1.12
	var vest_sections := [[vb, 0.0, (hipw * 1.2 if long_coat else waist * vw), 0.15 * w]]
	for sec in body_sections.slice(1, body_sections.size() - 1):
		vest_sections.append([sec[0], sec[1], sec[2] * vw, sec[3] * 1.12])
	vest_sections.append([0.68, 0.0, 0.16 * w, 0.12 * w])
	_vloft(torso, vest_sections, vest)
	if not f:
		for s in [-1.0, 1.0]:
			for r in 2:
				var pad := Mat.box(torso, Vector3(0.11 * w, 0.13, 0.05), Vector3(0.13 * s * w, 0.43 - r * 0.17, 0.165 * w + 0.025), vest_pad)
				pad.rotation.y = -0.3 * s
	Mat.box(torso, Vector3(0.075, 0.62, 0.03), Vector3(0, 0.3, (0.2 if f else 0.18) * w + 0.012), vest_pad)
	for i in 5:
		Mat.box(torso, Vector3(0.11, 0.02, 0.03), Vector3(0, 0.07 + i * 0.12, (0.21 if f else 0.19) * w + 0.016), Color("f4f2ea"))
	# side colour-block panels
	for s in [-1.0, 1.0]:
		var side := Mat.box(torso, Vector3(0.03, 0.42, 0.18 * w), Vector3((waist * 1.25 + 0.03) * s, 0.22, 0), vest_pad.darkened(0.15))
		side.rotation.z = -0.18 * s
	# high collar: vest outside, coloured inside
	Mat.cyl(torso, 0.13 * w, 0.2, Vector3(0, 0.79, 0), vest, 16, 0.155 * w)
	Mat.cyl(torso, 0.1 * w, 0.22, Vector3(0, 0.8, 0.008), collar, 16, 0.118 * w)

	# ---------------- arms: shoulder -> elbow -> fist
	for s in [-1.0, 1.0]:
		var sh := _joint(torso, Vector3((shw * 0.92 + 0.04) * s, 0.55, 0))
		sh.rotation.z = _base_shoulder_z * s
		shoulders.append(sh)
		# deltoid: rounded cap, or a shoulder pad over the vest
		var delt := Mat.sphere(sh, (0.085 if f else 0.105) * w, Vector3(0.015 * s, 0.0, 0), skin if bare_arms else vest, {}, 16, 8)
		delt.scale = Vector3(1.0, 0.95, 1.05)
		var am := 0.82 if f else 1.0
		_vloft(sh, [[-0.5, 0.0, 0.05 * w, 0.052 * w], [-0.32, 0.014, 0.068 * w * am, 0.072 * w * am],
			[-0.14, 0.008, 0.078 * w * am, 0.078 * w * am], [0.03, 0.0, 0.08 * w * am, 0.08 * w]], arm_col)
		var el := _joint(sh, Vector3(0, -0.5, 0))
		elbows.append(el)
		_vloft(el, [[-0.44, 0.0, 0.043 * w, 0.04 * w], [-0.26, 0.0, 0.056 * w * am, 0.052 * w],
			[-0.08, 0.004, 0.066 * w * am, 0.06 * w], [0.03, 0.0, 0.056 * w, 0.056 * w]], arm_col)
		# gauntlet glove up the forearm + a big squared fist
		_vloft(el, [[-0.46, 0.0, 0.054 * w, 0.052 * w], [-0.3, 0.0, 0.064 * w, 0.06 * w], [-0.18, 0.0, 0.072 * w, 0.068 * w]], gloves)
		Mat.box(el, Vector3(0.16 * w, 0.04, 0.15 * w), Vector3(0, -0.19, 0), gloves.lightened(0.2))
		Mat.box(el, Vector3(0.1 * w, 0.13, 0.12 * w), Vector3(0, -0.53, 0.005), gloves)
		Mat.box(el, Vector3(0.105 * w, 0.045, 0.06), Vector3(0, -0.58, 0.05 * w), gloves.lightened(0.12))  # knuckles
		Mat.box(el, Vector3(0.04, 0.07, 0.05), Vector3(-0.055 * s * w, -0.5, 0.04), gloves)  # thumb

	# ---------------- head
	head.position = Vector3(0, 0.82, 0.0)
	torso.add_child(head)
	Mat.cyl(head, (0.06 if f else 0.075) * w, 0.2, Vector3(0, -0.05, 0), skin, 12)
	_build_head()

func _joint(parent: Node3D, pos: Vector3) -> Node3D:
	var j := Node3D.new()
	j.position = pos
	parent.add_child(j)
	return j

func _vloft(parent: Node3D, sections: Array, color: Color, expo := 2.2) -> MeshInstance3D:
	# sections: [height, forward offset, half width, half depth], height ascending
	var mi := MeshInstance3D.new()
	mi.mesh = Starfighter.loft(sections, 18, 12, expo)
	mi.basis = UPRIGHT
	mi.material_override = Mat.toon(color)
	parent.add_child(mi)
	return mi

# ---------------------------------------------------------------- head & face

func _build_head() -> void:
	var f := female
	# angular fighter skull: forward chin, squared jaw, cheekbones, cranium
	var jaw := 0.1 if f else 0.125
	_vloft(head, [[0.04, 0.075, 0.035, 0.03], [0.08, 0.055, jaw * 0.75, 0.085], [0.14, 0.025, jaw, 0.125],
		[0.21, 0.005, 0.14, 0.15], [0.28, -0.005, 0.145, 0.16], [0.35, -0.02, 0.14, 0.16],
		[0.42, -0.03, 0.11, 0.13], [0.47, -0.035, 0.03, 0.03]], skin, 2.0 if f else 2.6)
	var dark := Color("17121c")
	if not f:  # brow ridge throws the eyes into shadow
		var ridge := Mat.box(head, Vector3(0.23, 0.035, 0.05), Vector3(0, 0.305, 0.128), skin)
		ridge.rotation.x = -0.3
	for s in [-1.0, 1.0]:
		var white := Mat.sphere(head, 0.034, Vector3(0.058 * s, 0.272, 0.138), Color("fbfaf6"), {}, 10, 6)
		white.scale = Vector3(1.35, 0.7 if f else 0.5, 0.35)
		white.rotation.z = 0.12 * s
		var iris := Mat.sphere(head, 0.021, Vector3(0.054 * s, 0.271, 0.148), eye_color, {}, 10, 6)
		iris.scale = Vector3(0.9, 1.15, 0.4)
		var lid := Mat.box(head, Vector3(0.088, 0.016, 0.03), Vector3(0.058 * s, 0.29, 0.142), dark)
		lid.rotation.z = 0.14 * s
		_lids.append(lid)
		if f:  # lashes flick
			var lash := Mat.box(head, Vector3(0.03, 0.012, 0.02), Vector3(0.1 * s, 0.296, 0.13), dark)
			lash.rotation.z = 0.6 * s
		# thick, fierce brows angled down toward the nose
		var brow := Mat.box(head, Vector3(0.09, 0.016 if f else 0.026, 0.03), Vector3(0.062 * s, 0.322, 0.142), hair.darkened(0.35))
		brow.rotation.z = (-0.06 if f else 0.3) * s
		var ear := Mat.sphere(head, 0.045, Vector3(0.148 * s, 0.24, -0.01), skin, {}, 10, 6)
		ear.scale = Vector3(0.4, 1.0, 0.65)
	var nose := Mat.cyl(head, 0.024, 0.09, Vector3(0, 0.215, 0.158), skin, 3, 0.0)
	nose.rotation.x = PI * 0.5 + 0.55
	Mat.box(head, Vector3(0.022, 0.07, 0.03), Vector3(0, 0.245, 0.15), skin)  # nose bridge
	Mat.box(head, Vector3(0.06 if f else 0.075, 0.012, 0.02), Vector3(0, 0.135, 0.135), Color("9a4a4a") if f else Color("6a3a3a"))
	_build_hair()

## A flattened four-sided "lock" of hair: chunky, low-poly, reads well in silhouette.
func _lock(at: Vector3, dir: Vector3, length: float, width: float, flat := 0.45) -> void:
	var d := dir.normalized()
	var out := (at - Vector3(0, 0.26, -0.02)).normalized()
	var x := d.cross(out)
	if x.length_squared() < 1e-4:
		x = d.cross(Vector3.FORWARD)
	x = x.normalized()
	var z := x.cross(d).normalized()
	var mi := Mat.cyl(head, width, length, Vector3.ZERO, hair, 4, 0.0)
	mi.basis = Basis(x, d, z) * Basis.from_scale(Vector3(1.0, 1.0, flat))
	mi.position = at + d * length * 0.5

func _build_hair() -> void:
	if hair_style == Hair.BALD_BEARD:
		var beard := Mat.sphere(head, 0.12, Vector3(0, 0.1, 0.06), hair, {}, 12, 8)
		beard.scale = Vector3(1.15, 0.85, 0.9)
		var stache := Mat.box(head, Vector3(0.15, 0.035, 0.05), Vector3(0, 0.165, 0.14), hair)
		stache.rotation.x = -0.2
		for s in [-1.0, 1.0]:
			_lock(Vector3(0.05 * s, 0.17, 0.14), Vector3(0.6 * s, -1.0, 0.1), 0.12, 0.04)
		return
	var cap := Mat.sphere(head, 0.165, Vector3(0, 0.36, -0.035), hair, {}, 16, 10)
	cap.scale = Vector3(1.04, 0.72, 1.1)
	match hair_style:
		Hair.WILD:
			# big swept-back spikes: the hero silhouette
			for i in 6:
				var a := -0.8 + i * 0.32
				_lock(Vector3(sin(a) * 0.1, 0.43, 0.06 - abs(a) * 0.03), Vector3(sin(a) * 0.6, 0.38, -0.95), 0.42 - abs(a) * 0.08, 0.08)
			for i in 6:
				var th := deg_to_rad(110.0 + i * 28.0)
				_lock(Vector3(sin(th) * 0.13, 0.36, cos(th) * 0.13), Vector3(sin(th) * 0.9, -0.15, cos(th) * 0.7 - 0.4), 0.3, 0.075)
			for i in 2:  # a couple of loose strands off the forehead
				var a := -0.45 + i * 0.7
				_lock(Vector3(sin(a) * 0.09, 0.43, 0.12), Vector3(sin(a) * 0.9 + 0.2, -0.45, 0.6), 0.14, 0.04)
		Hair.LONG:
			for i in 7:  # long fall down the back
				var th := deg_to_rad(110.0 + i * 23.0)
				_lock(Vector3(sin(th) * 0.14, 0.38, cos(th) * 0.14), Vector3(sin(th) * 0.18, -1.0, cos(th) * 0.18 - 0.1), 0.95, 0.09)
			for s in [-1.0, 1.0]:  # curtains framing the face
				_lock(Vector3(0.14 * s, 0.38, 0.07), Vector3(0.18 * s, -1.0, 0.04), 0.62, 0.07)
				_lock(Vector3(0.155 * s, 0.37, -0.01), Vector3(0.22 * s, -1.0, -0.06), 0.8, 0.085)
			for i in 5:  # swept bangs
				var a := -0.6 + i * 0.3
				_lock(Vector3(sin(a) * 0.11, 0.45, 0.1), Vector3(sin(a) * 0.3 + 0.25, -0.75, 0.75), 0.17, 0.05)
		Hair.SPIKY:
			for i in 11:
				var th := deg_to_rad(i * 33.0 + 10.0)
				var front := cos(th) > 0.6
				var dir := Vector3(sin(th) * 0.7, 0.6, cos(th) * 0.6 - 0.3) if not front else Vector3(sin(th) * 0.4, -0.5, 0.85)
				_lock(Vector3(sin(th) * 0.13, 0.42, cos(th) * 0.13), dir, 0.24 if not front else 0.13, 0.07)
		Hair.FLAT:
			var top := Mat.sphere(head, 0.18, Vector3(0, 0.44, -0.03), hair, {}, 16, 8)
			top.scale = Vector3(1.0, 0.45, 1.05)

# ---------------------------------------------------------------- animation

func attack(kind: String) -> void:
	if attack_kind == "" and ATTACK_TIME.has(kind):
		attack_kind = kind
		attack_t = 0.0

func _process(delta: float) -> void:
	t += delta
	_blink -= delta
	if _blink < 0.0:
		_blink = randf_range(2.5, 5.0)
	var closed := _blink < 0.12
	for l in _lids:
		l.scale.y = 3.2 if closed else 1.0
	if auto_idle:
		animate(delta, 0.0, false)

func animate(delta: float, speed: float, airborne: bool) -> void:
	var walk: float = clamp(speed / 3.0, 0.0, 1.0)
	if speed > 0.1 and not airborne:
		phase += delta * speed * 1.75
	else:
		phase = lerp(phase, round(phase / PI) * PI, delta * 6.0)
	stance = move_toward(stance, 0.0 if (walk > 0.05 or airborne) else 1.0, delta * 4.0)
	var s := sin(phase)

	# --- walk base pose
	var p := {}
	for i in 2:
		var sg := -1.0 if i == 0 else 1.0
		p["hip%d" % i] = Vector3(-s * sg * 0.55 * walk, 0, 0.03 * sg)
		p["knee%d" % i] = max(0.0, sin(phase * sg + 1.3) * sg) * 0.9 * walk
		p["sh%d" % i] = Vector3(s * sg * 0.45 * walk, 0, _base_shoulder_z * sg)
		p["el%d" % i] = -0.2 - 0.35 * walk
	p["torso"] = Vector3(0.08 * walk, 0, 0)
	p["head"] = Vector3(0, sin(t * 0.4) * 0.12, 0)
	var walk_bob: float = abs(cos(phase)) * 0.05 * walk
	var idle_bob := 0.0

	# --- idle pose, blended in by `stance`
	var q := p.duplicate()
	match idle:
		Idle.FIGHT:
			var bounce := sin(t * 5.5)
			q["hip0"] = Vector3(-0.42, 0, -0.12)
			q["hip1"] = Vector3(0.22, 0, 0.14)
			q["knee0"] = 0.5 + bounce * 0.05
			q["knee1"] = 0.55 + bounce * 0.05
			q["sh0"] = Vector3(-1.05, 0, 0.32)
			q["sh1"] = Vector3(-0.75, 0, -0.38)
			q["el0"] = -1.85
			q["el1"] = -2.15
			q["torso"] = Vector3(0.14, 0.42, 0)
			q["head"] = Vector3(0.05, -0.38, 0)
			idle_bob = -0.13 + bounce * 0.025
		Idle.ARMS_CROSSED:
			q["hip0"] = Vector3(0, 0, -0.07)
			q["hip1"] = Vector3(0, 0, 0.07)
			q["sh0"] = Vector3(-0.55, 0, 0.55)
			q["sh1"] = Vector3(-0.6, 0, -0.5)
			q["el0"] = -1.9
			q["el1"] = -1.95
			q["torso"] = Vector3(-0.04, 0, 0)
			q["head"] = Vector3(-0.08, sin(t * 0.3) * 0.15, 0)
		Idle.HAND_ON_HIP:
			q["hip0"] = Vector3(0.05, 0, -0.04)
			q["hip1"] = Vector3(-0.05, 0, 0.12)
			q["knee1"] = 0.18
			q["sh1"] = Vector3(0.05, 0, 0.75)
			q["el1"] = -1.6
			q["torso"] = Vector3(0, 0, -0.06 + sin(t * 1.2) * 0.01)
			q["head"] = Vector3(0, 0.15 + sin(t * 0.5) * 0.1, 0.08)
		Idle.RELAXED:
			q["hip0"] = Vector3(0, 0, -0.06)
			q["hip1"] = Vector3(0, 0, 0.06 + sin(t * 0.7) * 0.02)
	var pose := {}
	for k in p:
		if p[k] is Vector3:
			pose[k] = (p[k] as Vector3).lerp(q[k], stance)
		else:
			pose[k] = lerp(float(p[k]), float(q[k]), stance)
	var bob: float = lerp(walk_bob, idle_bob, stance)

	# --- attacks override the rear arm / leg: whip out fast, ease back
	if attack_kind != "":
		var dur: float = ATTACK_TIME[attack_kind]
		attack_t = dur * 0.3 if hold_attack else attack_t + delta
		var u: float = clamp(attack_t / dur, 0.0, 1.0)
		var k: float = (u / 0.3) if u < 0.3 else (1.0 - ease((u - 0.3) / 0.7, 2.0))
		if attack_kind == "punch":
			pose["sh1"] = (pose["sh1"] as Vector3).lerp(Vector3(-1.6, 0, -0.05), k)
			pose["el1"] = lerp(float(pose["el1"]), -0.05, k)
			pose["sh0"] = (pose["sh0"] as Vector3).lerp(Vector3(-0.6, 0, 0.3), k)
			pose["el0"] = lerp(float(pose["el0"]), -2.2, k)
			pose["torso"] = (pose["torso"] as Vector3).lerp(Vector3(0.1, -0.35, 0), k)
		else:
			pose["hip1"] = (pose["hip1"] as Vector3).lerp(Vector3(-1.45, 0, 0.1), k)
			pose["knee1"] = lerp(float(pose["knee1"]), 0.05, k)
			pose["hip0"] = (pose["hip0"] as Vector3).lerp(Vector3(0.1, 0, -0.08), k)
			pose["knee0"] = lerp(float(pose["knee0"]), 0.25, k)
			pose["torso"] = (pose["torso"] as Vector3).lerp(Vector3(-0.3, 0.3, 0), k)
			pose["sh0"] = (pose["sh0"] as Vector3).lerp(Vector3(-0.9, 0, 0.4), k)
			pose["el0"] = lerp(float(pose["el0"]), -2.0, k)
			pose["sh1"] = (pose["sh1"] as Vector3).lerp(Vector3(0.6, 0, -0.5), k)
		if u >= 1.0:
			attack_kind = ""

	# --- apply, keeping feet flat on the floor
	for i in 2:
		var h: Vector3 = pose["hip%d" % i]
		hips[i].rotation = h + Vector3(-0.6 if airborne else 0.0, 0, 0)
		knees[i].rotation.x = float(pose["knee%d" % i]) + (1.0 if airborne else 0.0)
		ankles[i].rotation.x = -(hips[i].rotation.x + knees[i].rotation.x)
		shoulders[i].rotation = pose["sh%d" % i]
		elbows[i].rotation.x = pose["el%d" % i]
	torso.rotation = pose["torso"]
	torso.scale.y = 1.0 + sin(t * 2.0) * 0.008
	head.rotation = pose["head"]
	body_root.position.y = bob
