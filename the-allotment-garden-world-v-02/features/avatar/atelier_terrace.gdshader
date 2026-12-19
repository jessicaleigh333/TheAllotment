shader_type canvas_item;
render_mode unshaded;
uniform vec3 firefly = vec3(0.0);

// Soften the scenery only. The portrait and writing sit on separate layers.
void fragment() {
	// Frame the arch to the left of the portrait and ease back beneath the form.
	vec2 uv = UV;
	uv.x += 0.052 * (1.0 - smoothstep(0.48, 1.0, UV.x));
	vec2 d = TEXTURE_PIXEL_SIZE * 1.48;
	vec3 colour = texture(TEXTURE, uv).rgb * 0.25;
	colour += (texture(TEXTURE, uv + vec2(d.x, 0.0)).rgb
		+ texture(TEXTURE, uv - vec2(d.x, 0.0)).rgb
		+ texture(TEXTURE, uv + vec2(0.0, d.y)).rgb
		+ texture(TEXTURE, uv - vec2(0.0, d.y)).rgb) * 0.125;
	colour += (texture(TEXTURE, uv + d).rgb + texture(TEXTURE, uv - d).rgb
		+ texture(TEXTURE, uv + vec2(d.x, -d.y)).rgb
		+ texture(TEXTURE, uv + vec2(-d.x, d.y)).rgb) * 0.0625;
	float edge = smoothstep(0.22, 0.72, length(UV - vec2(0.32, 0.48)));
	colour = mix(colour, vec3(0.64, 0.52, 0.38), 0.13);
	colour *= 0.93 - edge * 0.28;
	// Use the arch's texture coordinates so the light stays in the garden on resize.
	if (firefly.z > 0.0 && uv.x < 0.22 && uv.y < 0.51) {
		vec2 offset = (uv - firefly.xy) / TEXTURE_PIXEL_SIZE;
		float r2 = dot(offset, offset);
		colour += firefly.z * (vec3(0.9, 0.78, 0.42) * exp(-r2 / 4.8)
			+ vec3(0.49, 0.34, 0.095) * exp(-r2 / 110.0));
	}
	COLOR = vec4(colour, 1.0);
}
