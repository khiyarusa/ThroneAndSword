shader_type canvas_item;

// Royal title-shell backdrop: deep navy depth, girih star lattice, drifting
// gold dust and a slow warm torch glow. All procedural, zero texture cost.
uniform vec4 navy_top : source_color = vec4(0.026, 0.062, 0.102, 1.0);
uniform vec4 navy_bottom : source_color = vec4(0.012, 0.030, 0.052, 1.0);
uniform vec4 gold : source_color = vec4(0.788, 0.635, 0.153, 1.0);
uniform float motion_scale = 1.0;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

mat2 rot(float a) {
    float c = cos(a);
    float s = sin(a);
    return mat2(vec2(c, -s), vec2(s, c));
}

// Faint eight-point Islamic star lattice.
float girih(vec2 uv) {
    vec2 p = (uv - 0.5) * vec2(16.0, 9.0);
    vec2 cell = fract(p) - 0.5;
    vec2 id = floor(p);
    float d = 1e9;
    for (int i = 0; i < 2; i++) {
        vec2 q = cell;
        if (i == 1) {
            q = cell * rot(0.785398) ;
            q += vec2(0.5, 0.0) * float(mod(id.x + id.y, 2.0));
        }
        float star = abs(q.x) + abs(q.y);
        d = min(d, abs(star - 0.32));
        d = min(d, abs(max(abs(q.x), abs(q.y)) - 0.27));
    }
    return smoothstep(0.018, 0.0, d);
}

void fragment() {
    vec2 uv = UV;
    float t = TIME * motion_scale;

    // Vertical depth gradient
    vec3 col = mix(navy_top.rgb, navy_bottom.rgb, smoothstep(0.0, 1.0, uv.y));

    // Warm central glow behind the crest
    vec2 focus = uv - vec2(0.5, 0.46);
    float glow = exp(-dot(focus, focus) * 9.0);
    col += vec3(0.16, 0.11, 0.04) * glow;

    // Faint girih lattice, brighter near edges
    float lattice = girih(uv);
    float edge_fade = smoothstep(0.05, 0.55, distance(uv, vec2(0.5, 0.5)));
    col += gold.rgb * lattice * (0.05 + 0.07 * edge_fade);

    // Slow drifting gold dust motes (cheap deterministic particles)
    float dust = 0.0;
    for (int layer = 0; layer < 3; layer++) {
        float fl = float(layer);
        vec2 p = uv * (vec2(6.0, 4.0) + fl * 2.0);
        p.y += t * (0.025 + 0.012 * fl);
        p.x += sin(t * 0.15 + fl * 2.1) * 0.12;
        vec2 id = floor(p);
        vec2 f = fract(p);
        float h = hash21(id + fl * 17.0);
        vec2 center = vec2(hash21(id + 3.1), hash21(id + 7.7)) * 0.7 + 0.15;
        float size = mix(0.035, 0.075, hash21(id + 11.0));
        float twinkle = 0.55 + 0.45 * sin(t * (0.7 + h * 1.4) + h * 30.0);
        float dist = length(f - center);
        dust += smoothstep(size, 0.0, dist) * twinkle * step(0.72, h);
    }
    col += gold.rgb * dust * 0.55;

    // Slow torch-like side warmth
    float warm = sin(t * 0.35) * 0.5 + 0.5;
    col += vec3(0.20, 0.08, 0.03) * warm * smoothstep(0.9, 0.1, uv.x) * smoothstep(1.0, 0.35, uv.y) * 0.25;

    // Vignette
    float vig = smoothstep(0.85, 0.25, distance(uv, vec2(0.5, 0.5)));
    col *= mix(0.55, 1.0, vig);

    COLOR = vec4(col, 1.0);
}
