shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque;
varying vec3 world_pos;
void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
    float a = sin(world_pos.x * 1.3 + TIME * 1.4) + sin(world_pos.z * 0.8 - TIME * 1.1);
    float b = sin((world_pos.x + world_pos.z) * 2.1 - TIME * 1.9);
    vec3 n = normalize(vec3(a * 0.06 + b * 0.03, 1.0, b * 0.05 - a * 0.04));
    NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
    ALBEDO = vec3(0.025, 0.09, 0.11);
    ROUGHNESS = 0.08;
    SPECULAR = 0.6;
    ALPHA = 0.74;
}
