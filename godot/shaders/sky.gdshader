shader_type sky;
uniform float night = 0.0;
uniform vec3 sun_dir = vec3(0.33, 0.42, -0.85);
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void sky() {
    float h = clamp(EYEDIR.y, 0.0, 1.0);
    vec3 horizon = mix(vec3(0.66, 0.65, 0.58), vec3(0.035, 0.05, 0.07), night);
    vec3 top = mix(vec3(0.17, 0.35, 0.6), vec3(0.003, 0.006, 0.016), night);
    vec3 color = mix(horizon, top, pow(h, 0.5));
    vec2 cloud = EYEDIR.xz / (h + 0.18) + vec2(TIME * 0.006, 0.0);
    float cover = noise(cloud * 2.0) * 0.6 + noise(cloud * 5.0) * 0.3 + noise(cloud * 11.0) * 0.1;
    color = mix(color, horizon * 1.35, smoothstep(0.5, 0.85, cover) * h);
    float moon = dot(EYEDIR, normalize(vec3(0.12, 0.42, -1.0)));
    color += (vec3(0.75, 0.8, 0.85) * smoothstep(0.9993, 0.9996, moon) + vec3(0.12, 0.15, 0.18) * pow(max(moon, 0.0), 60.0)) * night;
    float sun = max(dot(EYEDIR, sun_dir), 0.0);
    float veil = 1.0 - smoothstep(0.45, 0.85, cover) * 0.6;
    color += (vec3(1.0, 0.93, 0.74) * smoothstep(0.9985, 0.9992, sun) * 1.4 + vec3(1.0, 0.8, 0.46) * pow(sun, 120.0) * 0.6 + vec3(0.5, 0.34, 0.16) * pow(sun, 9.0) * 0.4) * (1.0 - night) * veil;
    vec2 star = floor(EYEDIR.xz / (h + 0.1) * 160.0);
    color += vec3(step(0.996, hash(star))) * h * night * 0.75 * (1.0 - smoothstep(0.4, 0.7, cover));
    // A great mountain ridge far ahead.
    float angle = atan(EYEDIR.x, -EYEDIR.z);
    float ridge = 0.07 + 0.3 * exp(-angle * angle * 5.0) + noise(vec2(angle * 7.0, 1.0)) * 0.07 + noise(vec2(angle * 29.0, 3.0)) * 0.02;
    if (EYEDIR.y < ridge) { color = horizon * (0.32 + (ridge - EYEDIR.y) * 0.9); }
    COLOR = color;
}
