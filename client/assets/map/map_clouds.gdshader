shader_type canvas_item;
// Drifting cloud shadows + warm sun shafts over the isometric kingdom map.
uniform float intensity = 1.0;
uniform int quality = 0;
uniform float anim_time = -1.0;

float hash21(vec2 p) {
    p = fract(p * vec2(127.1, 311.7));
    p += dot(p, p + 34.5);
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
    float v = 0.5 * vnoise(p);
    p = p * 2.03 + vec2(5.2, 1.7);
    v += 0.25 * vnoise(p);
    if (quality >= 1) {
        p = p * 2.01 + vec2(9.1, 4.3);
        v += 0.125 * vnoise(p);
    }
    return v;
}

void fragment() {
    vec2 uv = UV;
    float t = anim_time >= 0.0 ? anim_time : TIME;
    vec2 cuv = vec2(uv.x * 2.6 - t * 0.012, uv.y * 1.8 - t * 0.006);
    float cloud = fbm(cuv + vec2(2.0, 7.0));
    float shadow = smoothstep(0.48, 0.72, cloud);
    // warm sun shaft drifting slowly from the upper left
    float shaft = smoothstep(0.35, 0.0, abs((uv.x + uv.y * 0.6) - (0.55 + 0.12 * sin(t * 0.08))));
    vec3 tint = vec3(0.02, 0.05, 0.10) * shadow * 0.55;
    tint += vec3(1.0, 0.82, 0.48) * shaft * 0.025;
    float alpha = shadow * 0.30 + shaft * 0.06;
    COLOR = vec4(tint / max(0.15, alpha), clamp(alpha * intensity, 0.0, 0.42));
}
