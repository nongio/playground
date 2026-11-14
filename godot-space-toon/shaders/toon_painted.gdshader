// Background-art objects: identical in cartoon style, but in anime style they
// get brushy soft shading and the ink pass skips them (no stencil written).
shader_type spatial;
render_mode cull_back, ambient_light_disabled;

#define PAINTED
#include "res://shaders/toon_common.gdshaderinc"
