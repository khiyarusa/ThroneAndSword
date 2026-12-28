shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Original procedural glazed Persian turquoise tile shader with girih diamond
// lines and antique-gold accents, glossy PBR-ish response.

uniform float tile_scale = 6.5;
uniform float gold_amount = 0.78;

varying vec4 vcol;
varying vec3 wpos;

void vertex() {
    vcol = COLOR;
    wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    vec3 base = pow(vcol.rgb, vec3(2.2));
    vec2 g = vec2((wpos.x + wpos.z) * tile_scale, wpos.y * tile_scale * 1.35);
    vec2 cell = abs(fract(g) - 0.5);
    float d = cell.x + cell.y;
    float line = smoothstep(0.43, 0.49, d);
    float inner = smoothstep(0.20, 0.10, d);
    float shade = 0.86 + 0.30 * (1.0 - d);
    vec3 turq = base * shade;
    turq = mix(turq, base * 0.55, inner * 0.42);
    vec3 gold = vec3(0.96, 0.72, 0.24);
    float trim = clamp(line * gold_amount + smoothstep(0.455, 0.495, d) * 0.35, 0.0, 1.0);
    ALBEDO = mix(turq, gold, trim);
    ROUGHNESS = mix(0.16, 0.30, trim);
    METALLIC = trim * 0.45;
    SPECULAR = 0.82;
    EMISSION = mix(turq * 0.07, gold * 0.10, trim);
}
