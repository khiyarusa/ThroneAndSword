shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Original living royal banner cloth: 3D vertex wave in the wind, vertical
// fold shading, gold border and central royal emblem.

uniform vec4 cloth_color : source_color = vec4(0.56, 0.08, 0.10, 1.0);
uniform vec4 trim_color : source_color = vec4(0.85, 0.65, 0.24, 1.0);
uniform float phase = 0.0;
uniform float wave_amp = 0.13;
uniform float wave_speed = 3.2;
uniform float anim_time = -1.0;

void vertex() {
    float w = UV.x;
    float tm = anim_time >= 0.0 ? anim_time : TIME;
    float t = tm * wave_speed + phase;
    VERTEX.z += sin(t + UV.x * 5.5 + UV.y * 2.0) * wave_amp * w;
    VERTEX.z += sin(t * 1.7 + UV.y * 4.0) * wave_amp * 0.45 * w;
    VERTEX.y += sin(t * 0.8 + UV.x * 3.0 + phase) * 0.025 * w;
}

void fragment() {
    vec2 uv = UV;
    vec3 base = cloth_color.rgb;
    float tm = anim_time >= 0.0 ? anim_time : TIME;
    float fold = 0.80 + 0.20 * sin((tm * wave_speed + phase) + UV.x * 5.5 + UV.y * 2.0);
    float border = step(0.88, uv.x) + step(0.90, uv.y) + step(uv.y, 0.08);
    vec2 c = vec2(0.46, 0.5);
    float star = abs(uv.x - c.x) * 3.4 + abs(uv.y - c.y) * 4.6;
    float emblem = smoothstep(0.30, 0.22, abs(star - 0.72)) + smoothstep(0.24, 0.16, star);
    float trim = clamp(border + emblem, 0.0, 1.0);
    ALBEDO = mix(base * fold, trim_color.rgb * (0.75 + 0.25 * fold), trim);
    ROUGHNESS = mix(0.88, 0.42, trim);
    METALLIC = trim * 0.55;
    SPECULAR = 0.35;
    EMISSION = base * 0.04;
}
