shader_type canvas_item;
// Film grain and darkened edges over the 3D view (drawn under the HUD).
void fragment() {
    vec2 d = (UV - 0.5) * vec2(1.25, 1.0);
    float vignette = smoothstep(0.32, 0.8, length(d));
    float grain = fract(sin(dot(UV * 913.0 + fract(TIME * 7.0), vec2(12.9898, 78.233))) * 43758.5453);
    COLOR = vec4(vec3(grain * 0.35 * (1.0 - vignette)), max(vignette * 0.75, 0.055));
}
