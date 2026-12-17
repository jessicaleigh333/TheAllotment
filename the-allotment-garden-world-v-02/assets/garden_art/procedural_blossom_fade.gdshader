// Detached blossom candidate; issue #61 comment 7794707701.
// Not wired into gameplay. Set MultiMesh.use_custom_data before allocation.
// R = finite CPU lifetime opacity, GBA reserved. Clear on lease release.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D petal_albedo : source_color, filter_linear_mipmap;
uniform vec4 petal_tint : source_color = vec4(1.0);
uniform float hash_scale : hint_range(0.01, 2.0) = 1.0;
varying flat float lease_opacity;

void vertex() {
    lease_opacity = clamp(INSTANCE_CUSTOM.r, 0.0, 1.0);
}

void fragment() {
    vec4 texel = texture(petal_albedo, UV);
    float coverage = clamp(texel.a * petal_tint.a * lease_opacity, 0.0, 1.0);
    if (coverage <= 0.0) {
        discard;
    }
    ALBEDO = texel.rgb * petal_tint.rgb;
    ROUGHNESS = 0.8;
    ALPHA = coverage;
    ALPHA_HASH_SCALE = hash_scale;
}
