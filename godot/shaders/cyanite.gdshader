shader_type spatial;
// Bladed blue crystal with pale streaks running along each blade.
render_mode cull_disabled;
uniform vec3 dark_tone = vec3(0.015, 0.05, 0.22);
uniform vec3 light_tone = vec3(0.08, 0.35, 0.85);
uniform vec3 shine = vec3(0.35, 0.55, 0.75);
varying vec3 local;
void vertex() {
    local = VERTEX;
}
void fragment() {
    float streak = sin(local.x * 47.0 + sin(local.y * 5.0) * 2.0) * 0.5 + 0.5;
    streak *= sin(local.z * 31.0) * 0.5 + 0.5;
    float tip = clamp(local.y, 0.0, 1.0);
    vec3 color = mix(dark_tone, light_tone, tip);
    ALBEDO = color + shine * pow(streak, 4.0) * 0.5;
    ROUGHNESS = 0.12;
    SPECULAR = 0.8;
    float edge = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 2.0);
    EMISSION = color * 0.35 + light_tone * edge * 0.6;
}
