shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Original procedural "royal painted stone/plaster/wood" surface shader.
// Vertex color carries the painted base tone; world-space grain, brush
// strokes and subtle masonry courses add surface texture without textures.

uniform float roughness_base = 0.86;
uniform float grain_strength = 0.18;
uniform float course_scale = 4.0;
uniform float masonry_amount = 1.0;

varying vec4 vcol;
varying vec3 wpos;
varying vec3 wnrm;

float hash31(vec3 p) {
    p = fract(p * 0.1031);
    p += dot(p, p.yzx + 33.33);
    return fract((p.x + p.y) * p.z);
}

float vnoise(vec3 p) {
    vec3 i = floor(p);
    vec3 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float n000 = hash31(i);
    float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
    float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
    float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
    float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
    float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
    float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
    float n111 = hash31(i + vec3(1.0, 1.0, 1.0));
    float nx00 = mix(n000, n100, f.x);
    float nx10 = mix(n010, n110, f.x);
    float nx01 = mix(n001, n101, f.x);
    float nx11 = mix(n011, n111, f.x);
    return mix(mix(nx00, nx10, f.y), mix(nx01, nx11, f.y), f.z);
}

void vertex() {
    vcol = COLOR;
    wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
    vec3 base = pow(vcol.rgb, vec3(2.2));
    float n = vnoise(wpos * 7.5);
    float n2 = vnoise(wpos * 21.0 + vec3(3.7));
    float brush = sin((wpos.x + wpos.z) * 33.0 + wpos.y * 17.0 + n * 6.0) * 0.5 + 0.5;
    float grain = 1.03 + (n - 0.5) * grain_strength + (n2 - 0.5) * 0.06 + (brush - 0.5) * 0.045;
    float vertical = 1.0 - smoothstep(0.55, 0.82, abs(wnrm.y));
    // Subtle painted plaster variation + soft tile courses only on large walls.
    float course = smoothstep(0.46, 0.50, abs(fract(wpos.y * course_scale + 0.02) - 0.5));
    float row = floor(wpos.y * course_scale);
    float brick = smoothstep(0.47, 0.50, abs(fract((wpos.x + wpos.z) * course_scale * 1.6 + row * 0.5) - 0.5));
    float mortar = clamp(course * 0.30 + brick * 0.12, 0.0, 1.0) * vertical * masonry_amount;
    // Warm sunlit top, richer shadowed underside for painterly depth.
    float height_tint = clamp(0.92 + wpos.y * 0.07, 0.88, 1.06);
    ALBEDO = base * grain * mix(1.0, 0.86, mortar) * height_tint;
    ROUGHNESS = clamp(roughness_base + (n2 - 0.5) * 0.10, 0.30, 1.0);
    METALLIC = 0.0;
    SPECULAR = 0.34;
    EMISSION = base * 0.015;
}
