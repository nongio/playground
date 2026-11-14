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
var head_mat: ShaderMaterial
var head_scale := 1.12           # VRoid-ish: slightly larger head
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
	Mat.cyl(torso, 0.13 * w, 0.13, Vector3(0, 0.76, 0), vest, 16, 0.15 * w)
	Mat.cyl(torso, 0.1 * w, 0.15, Vector3(0, 0.765, 0.008), collar, 16, 0.115 * w)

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
	head.position = Vector3(0, 0.85, 0.0)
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
	head.scale = Vector3.ONE * head_scale
	# soft anime skull: small chin, smooth cheeks, round cranium
	var jaw := 0.1 if f else 0.115
	head_mat = Mat.toon_unique(skin, {"face": 1.0, "iris_color": eye_color, "lash_color": Color("1c1018"),
		"brow_color": hair.darkened(0.35), "brow_tilt": 0.0 if f else 0.35, "blush": 0.6 if f else 0.0,
		"face_geo": Vector4(0.068, 0.25, 0.048 if f else 0.044, 0.062 if f else 0.05)})
	var hm := MeshInstance3D.new()
	hm.mesh = Starfighter.loft([[0.04, 0.06, 0.03, 0.03], [0.08, 0.05, jaw * 0.72, 0.09], [0.15, 0.03, jaw, 0.13],
		[0.22, 0.012, 0.142, 0.152], [0.29, 0.0, 0.15, 0.16], [0.36, -0.015, 0.145, 0.16],
		[0.43, -0.03, 0.115, 0.135], [0.48, -0.035, 0.03, 0.03]], 28, 20, 2.0)
	hm.basis = UPRIGHT
	hm.material_override = head_mat
	head.add_child(hm)
	for s in [-1.0, 1.0]:
		var ear := Mat.sphere(head, 0.04, Vector3(0.148 * s, 0.23, -0.01), skin, {}, 10, 6)
		ear.scale = Vector3(0.4, 1.0, 0.65)
	_build_hair()

## A smooth, tapered, slightly flattened hair strand along a cubic bezier.
static func strand_mesh(cp: Array, width: float, ratio: float, out: Vector3, segs := 10, sides := 7) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := []
	var nrows := []
	var n_prev := out
	for i in segs + 1:
		var u := float(i) / segs
		var v := 1.0 - u
		var pos: Vector3 = v * v * v * cp[0] + 3.0 * v * v * u * cp[1] + 3.0 * v * u * u * cp[2] + u * u * u * cp[3]
		var tan: Vector3 = (3.0 * v * v * (cp[1] - cp[0]) + 6.0 * v * u * (cp[2] - cp[1]) + 3.0 * u * u * (cp[3] - cp[2])).normalized()
		var n := n_prev - tan * n_prev.dot(tan)
		if n.length_squared() < 1e-6:
			n = tan.cross(Vector3.RIGHT)
		n = n.normalized()
		n_prev = n
		var b := tan.cross(n)
		var w := width * (1.0 - pow(u, 1.7)) + 0.003
		var th := w * ratio
		var row := []
		var nrow := []
		for k in sides:
			var a := TAU * k / sides
			row.append(pos + b * cos(a) * w + n * sin(a) * th)
			nrow.append((b * cos(a) / w + n * sin(a) / th).normalized())
		rows.append(row)
		nrows.append(nrow)
	for i in segs:
		for k in sides:
			var k2 := (k + 1) % sides
			Starfighter._tri(st, rows[i][k], rows[i + 1][k], rows[i][k2], nrows[i][k], nrows[i + 1][k], nrows[i][k2])
			Starfighter._tri(st, rows[i][k2], rows[i + 1][k], rows[i + 1][k2], nrows[i][k2], nrows[i + 1][k], nrows[i + 1][k2])
	return st.commit()

const HC := Vector3(0, 0.29, -0.025)   # head centre for hair placement
const HR := 0.168

func _scalp(th: float, ph: float) -> Vector3:
	return HC + HR * Vector3(sin(ph) * sin(th), cos(ph), sin(ph) * cos(th))

