## Shared material + mesh helpers so the whole scene uses one toon look.
class_name Mat
extends RefCounted

const TOON := preload("res://shaders/toon.gdshader")
static var _cache := {}

static func toon(color: Color, params := {}) -> ShaderMaterial:
	var key := str(color) + str(params)
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.set_shader_parameter("albedo", color)
	for k in params:
		m.set_shader_parameter(k, params[k])
	_cache[key] = m
	return m

static func mesh(parent: Node3D, m: Mesh, pos: Vector3, color: Color, params := {}) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = pos
	mi.material_override = toon(color, params)
	parent.add_child(mi)
	return mi

static func box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, params := {}) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return mesh(parent, b, pos, color, params)

static func cyl(parent: Node3D, r: float, h: float, pos: Vector3, color: Color, segs := 16) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = segs
	c.rings = 1
	return mesh(parent, c, pos, color)

static func sphere(parent: Node3D, r: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 24
	s.rings = 12
	return mesh(parent, s, pos, color)

static func capsule(parent: Node3D, r: float, h: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 20
	c.rings = 6
	return mesh(parent, c, pos, color)
