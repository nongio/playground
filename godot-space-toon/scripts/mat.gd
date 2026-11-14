## Shared material + mesh helpers so the whole scene uses one toon look.
class_name Mat
extends RefCounted

const TOON := preload("res://shaders/toon.gdshader")
const PAINTED := preload("res://shaders/toon_painted.gdshader")
static var _cache := {}
## While true, new materials are "background art" (painted, unlined in anime style).
static var painted := false

static func toon(color: Color, params := {}) -> ShaderMaterial:
	var key := str(color) + str(params) + str(painted)
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = PAINTED if painted else TOON
	m.set_shader_parameter("albedo", color)
	for k in params:
		m.set_shader_parameter(k, params[k])
	_cache[key] = m
	return m

## A unique (uncached) material, for things whose params get animated.
static func toon_unique(color: Color, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PAINTED if painted else TOON
	m.set_shader_parameter("albedo", color)
	for k in params:
		m.set_shader_parameter(k, params[k])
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

static func cyl(parent: Node3D, r: float, h: float, pos: Vector3, color: Color, segs := 20, top_r := -1.0, params := {}) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r if top_r < 0.0 else top_r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = segs
	c.rings = 1
	return mesh(parent, c, pos, color, params)

static func sphere(parent: Node3D, r: float, pos: Vector3, color: Color, params := {}, segs := 28, rings := 14) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = segs
	s.rings = rings
	return mesh(parent, s, pos, color, params)

static func dome(parent: Node3D, r: float, pos: Vector3, color: Color, params := {}) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r
	s.is_hemisphere = true
	s.radial_segments = 36
	s.rings = 10
	return mesh(parent, s, pos, color, params)

static func capsule(parent: Node3D, r: float, h: float, pos: Vector3, color: Color, params := {}) -> MeshInstance3D:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 20
	c.rings = 6
	return mesh(parent, c, pos, color, params)

static func torus(parent: Node3D, inner: float, outer: float, pos: Vector3, color: Color, params := {}) -> MeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 40
	t.ring_segments = 10
	return mesh(parent, t, pos, color, params)
