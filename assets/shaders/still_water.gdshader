// Água parada em pixel art (lago, brejo, cisterna): reflexos que derivam,
// borda cintilante e anéis de ondulação. Sem vida (alive = 0) fica turva e imóvel.
shader_type canvas_item;
render_mode unshaded;

uniform float flow_time = 0.0;
uniform vec2 size = vec2(64.0, 64.0);
uniform vec2 origin = vec2(0.0);
uniform float pixel = 2.0;
uniform float alive = 1.0;
uniform vec4 deep_color : source_color = vec4(0.271, 0.494, 0.584, 1.0);
uniform vec4 base_color : source_color = vec4(0.341, 0.584, 0.671, 1.0);
uniform vec4 light_color : source_color = vec4(0.569, 0.761, 0.773, 1.0);
uniform vec4 glint_color : source_color = vec4(0.773, 0.902, 0.882, 1.0);
uniform vec4 murky_color : source_color = vec4(0.420, 0.502, 0.400, 1.0);
// Centro dos anéis em coordenadas locais; x < 0 desativa.
uniform vec2 ring_center = vec2(-1.0, -1.0);
uniform float ring_radius = 30.0;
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

void fragment() {
	vec2 p = floor(local / pixel) * pixel;
	float t = flow_time * alive;
	float wy = p.y + origin.y;
	vec3 col = base_color.rgb;

	// Pontilhado mais fundo, espaçado, longe das bordas.
	vec2 edge = min(p, size - pixel - p);
	float border = min(edge.x, edge.y);
	if (border > 12.0 && mod(p.x + p.y, 8.0) < pixel && hash(floor(p / 16.0)) < 0.35) col = deep_color.rgb;

	// Reflexos em traços horizontais; linhas alternadas derivam em sentidos opostos.
	float row = floor(p.y / 6.0);
	float phase = hash(vec2(row, 1.7));
	float drift = t * (3.0 + 5.0 * phase) * (mod(row, 2.0) * 2.0 - 1.0);
	float span = 26.0 + 14.0 * phase;
	if (mod(p.y, 6.0) < pixel && mod(p.x + drift + phase * 97.0, span) < 6.0 + 4.0 * phase) {
		col = sin(t * 2.0 + row * 1.3) > -0.3 ? light_color.rgb : col;
		if (alive > 0.5 && mod(p.x + drift + phase * 97.0, span) < pixel && sin(t * 2.0 + row) > 0.6) col = glint_color.rgb;
	}

	// Borda: a lâmina d'água brilha e apaga devagar.
	if (border < pixel) col = sin(t * 1.5 + (p.x + p.y) * 0.05) > 0.0 ? light_color.rgb : base_color.rgb;

	// Anéis que se abrem a partir de um ponto (fonte, torneira, peixe).
	if (ring_center.x >= 0.0 && alive > 0.5) {
		float d = length(p - floor(ring_center / pixel) * pixel);
		for (int k = 0; k < 2; k++) {
			float r = mod(t * 10.0 + float(k) * ring_radius * 0.5, ring_radius);
			if (abs(d - r) < pixel * 0.75 && r < ring_radius * 0.75) col = r < ring_radius * 0.35 ? glint_color.rgb : light_color.rgb;
		}
	}

	col = mix(mix(murky_color.rgb, col, 0.35), col, alive);
	float dirt = pollution * smoothstep(outlet_y - 10.0, outlet_y + 85.0, wy);
	col = mix(col, dirty_color.rgb + (col - base_color.rgb) * 0.35, dirt);
	COLOR = vec4(col, 1.0);
}
