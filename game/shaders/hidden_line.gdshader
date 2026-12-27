shader_type spatial;
// See hidden_line.gdshaderinc.
render_mode world_vertex_coords, unshaded, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled;
stencil_mode read, write, compare_not_equal, 1;
#include "hidden_line.gdshaderinc"
