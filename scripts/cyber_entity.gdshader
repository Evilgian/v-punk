shader_type canvas_item;

// Shader Cyberpunk 2D per entità stilizzate:
// - Hit flash bianco/HDR pulito
// - Outline / Rim-light morbido per stacco dal pavimento
// - Dissolvenza digitale (glitch) opzionale alla morte

uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 hit_flash_color : source_color = vec4(2.2, 2.2, 2.5, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 rim_color : source_color = vec4(0.0, 1.8, 2.2, 1.0);
uniform float dissolve_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 dissolve_edge_color : source_color = vec4(0.0, 2.2, 2.5, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV) * COLOR;
	if (tex.a < 0.02) {
		discard;
	}

	// Dissolvenza digitale cyberpunk a blocchi
	if (dissolve_amount > 0.001) {
		vec2 grid_uv = floor(UV * 28.0);
		float n = hash21(grid_uv);
		if (n < dissolve_amount) {
			discard;
		}
		float edge = smoothstep(dissolve_amount, dissolve_amount + 0.14, n);
		tex.rgb = mix(dissolve_edge_color.rgb, tex.rgb, edge);
	}

	// Soft Rim-light / bordo neon sui contorni dell'alpha
	if (rim_strength > 0.001) {
		vec2 px = TEXTURE_PIXEL_SIZE * 2.0;
		float a_min = min(
			min(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a),
			min(texture(TEXTURE, UV + vec2(0.0, px.y)).a, texture(TEXTURE, UV - vec2(0.0, px.y)).a)
		);
		float edge_mask = clamp((1.0 - a_min) * tex.a, 0.0, 1.0);
		tex.rgb = mix(tex.rgb, rim_color.rgb, edge_mask * rim_strength * 0.65);
	}

	// Hit flash HDR pulito
	tex.rgb = mix(tex.rgb, hit_flash_color.rgb, hit_flash);
	COLOR = tex;
}
