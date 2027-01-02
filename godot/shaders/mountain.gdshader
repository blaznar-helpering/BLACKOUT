shader_type spatial;
// Ignores scene fog so Colossus Mountain stays visible from across the map.
render_mode diffuse_lambert, specular_disabled, fog_disabled, cull_disabled;
uniform sampler2D detail_tex : filter_linear_mipmap, repeat_enable;
uniform float night = 0.0;
varying vec3 world_pos;
void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
    float grain = texture(detail_tex, vec2(world_pos.x + world_pos.z, world_pos.y) * 0.02).r;
    float haze = clamp((length(world_pos - CAMERA_POSITION_WORLD) - 80.0) / 1100.0, 0.0, 0.6);
    ALBEDO = COLOR.rgb * (grain * 0.9 + 0.3) * (1.0 - haze);
    EMISSION = mix(vec3(0.2, 0.25, 0.29), vec3(0.025, 0.035, 0.055), night) * haze;
    ROUGHNESS = 1.0;
}
