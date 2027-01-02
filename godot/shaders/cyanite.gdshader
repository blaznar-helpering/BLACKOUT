shader_type spatial;
// Bladed blue crystal with pale streaks running along each blade.
render_mode cull_disabled;
varying vec3 local;
void vertex() {
    local = VERTEX;
}
void fragment() {
    float streak = sin(local.x * 47.0 + sin(local.y * 5.0) * 2.0) * 0.5 + 0.5;
    streak *= sin(local.z * 31.0) * 0.5 + 0.5;
    float tip = clamp(local.y, 0.0, 1.0);
    vec3 color = mix(vec3(0.015, 0.05, 0.22), vec3(0.08, 0.35, 0.85), tip);
    ALBEDO = color + vec3(0.35, 0.55, 0.75) * pow(streak, 4.0) * 0.5;
    ROUGHNESS = 0.12;
    SPECULAR = 0.8;
    float edge = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 2.0);
    EMISSION = color * 0.35 + vec3(0.1, 0.4, 0.7) * edge * 0.6;
}
