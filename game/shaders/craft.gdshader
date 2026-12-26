shader_type spatial;
// What can be seen from behind has a second side of its own (CraftBacks): painting every inside first cost phones an eighth of the picture.
render_mode world_vertex_coords, cull_back;
#include "craft_thing.gdshaderinc"
