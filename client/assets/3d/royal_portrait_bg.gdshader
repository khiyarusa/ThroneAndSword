shader_type spatial;
render_mode unshaded, cull_disabled;

// Unlit painted portrait backdrop plate (original painted iwan interior).
// Kept unlit so the painted values stay rich; a subtle warm breathing glow
// gives life without washing out the painted detail.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float anim_time = -1.0;
uniform float glow_strength = 0.05;

void fragment() {
    vec3 c = texture(albedo_tex, UV).rgb;
    float t = anim_time >= 0.0 ? anim_time : TIME;
    float pulse = 1.0 + glow_strength * (0.5 + 0.5 * sin(t * 1.3));
    ALBEDO = c * pulse;
}
