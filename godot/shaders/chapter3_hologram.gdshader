shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec4 tint : source_color = vec4(0.1,0.8,1.0,1.0);
void fragment() {
    float scan = 0.75 + 0.25 * sin(UV.y * 180.0 - TIME * 3.0);
    float edge = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
    ALBEDO = tint.rgb * (scan + edge);
    ALPHA = 0.45 * tint.a;
}
