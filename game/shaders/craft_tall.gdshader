shader_type spatial;
// Dissolves where it stands between the camera and a toy. Only for tall things: it costs more.
render_mode world_vertex_coords, cull_disabled;
#define SEE_THROUGH
#include "craft_thing.gdshaderinc"
