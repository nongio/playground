// Cel objects: shaded by toon_common, and marked in the stencil so the ink
// pass always outlines them (in both styles).
shader_type spatial;
render_mode cull_back, ambient_light_disabled;
stencil_mode write, compare_always, 1;

#include "res://shaders/toon_common.gdshaderinc"
