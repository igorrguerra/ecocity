// Correnteza em pixel art: faixas e brilhos descem, margens ondulam e
// obstáculos (pilastras, apoios) formam espuma rio abaixo.
// Compatível com o renderer GL Compatibility; o tempo vem de WaterSurface.
shader_type canvas_item;
render_mode unshaded;

uniform float flow_time = 0.0;
uniform vec2 size = vec2(96.0, 1088.0);
uniform vec2 origin = vec2(0.0);
uniform float pixel = 2.0;
uniform float speed = 34.0;
uniform float lane_width = 8.0;
// 0 desliga as margens (jato estreito, como a torneira da cisterna).
uniform float banks = 1.0;
uniform vec4 deep_color : source_color = vec4(0.333, 0.557, 0.620, 1.0);
uniform vec4 base_color : source_color = vec4(0.404, 0.647, 0.694, 1.0);
uniform vec4 light_color : source_color = vec4(0.510, 0.714, 0.698, 1.0);
uniform vec4 glint_color : source_color = vec4(0.608, 0.788, 0.749, 1.0);
uniform vec4 foam_color : source_color = vec4(0.890, 0.945, 0.902, 1.0);
// Obstáculos em coordenadas locais (x, y, largura, altura); largura < 0 desativa.
uniform vec4 obstacle_a = vec4(0.0, 0.0, -1.0, 0.0);
uniform vec4 obstacle_b = vec4(0.0, 0.0, -1.0, 0.0);
uniform vec4 obstacle_c = vec4(0.0, 0.0, -1.0, 0.0);
uniform vec4 obstacle_d = vec4(0.0, 0.0, -1.0, 0.0);
uniform float wake_length = 30.0;
// Faixa de sombra (ex.: logo abaixo da ponte), em y local; top < 0 desativa.
uniform vec2 shadow_band = vec2(-1.0, -1.0);
// Poluição: mesma regra de RestorationWorld.pollution_at(y).
uniform vec4 dirty_color : source_color = vec4(0.424, 0.392, 0.278, 1.0);
uniform float pollution = 0.0;
uniform float outlet_y = 0.0;

varying vec2 local;

void vertex() {
	local = VERTEX;
}

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// 0 = nada, 1 = ondinha clara, 2 = espuma.
float obstacle_foam(vec4 o, vec2 p, float t) {
	if (o.z < 0.0) return 0.0;
	float result = 0.0;
	float n = hash(floor(vec2(p.x / pixel, (p.y - t * speed * 1.4) / pixel)));
	// Esteira rio abaixo, mais larga e rala com a distância.
	float d = p.y - (o.y + o.w);
	float spread = 2.0 + d * 0.18;
	if (d >= 0.0 && d < wake_length && p.x >= o.x - spread && p.x < o.x + o.z + spread) {
		float strength = 1.0 - d / wake_length;
		if (n < strength * 0.5) result = 2.0;
		else if (n < strength * 0.85) result = 1.0;
	}
	// Ondinhas que batem rio acima e escorrem pelos lados.
	if (p.y >= o.y - 6.0 && p.y < o.y && p.x >= o.x - 2.0 && p.x < o.x + o.z + 2.0) {
		if (n < 0.55) result = max(result, 2.0);
	}
	bool beside = (p.x >= o.x - 4.0 && p.x < o.x) || (p.x >= o.x + o.z && p.x < o.x + o.z + 4.0);
	if (beside && p.y >= o.y && p.y < o.y + o.w) {
		if (mod(floor((p.y - t * speed) / 4.0), 2.0) < 1.0) result = max(result, 1.0);
	}
	return result;
}

void fragment() {
	vec2 p = floor(local / pixel) * pixel;
	float t = flow_time;
	float wy = p.y + origin.y;
	vec3 col = base_color.rgb;

	// Margens: a linha de água vai e volta suavemente.
	float lap_l = 6.0 + pixel * floor(sin(wy * 0.07 + t * 2.0) * 1.5 + 0.5);
	float lap_r = 4.0 + pixel * floor(sin(wy * 0.09 - t * 1.6 + 1.7) * 1.5 + 0.5);
	float dl = p.x;
	float dr = size.x - pixel - p.x;

	// Correnteza: ondinhas curtas (traço claro com sombra embaixo) descem em
	// colunas com velocidades diferentes; poucos fios finos marcam o fluxo.
	float column = floor(p.x / (lane_width * 2.0));
	float h = hash(vec2(column, 3.1));
	float spd = speed * (0.75 + 0.6 * h);
	float fy = wy - t * spd + h * 517.0;
	vec2 cell_size = vec2(lane_width * 2.0, 12.0);
	vec2 c = vec2(column, floor(fy / cell_size.y));
	vec2 in_cell = vec2(p.x - column * cell_size.x, fy - c.y * cell_size.y);
	float r = hash(c + 0.5);
	float dash_w = pixel * (2.0 + floor(r * 3.0));
	float dash_x = floor(hash(c + 9.7) * (cell_size.x - dash_w) / pixel) * pixel;
	if (r > 0.35 && in_cell.x >= dash_x && in_cell.x < dash_x + dash_w) {
		if (in_cell.y < pixel) col = r > 0.85 ? foam_color.rgb : glint_color.rgb;
		else if (in_cell.y < pixel * 2.0 && in_cell.x >= dash_x + pixel) col = deep_color.rgb;
	}
	float lane = floor(p.x / lane_width);
	float lh = hash(vec2(lane, 7.3));
	float v = mod(wy - t * speed * (1.0 + lh) + lh * 311.0, 90.0 + 60.0 * lh);
	if (lh > 0.8 && mod(p.x, lane_width) < pixel && v < 18.0) col = mix(col, light_color.rgb, 0.7);

	// Cintilações curtas que descem com a água.
	vec2 cell = floor(vec2(p.x / 6.0, (wy - t * speed * 1.2) / 6.0));
	float sparkle = hash(cell);
	if (sparkle > 0.987 && fract(t * 1.3 + sparkle * 37.0) < 0.3) col = foam_color.rgb;

	if (banks > 0.5) {
		if (dl < lap_l - pixel) col = light_color.rgb;
		else if (dl < lap_l) col = mix(light_color.rgb, foam_color.rgb, 0.55);
		if (dr < lap_r - pixel) col = deep_color.rgb;
		else if (dr < lap_r) col = light_color.rgb;
	}

	if (shadow_band.x >= 0.0 && p.y >= shadow_band.x && p.y < shadow_band.y) col *= 0.8;

	float foam = max(max(obstacle_foam(obstacle_a, p, t), obstacle_foam(obstacle_b, p, t)), max(obstacle_foam(obstacle_c, p, t), obstacle_foam(obstacle_d, p, t)));
	if (foam > 1.5) col = foam_color.rgb;
	else if (foam > 0.5) col = glint_color.rgb;

	float dirt = pollution * smoothstep(outlet_y - 10.0, outlet_y + 85.0, wy);
	col = mix(col, dirty_color.rgb + (col - base_color.rgb) * 0.35, dirt);
	COLOR = vec4(col, 1.0);
}
