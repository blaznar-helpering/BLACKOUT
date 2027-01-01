shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 base_color : source_color = vec4(0.15,0.2,0.22,1.0);
uniform float metalness : hint_range(0.0,1.0) = 0.5;
uniform float surface_roughness : hint_range(0.0,1.0) = 0.5;
uniform vec4 glow_color : source_color = vec4(0.0,0.0,0.0,1.0);
varying vec3 world_pos;
void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
    // World-space streaks remain consistent across adjacent panels.
    float grain = sin(world_pos.y * 155.0 + sin(world_pos.z * 9.0) * 1.8);
    float broad = sin(world_pos.z * 5.3 + world_pos.x * 4.1) * sin(world_pos.y * 7.0 + world_pos.z * 1.7);
    float detail = 1.0 - smoothstep(4.0, 15.0, length(VERTEX));
    float variation = broad * 0.035 + grain * 0.025 * detail;
    ALBEDO = base_color.rgb * (1.0 + variation);
    METALLIC = metalness * 0.15; // metals turn black without reflections
    ROUGHNESS = clamp(surface_roughness + variation, 0.06, 1.0);
    EMISSION = glow_color.rgb * 0.45;
}
