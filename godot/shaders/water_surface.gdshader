shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 water_color : source_color = vec4(0.035,0.22,0.27,1.0);
void fragment() {
    float wave = sin(UV.x * 32.0 + TIME * 0.7) * cos(UV.y * 27.0 + TIME * 0.5);
    ALBEDO = water_color.rgb * (1.0 + wave * 0.08);
    ROUGHNESS = 0.18 + wave * 0.05;
    METALLIC = 0.0;
}
