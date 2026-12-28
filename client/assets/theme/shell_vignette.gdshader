shader_type canvas_item;
uniform float strength = 1.0;
// Light royal vignette: keeps the live 3D royal city clearly visible while
// giving HUD bars and the title copy a subtle dark seat for legibility.

void fragment() {
    vec2 uv = UV;
    float edge = smoothstep(0.42, 1.0, abs(uv.x - 0.5) * 2.0) * 0.26;
    float top = smoothstep(0.0, 0.18, uv.y) * 0.34;
    float bot = smoothstep(0.0, 0.16, 1.0 - uv.y) * 0.40;
    // Soft localized seat behind the centered title / tagline only.
    vec2 c = (uv - vec2(0.5, 0.50)) * vec2(1.30, 2.20);
    float band = 1.0 - smoothstep(0.12, 0.62, length(c));
    float a = (0.020 + edge + top + bot + band * 0.30) * strength;
    COLOR = vec4(0.020, 0.030, 0.045, clamp(a, 0.0, 0.78));
}
