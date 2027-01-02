shader_type canvas_item;
// A dark corridor with a failing light, drawn behind the main menu.
void fragment() {
    vec2 p = (UV - vec2(0.64, 0.52)) * vec2(1.78, 1.0);
    float depth = 0.16 / max(max(abs(p.x) * 0.8, abs(p.y)), 0.02);
    float rings = smoothstep(0.86, 1.0, fract(depth * 2.0 - TIME * 0.12));
    float flicker = 0.75 + 0.25 * step(0.08, fract(sin(floor(TIME * 9.0)) * 43758.5));
    float lamp = (1.0 - smoothstep(0.0, 0.14, abs(p.x) * 4.0)) * step(p.y, -0.04) * rings;
    float light = clamp(1.0 - depth * 0.16, 0.0, 1.0);
    vec3 color = vec3(0.035, 0.07, 0.085) * light * (1.0 - rings * 0.55);
    color += vec3(0.5, 0.65, 0.72) * lamp * light * flicker;
    color += vec3(0.16, 0.012, 0.008) * smoothstep(0.35, 0.0, length(p)) * flicker;
    float grain = fract(sin(dot(UV * 713.0 + fract(TIME), vec2(12.9898, 78.233))) * 43758.5453);
    COLOR = vec4(color + (grain - 0.5) * 0.035, 1.0);
}
