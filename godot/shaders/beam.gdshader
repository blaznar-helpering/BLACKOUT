shader_type spatial;
// A soft shaft of light. The quad turns around its own long axis to face the camera.
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform vec3 color : source_color = vec3(1.0, 0.9, 0.65);
uniform float power = 0.1;
varying float distance_fade;
void vertex() {
    vec3 origin = MODEL_MATRIX[3].xyz;
    vec3 axis = normalize(MODEL_MATRIX[1].xyz);
    float width = length(MODEL_MATRIX[0].xyz);
    float length_y = length(MODEL_MATRIX[1].xyz);
    vec3 side = normalize(cross(axis, INV_VIEW_MATRIX[3].xyz - origin));
    vec3 world = origin + side * VERTEX.x * width + axis * VERTEX.y * length_y;
    float d = length(world - INV_VIEW_MATRIX[3].xyz);
    distance_fade = smoothstep(1.5, 7.0, d) * (1.0 - smoothstep(45.0, 90.0, d));
    POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}
void fragment() {
    float across = 1.0 - abs(UV.x * 2.0 - 1.0);
    float along = smoothstep(0.0, 0.25, UV.y) * (1.0 - smoothstep(0.65, 1.0, UV.y));
    float drift = 0.8 + 0.2 * sin(TIME * 0.7 + UV.x * 9.0 + UV.y * 3.0);
    ALBEDO = color * across * across * along * drift * distance_fade * power;
}
