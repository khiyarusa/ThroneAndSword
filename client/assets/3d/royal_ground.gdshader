shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Original painted terrain ground: authoritative painted albedo map on real
// 3D ground geometry, lit by the scene sun, receiving real 3D shadows, with
// slowly drifting cloud shadows for living motion.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float cloud_strength = 0.16;
uniform float cloud_speed = 0.012;
uniform vec3 tint : source_color = vec3(1.0, 1.0, 1.0);
uniform float anim_time = -1.0;

varying vec3 wpos;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float vnoise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
    wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    vec3 base = texture(albedo_tex, UV).rgb * tint;
    float tm = anim_time >= 0.0 ? anim_time : TIME;
    vec2 cp = wpos.xz * 0.10 + vec2(tm * cloud_speed, tm * cloud_speed * 0.55);
    float cl = vnoise2(cp) * 0.62 + vnoise2(cp * 2.3 + vec2(3.1, 1.7)) * 0.38;
    float shadow = smoothstep(0.44, 0.78, cl);
    base *= 1.0 - cloud_strength * shadow;
    ALBEDO = base;
    ROUGHNESS = 0.94;
    SPECULAR = 0.12;
}
