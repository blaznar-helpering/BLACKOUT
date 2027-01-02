shader_type canvas_item;
// Screen-space light scattering: bright sky streaks out from the sun and trees block it.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform vec2 sun_pos = vec2(0.5, 0.3);
uniform float strength = 0.0;
uniform int steps = 20;
void fragment() {
    vec2 delta = (sun_pos - SCREEN_UV) / float(steps);
    float jitter = fract(sin(dot(SCREEN_UV, vec2(12.9898, 78.233))) * 43758.5453);
    vec2 uv = SCREEN_UV + delta * jitter;
    float light = 0.0;
    float weight = 1.0;
    for (int i = 0; i < steps; i++) {
        vec3 c = texture(screen_tex, uv).rgb;
        float near_sun = 1.0 - smoothstep(0.0, 0.42, length((uv - sun_pos) * vec2(1.78, 1.0)));
        light += smoothstep(0.5, 0.95, dot(c, vec3(0.3, 0.55, 0.15))) * near_sun * weight;
        weight *= 0.93;
        uv += delta;
    }
    vec3 base = texture(screen_tex, SCREEN_UV).rgb;
    vec3 rays = vec3(1.0, 0.86, 0.6) * light / float(steps) * strength * 3.0;
    COLOR = vec4(base + rays * (1.0 - base), 1.0);
}
