shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D detail_tex : filter_linear_mipmap, repeat_enable;
varying vec3 world_pos;
void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
    float fine = texture(detail_tex, world_pos.xz * 0.23).r;
    float wide = texture(detail_tex, world_pos.xz * 0.019 + vec2(0.37)).r;
    ALBEDO = COLOR.rgb * (fine * 1.1 + 0.2) * (wide * 0.6 + 0.55);
    ROUGHNESS = 1.0;
}
