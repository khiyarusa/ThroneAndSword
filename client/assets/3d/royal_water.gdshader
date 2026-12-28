shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Original living 3D water: layered moving ripples, glints and caustic sheen.

uniform vec4 deep_color : source_color = vec4(0.05, 0.20, 0.30, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.13, 0.42, 0.44, 1.0);
uniform float anim_time = -1.0;

varying vec3 wpos;

void vertex() {
    wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    float t = anim_time >= 0.0 ? anim_time : TIME;
    float r1 = sin(wpos.x * 2.6 + wpos.z * 1.4 + t * 1.1 + sin(wpos.z * 1.7 - t * 0.4) * 1.6) * 0.5 + 0.5;
    float r2 = sin(wpos.x * 1.9 - wpos.z * 2.8 + t * 0.8 + sin(wpos.x * 1.3 + t * 0.3) * 1.4) * 0.5 + 0.5;
    float r3 = sin(wpos.x * 5.2 + wpos.z * 4.1 - t * 1.6) * 0.5 + 0.5;
    float ripple = r1 * 0.50 + r2 * 0.36 + r3 * 0.14;
    vec3 col = mix(deep_color.rgb, shallow_color.rgb, 0.28 + 0.52 * ripple);
    float glint = smoothstep(0.88, 0.99, sin(wpos.x * 4.2 + wpos.z * 2.6 + t * 1.5 + sin(wpos.x * 2.1 - t * 0.6) * 2.0) * 0.5 + 0.5);
    col += vec3(0.86, 0.80, 0.60) * glint * 0.24;
    ALBEDO = col;
    ROUGHNESS = 0.16 + 0.18 * ripple;
    METALLIC = 0.05;
    SPECULAR = 0.75;
    EMISSION = shallow_color.rgb * 0.04 * ripple + vec3(0.8, 0.75, 0.55) * glint * 0.06;
}
