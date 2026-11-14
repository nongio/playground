// Ink/film pass over background-art pixels (stencil != 1).
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
stencil_mode read, compare_not_equal, 1;

#include "res://shaders/ink_post_common.gdshaderinc"
