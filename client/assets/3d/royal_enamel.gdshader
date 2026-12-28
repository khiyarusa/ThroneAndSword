shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Original glossy royal dome enamel: deep turquoise / cobalt glaze with a
// soft gold girih lattice, sun highlight sheen and warm emission so domes
// read jewel-like even in shade.

uniform float pattern_scale = 7.5;
uniform float pattern_strength = 0.16;

varying vec4 vcol;
varying vec3 wpos;

void vertex() {
    vcol = COLOR;
    wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    vec3 base = pow(vcol.rgb, vec3(1.55));
    vec2 g = vec2((wpos.x + wpos.z) * pattern_scale, wpos.y * pattern_scale * 1.25);
    vec2 cell = abs(fract(g) - 0.5);
    float d = cell.x + cell.y;
    float line = smoothstep(0.44, 0.495, d);
    float inner = smoothstep(0.16, 0.06, d);
    vec3 col = base * (0.90 + 0.22 * (1.0 - d));
    col = mix(col, base * 0.76, inner * 0.30);
    vec3 gold = vec3(0.86, 0.68, 0.34);
    ALBEDO = mix(col, gold, line * pattern_strength);
    ROUGHNESS = mix(0.14, 0.28, line);
    METALLIC = line * 0.25;
    SPECULAR = 0.95;
    EMISSION = mix(col * 0.16, gold * 0.08, line * pattern_strength);
}
