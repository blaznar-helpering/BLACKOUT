shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D leaf_tex : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
void vertex() {
    vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    float phase = world.x * 1.7 + world.z * 1.3 + world.y;
    VERTEX.x += sin(TIME * 1.6 + phase) * 0.07;
    VERTEX.y += sin(TIME * 2.3 + phase * 2.1) * 0.04;
    VERTEX.z += cos(TIME * 1.2 + phase) * 0.06;
}
void fragment() {
    vec4 leaf = texture(leaf_tex, UV);
    ALBEDO = leaf.rgb * tint.rgb;
    ALPHA = leaf.a;
    ALPHA_SCISSOR_THRESHOLD = 0.4;
    BACKLIGHT = leaf.rgb * 0.4;
}