## Add a strand rooted on the scalp at (th, ph): hangs `length` down, puffs out by
## `puff`, and its tip is pushed by `sweep`.
func _strand(th: float, ph: float, length: float, width: float, sweep: Vector3, puff := 0.07, ratio := 0.32) -> void:
	var root := _scalp(th, ph)
	var out := (root - HC).normalized()
	var flat_out := Vector3(out.x, 0, out.z).normalized() if Vector2(out.x, out.z).length() > 0.05 else Vector3.BACK
	var cp := [root - out * 0.03, root + out * puff + Vector3(0, 0.02, 0),
		root + flat_out * (puff + 0.03) + Vector3(0, -length * 0.5, 0) + sweep * 0.5,
		root + flat_out * (puff * 0.6) + Vector3(0, -length, 0) + sweep]
	var mi := MeshInstance3D.new()
	mi.mesh = strand_mesh(cp, width, ratio, out)
	mi.material_override = Mat.toon(hair, {"mid_tone": Color(0.9, 0.9, 0.96), "mid_threshold": 0.45})
	head.add_child(mi)

func _build_hair() -> void:
	if hair_style == Hair.BALD_BEARD:
		var beard := Mat.sphere(head, 0.115, Vector3(0, 0.1, 0.055), hair, {}, 16, 10)
		beard.scale = Vector3(1.15, 0.8, 0.9)
		var stache := Mat.capsule(head, 0.022, 0.16, Vector3(0, 0.155, 0.135), hair)
		stache.rotation.z = PI * 0.5
		return
	var cap := Mat.sphere(head, 0.168, Vector3(0, 0.355, -0.035), hair, {"mid_tone": Color(0.9, 0.9, 0.96), "mid_threshold": 0.45}, 24, 14)
	cap.scale = Vector3(1.05, 0.74, 1.1)
	match hair_style:
		Hair.LONG:
			for i in 11:  # long curtain down the back
				var th := deg_to_rad(95.0 + i * 17.0)
				_strand(th, deg_to_rad(68.0), 0.95 + 0.05 * sin(i * 1.7), 0.075, Vector3(sin(th) * 0.04, 0, -0.04))
			for s in [-1.0, 1.0]:  # side locks framing the face
				_strand(deg_to_rad(68.0) * s, deg_to_rad(62.0), 0.62, 0.055, Vector3(0.02 * s, 0, 0.05), 0.04)
				_strand(deg_to_rad(82.0) * s, deg_to_rad(66.0), 0.7, 0.06, Vector3(0.03 * s, 0, 0.0), 0.05)
			for i in 6:  # wispy bangs that stop at the brows
				var th := deg_to_rad(-42.0 + i * 16.8)
				_strand(th, deg_to_rad(36.0), 0.11, 0.045, Vector3(sin(th) * 0.03 + 0.012, 0, 0.03), 0.04)
		Hair.WILD:
			for i in 9:  # swept-back, flicked-out layers
				var th := deg_to_rad(80.0 + i * 25.0)
				_strand(th, deg_to_rad(62.0), 0.28, 0.07, Vector3(sin(th) * 0.16, 0.12, cos(th) * 0.14 - 0.1), 0.08, 0.4)
			for i in 5:  # top strands swept up and back
				var th := deg_to_rad(-50.0 + i * 25.0)
				_strand(th, deg_to_rad(22.0), -0.06, 0.07, Vector3(sin(th) * 0.12, 0.08, -0.3), 0.06, 0.4)
			for i in 5:  # bangs
				var th := deg_to_rad(-40.0 + i * 20.0)
				_strand(th, deg_to_rad(38.0), 0.12, 0.048, Vector3(sin(th) * 0.06, 0, 0.035), 0.04)
		Hair.SPIKY:
			for i in 10:
				var th := deg_to_rad(i * 36.0 + 18.0)
				var front := cos(th) > 0.55
				if front:
					_strand(th, deg_to_rad(40.0), 0.1, 0.045, Vector3(sin(th) * 0.05, 0, 0.04), 0.04)
				else:
					_strand(th, deg_to_rad(45.0), -0.1, 0.065, Vector3(sin(th) * 0.14, 0.06, cos(th) * 0.12 - 0.06), 0.07, 0.45)
		Hair.FLAT:
			var top := Mat.sphere(head, 0.18, Vector3(0, 0.44, -0.03), hair, {}, 20, 10)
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
	if head_mat:
		head_mat.set_shader_parameter("eye_open", 0.0 if _blink < 0.12 else 1.0)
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

	_apply_pose(pose, bob, airborne)

## Push a computed pose onto the rig. VrmCharacter overrides this to drive bones.
func _apply_pose(pose: Dictionary, bob: float, airborne: bool) -> void:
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
