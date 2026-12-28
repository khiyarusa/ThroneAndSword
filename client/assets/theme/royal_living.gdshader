shader_type canvas_item;
// Living royal backdrop: drifting cloud shadows, flowing river shimmer,
// pulsing torch glow and gold dust. One draw call; weak tier uses 2 octaves.

uniform float intensity = 1.0;
uniform int quality = 0;
uniform float anim_time = -1.0;
uniform float river_amount = 1.0;
uniform float sconce_amount = 1.0;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float vnoise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
    float v = 0.0;
    float amp = 0.5;
    v += amp * vnoise(p);
    p = p * 2.03 + vec2(11.3, 7.1);
    amp *= 0.5;
    v += amp * vnoise(p);
    if (quality >= 1) {
        p = p * 2.01 + vec2(3.7, 19.2);
        amp *= 0.5;
        v += amp * vnoise(p);
    }
    if (quality >= 2) {
        p = p * 2.02 + vec2(5.1, 2.9);
        amp *= 0.5;
        v += amp * vnoise(p);
    }
    return v;
}

void fragment() {
    vec2 uv = UV;
    float t = anim_time >= 0.0 ? anim_time : TIME;
    vec3 col = vec3(0.0);
    float alpha = 0.0;

    // Drifting cloud bands with soft cloud shadows across the sky.
    vec2 cuv = vec2(uv.x * 2.4 - t * 0.018, uv.y * 1.7 + 0.35);
    float cloud = fbm(cuv);
    float band = smoothstep(0.52, 0.86, cloud) * (1.0 - smoothstep(0.42, 0.78, uv.y));
    float shadow = smoothstep(0.58, 0.9, fbm(cuv * 0.7 + vec2(7.0, 3.0) - vec2(t * 0.01, 0.0)));
    col += vec3(0.62, 0.72, 0.88) * band * 0.13;
    alpha = max(alpha, band * 0.22);
    col *= 1.0 - shadow * 0.12;

    // River / oasis water band near the lower edge with flowing specular glints.
    float river = smoothstep(0.815, 0.835, uv.y) * (1.0 - smoothstep(0.935, 0.955, uv.y));
    float flow = vnoise(vec2(uv.x * 16.0 - t * 0.45, uv.y * 44.0 + t * 0.18));
    float ripple = 0.5 + 0.5 * sin(uv.x * 34.0 + uv.y * 80.0 + t * 2.1 + flow * 5.0);
    float glint = smoothstep(0.78, 0.98, flow * ripple);
    vec3 water = mix(vec3(0.03, 0.13, 0.19), vec3(0.16, 0.42, 0.48), ripple * 0.55);
    water += vec3(0.95, 0.85, 0.55) * glint * 0.55;
    col = mix(col, water, river * 0.82 * river_amount);
    alpha = max(alpha, river * 0.62 * river_amount);

    // Pulsing torch glow at left and right wall sconces.
    float flick_l = 0.72 + 0.28 * sin(t * 7.3 + sin(t * 13.1) * 1.4);
    float flick_r = 0.72 + 0.28 * sin(t * 6.1 + 1.9 + sin(t * 11.7) * 1.3);
    float gl = exp(-length((uv - vec2(0.075, 0.60)) * vec2(1.0, 1.65)) * 9.5) * flick_l;
    float gr = exp(-length((uv - vec2(0.925, 0.60)) * vec2(1.0, 1.65)) * 9.5) * flick_r;
    vec3 torch_col = vec3(1.0, 0.52, 0.16);
    col += torch_col * (gl + gr) * 0.42 * sconce_amount;
    alpha = max(alpha, clamp((gl + gr) * 0.24 * sconce_amount, 0.0, 0.38));

    // Slow golden dust streaks catching the light.
    float dust_n = vnoise(vec2(uv.x * 34.0 + t * 0.11, uv.y * 26.0 - t * 0.33));
    float dust = smoothstep(0.90, 0.995, dust_n) * (0.7 + 0.3 * sin(t * 1.7 + uv.x * 12.0));
    col += vec3(1.0, 0.84, 0.42) * dust * 0.85;
    alpha = max(alpha, dust * 0.45);

    COLOR = vec4(col, clamp(alpha * 0.9 * intensity, 0.0, 1.0));
}
