shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Original living 3D water: layered moving ripples, glints and caustic sheen.

uniform vec4 deep_color : source_color = vec4(0.05, 0.20, 0.29, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.17, 0.52, 0.56, 1.0);
uniform float anim_time = -1.0;

varying vec3 wpos;

void vertex() {
    wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    float t = anim_time >= 0.0 ? anim_time : TIME;
    float r1 = sin(wpos.x * 7.0 + wpos.z * 3.0 + t * 1.6) * 0.5 + 0.5;
    float r2 = sin(wpos.x * 4.0 - wpos.z * 6.5 + t * 1.1) * 0.5 + 0.5;
    float r3 = sin(wpos.x * 13.0 + wpos.z * 11.0 - t * 2.3) * 0.5 + 0.5;
    float ripple = r1 * 0.45 + r2 * 0.35 + r3 * 0.20;
    vec3 col = mix(deep_color.rgb, shallow_color.rgb, ripple);
    float glint = smoothstep(0.78, 0.96, sin(wpos.x * 9.0 + wpos.z * 5.0 + t * 1.8) * 0.5 + 0.5);
    col += vec3(0.92, 0.86, 0.66) * glint * 0.22;
    ALBEDO = col;
    ROUGHNESS = 0.16 + 0.18 * ripple;
    METALLIC = 0.05;
    SPECULAR = 0.75;
    EMISSION = shallow_color.rgb * 0.08 * ripple;
}
