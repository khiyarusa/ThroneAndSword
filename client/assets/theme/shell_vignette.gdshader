shader_type canvas_item;
// Royal vignette + soft center band behind the main menu title so UI copy
// stays legible over the living 3D city backdrop.

void fragment() {
    vec2 uv = UV;
    float edge = smoothstep(0.35, 1.0, abs(uv.x - 0.5) * 2.0) * 0.42;
    float top = smoothstep(0.0, 0.20, uv.y) * 0.30;
    float bot = smoothstep(0.0, 0.20, 1.0 - uv.y) * 0.42;
    vec2 c = (uv - vec2(0.5, 0.50)) * vec2(1.45, 1.75);
    float band = 1.0 - smoothstep(0.10, 0.52, length(c));
    float a = 0.16 + edge + top + bot + band * 0.42;
    COLOR = vec4(0.015, 0.035, 0.080, clamp(a, 0.0, 0.86));
}
