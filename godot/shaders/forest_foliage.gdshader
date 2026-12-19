shader_type spatial;
render_mode cull_disabled;
uniform vec4 leaf_color : source_color = vec4(0.12,0.34,0.19,1.0);
uniform float wind_strength : hint_range(0.0,0.3) = 0.06;
void vertex() {
    float sway = sin(TIME * 1.2 + MODEL_MATRIX[3].x * 0.7 + MODEL_MATRIX[3].z * 0.5);
    VERTEX.x += sway * wind_strength * UV.y;
}
void fragment() {
    ALBEDO = leaf_color.rgb;
    ROUGHNESS = 0.82;
}
