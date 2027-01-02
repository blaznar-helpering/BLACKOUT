shader_type spatial;
// Wet, creased hide. Patterns are fixed to the creature, so they move with it.
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D vein_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 pale : source_color = vec3(0.50, 0.43, 0.41);
uniform vec3 deep : source_color = vec3(0.19, 0.13, 0.15);
uniform float flash = 0.0;
varying vec3 local;
varying vec3 local_normal;
void vertex() {
    local = VERTEX;
    local_normal = NORMAL;
}
vec3 tri(sampler2D tex, vec3 p) {
    vec3 w = pow(abs(normalize(local_normal)), vec3(4.0));
    w /= w.x + w.y + w.z;
    return texture(tex, p.yz).rgb * w.x + texture(tex, p.xz).rgb * w.y + texture(tex, p.xy).rgb * w.z;
}
void fragment() {
    float grain = tri(grain_tex, local * 0.42).r;
    float wide = tri(grain_tex, local * 0.09).r;
    float vein = tri(vein_tex, local * 0.16).r;
    float crease = 1.0 - smoothstep(0.02, 0.16, abs(vein - 0.5));
    vec3 color = mix(deep, pale, smoothstep(0.3, 0.9, wide));
    color *= 0.55 + grain * 0.65;
    color = mix(color, deep * 0.6, crease * 0.75);
    ALBEDO = mix(color, vec3(0.75, 0.12, 0.1), flash);
    ROUGHNESS = 0.42 + grain * 0.35;
    SPECULAR = 0.45;
    float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
    EMISSION = vec3(0.07, 0.1, 0.17) * rim + vec3(0.25, 0.02, 0.02) * flash;
}
