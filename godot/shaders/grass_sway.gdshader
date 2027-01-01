shader_type spatial;
render_mode cull_disabled;
void vertex() {
    vec3 origin = MODEL_MATRIX[3].xyz + INSTANCE_CUSTOM.xyz;
    float top = step(0.0, VERTEX.y);
    VERTEX.x += sin(TIME * 1.8 + origin.z + float(INSTANCE_ID)) * 0.12 * top;
}
void fragment() {
    ALBEDO = vec3(0.05, 0.11, 0.06);
    ROUGHNESS = 1.0;
}
