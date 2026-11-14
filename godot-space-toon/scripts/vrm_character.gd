## Loads a VRoid/VRM avatar at runtime with Godot's built-in glTF loader (a .vrm
## file is a glTF binary), restyles every material with our cel/ink toon shader,
## and drives its humanoid skeleton with the same procedural poses as Character
## (walk, idle stances, punch, kick). No third-party add-on needed.
## Set `vrm_path` (and optionally `height`, `idle`) before adding to the tree.
class_name VrmCharacter
extends Character

var vrm_path := ""
var skeleton: Skeleton3D
var _bones := {}            # humanoid name -> bone index
var _flip := Quaternion.IDENTITY   # model space -> our rig space (faces +Z)
var _arm_down := [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _hips_rest := Vector3.ZERO
var _model_scale := 1.0

const RIG_BONES := ["hips", "spine", "chest", "neck", "head",
	"rightUpperLeg", "rightLowerLeg", "rightFoot", "leftUpperLeg", "leftLowerLeg", "leftFoot",
	"rightUpperArm", "rightLowerArm", "rightHand", "leftUpperArm", "leftLowerArm", "leftHand"]

func _ready() -> void:
	t = randf() * 10.0
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_file(vrm_path, state)
	if err != OK:
		push_error("VrmCharacter: could not load %s (%d)" % [vrm_path, err])
		return
	var scene := doc.generate_scene(state)
	add_child(body_root)
	body_root.add_child(scene)
	skeleton = _find_skeleton(scene)
	if skeleton == null:
		push_error("VrmCharacter: no skeleton in %s" % vrm_path)
		return
	_map_humanoid(state)
	_restyle(scene)
	_measure_and_orient()

func _find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var s := _find_skeleton(c)
		if s:
			return s
	return null

## Read the VRM humanoid bone map (VRM 0.x or 1.0) from the glTF JSON.
func _map_humanoid(state: GLTFState) -> void:
	var ext: Dictionary = state.json.get("extensions", {})
	var pairs := []   # [humanoid name, node index]
	if ext.has("VRMC_vrm"):
		var hb: Dictionary = ext["VRMC_vrm"]["humanoid"]["humanBones"]
		for k in hb:
			pairs.append([k, int(hb[k]["node"])])
	elif ext.has("VRM"):
		for b in ext["VRM"]["humanoid"]["humanBones"]:
			pairs.append([b["bone"], int(b["node"])])
	var nodes := state.get_nodes()
	for p in pairs:
		var node: GLTFNode = nodes[p[1]]
		var idx := skeleton.find_bone(node.resource_name)
		if idx < 0:
			idx = skeleton.find_bone(String(node.resource_name).validate_node_name())
		if idx >= 0:
			_bones[p[0]] = idx
	if not _bones.has("chest") and _bones.has("upperChest"):
		_bones["chest"] = _bones["upperChest"]

## Swap every surface to our toon material, keeping the model's own textures.
func _restyle(n: Node) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var src := mi.get_active_material(i)
			var col := Color.WHITE
			var tex: Texture2D = null
			var cut := 0.0
			if src is BaseMaterial3D:
				col = src.albedo_color
				tex = src.albedo_texture
				if src.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
					cut = 0.5
			var m := ShaderMaterial.new()
			m.shader = Mat.TOON
			m.set_shader_parameter("albedo", col)
			if tex:
				m.set_shader_parameter("albedo_tex", tex)
			m.set_shader_parameter("alpha_cut", cut)
			m.set_shader_parameter("mid_tone", Color(0.93, 0.92, 0.97))
			mi.set_surface_override_material(i, m)
	for c in n.get_children():
		_restyle(c)

func _mesh_top(n: Node, xf: Transform3D) -> float:
	var top := 0.0
	if n is Node3D:
		xf = xf * (n as Node3D).transform
	if n is MeshInstance3D:
		var bb: AABB = xf * (n as MeshInstance3D).get_aabb()
		top = bb.end.y
	for c in n.get_children():
		top = max(top, _mesh_top(c, xf))
	return top

func _gpos(name: String) -> Vector3:
	return skeleton.get_bone_global_rest(_bones[name]).origin

func _measure_and_orient() -> void:
	# facing: a character facing +Z has its left leg on +X
	if _bones.has("leftUpperLeg") and _gpos("leftUpperLeg").x < _gpos("rightUpperLeg").x:
		_flip = Quaternion(Vector3.UP, PI)
		body_root.get_child(0).rotate_y(PI)   # turn the visual model to face +Z
	# scale so the model's real mesh height matches `height`
	var top := _mesh_top(body_root, Transform3D.IDENTITY)
	_model_scale = height / max(top, 0.01)
	body_root.scale = Vector3.ONE * _model_scale
	_hips_rest = skeleton.get_bone_pose_position(_bones["hips"])
	# arms rest in a T/A-pose: find the rotation that makes each upper arm hang down
	for i in 2:
		var side := "right" if i == 0 else "left"
		if _bones.has(side + "UpperArm") and _bones.has(side + "LowerArm"):
			var d := (_flip * (_gpos(side + "LowerArm") - _gpos(side + "UpperArm"))).normalized()
			_arm_down[i] = Quaternion(d, Vector3(0.12 * (1 if i == 1 else -1), -1, 0).normalized())

## Rotate a humanoid bone by `q` expressed in our rig space (model axes, +Z forward).
func _drive(name: String, q: Quaternion) -> void:
	if not _bones.has(name):
		return
	var idx: int = _bones[name]
	var qm := _flip.inverse() * q * _flip
	var parent := skeleton.get_bone_parent(idx)
	var rp := Quaternion.IDENTITY
	if parent >= 0:
		rp = skeleton.get_bone_global_rest(parent).basis.orthonormalized().get_rotation_quaternion()
	var l := skeleton.get_bone_rest(idx).basis.orthonormalized().get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(idx, rp.inverse() * qm * rp * l)

func _apply_pose(pose: Dictionary, bob: float, airborne: bool) -> void:
	if skeleton == null:
		return
	# index 0 = our rig's -X side = the character's right when facing +Z
	for i in 2:
		var side := "right" if i == 0 else "left"
		var h: Vector3 = pose["hip%d" % i] + Vector3(-0.6 if airborne else 0.0, 0, 0)
		var k: float = float(pose["knee%d" % i]) + (1.0 if airborne else 0.0)
		_drive(side + "UpperLeg", Quaternion.from_euler(h))
		_drive(side + "LowerLeg", Quaternion.from_euler(Vector3(k, 0, 0)))
		_drive(side + "Foot", Quaternion.from_euler(Vector3(-(h.x + k), 0, 0)))
		var d: Quaternion = _arm_down[i]
		_drive(side + "UpperArm", Quaternion.from_euler(pose["sh%d" % i]) * d)
		_drive(side + "LowerArm", d.inverse() * Quaternion.from_euler(Vector3(pose["el%d" % i], 0, 0)) * d)
	var tr: Vector3 = pose["torso"]
	_drive("spine", Quaternion.from_euler(tr * 0.6))
	_drive("chest", Quaternion.from_euler(tr * 0.4))
	_drive("head", Quaternion.from_euler(pose["head"]))
	if _bones.has("hips"):
		skeleton.set_bone_pose_position(_bones["hips"], _hips_rest + Vector3(0, bob / _model_scale * (height / 3.0), 0))
