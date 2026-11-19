// Corpo d'água com contorno orgânico (máscara de WaterShape) em pixel art.
// Máscara: R = água, G = profundidade (distância à margem), B = correnteza.
// Correnteza desce no rio/córrego; lago e brejo ondulam parados. Sombra do
// barranco sobre a água, faixas de profundidade, espuma nas pilastras e, no
// trecho poluído, água turva com óleo iridescente, escuma e bolhas.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D mask : filter_nearest, repeat_disable;
uniform float flow_time = 0.0;
uniform vec2 size = vec2(128.0, 1088.0);
uniform vec2 origin = vec2(0.0);
uniform float pixel = 2.0;
uniform float speed = 34.0;
uniform vec4 deep_color : source_color = vec4(0.302, 0.533, 0.627, 1.0);
uniform vec4 base_color : source_color = vec4(0.380, 0.627, 0.706, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.490, 0.722, 0.749, 1.0);
uniform vec4 glint_color : source_color = vec4(0.663, 0.851, 0.847, 1.0);
uniform vec4 foam_color : source_color = vec4(0.910, 0.957, 0.925, 1.0);
uniform vec4 shadow_color : source_color = vec4(0.204, 0.357, 0.427, 1.0);
uniform vec4 obstacle_a = vec4(0.0, 0.0, -1.0, 0.0);
uniform vec4 obstacle_b = vec4(0.0, 0.0, -1.0, 0.0);
uniform vec4 obstacle_c = vec4(0.0, 0.0, -1.0, 0.0);
uniform vec4 obstacle_d = vec4(0.0, 0.0, -1.0, 0.0);
uniform float wake_length = 30.0;
uniform vec2 shadow_band = vec2(-1.0, -1.0);
uniform vec2 ring_center = vec2(-1.0, -1.0);
uniform float ring_radius = 30.0;
// Poluição: mesma regra de RestorationWorld.pollution_at(y), mais densa junto à
// fonte e diluída rio abaixo; barreiras (y em coordenadas do mundo, < 0 = ausente)
// seguram a mancha do lado de montante.
uniform float pollution = 0.0;
uniform float outlet_y = 0.0;
uniform vec2 barriers = vec2(-1.0, -1.0);
uniform vec4 murky_color : source_color = vec4(0.443, 0.427, 0.282, 1.0);
uniform vec4 murky_deep : source_color = vec4(0.353, 0.345, 0.224, 1.0);
uniform vec4 scum_color : source_color = vec4(0.788, 0.729, 0.420, 1.0);

varying vec2 local;

void vertex() {
	local = VERTEX;
}

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec4 sample_mask(vec2 p) {
	return texture(mask, (p + pixel * 0.5) / size);
}

float obstacle_foam(vec4 o, vec2 p, float t) {
	if (o.z < 0.0) return 0.0;
	float result = 0.0;
	float n = hash(floor(vec2(p.x / pixel, (p.y - t * speed * 1.4) / pixel)));
	float d = p.y - (o.y + o.w);
	float spread = 2.0 + d * 0.18;
	if (d >= 0.0 && d < wake_length && p.x >= o.x - spread && p.x < o.x + o.z + spread) {
		float strength = 1.0 - d / wake_length;
		if (n < strength * 0.5) result = 2.0;
		else if (n < strength * 0.85) result = 1.0;
	}
	if (p.y >= o.y - 6.0 && p.y < o.y && p.x >= o.x - 2.0 && p.x < o.x + o.z + 2.0 && n < 0.55) result = max(result, 2.0);
	bool beside = (p.x >= o.x - 4.0 && p.x < o.x) || (p.x >= o.x + o.z && p.x < o.x + o.z + 4.0);
	if (beside && p.y >= o.y && p.y < o.y + o.w && mod(floor((p.y - t * speed) / 4.0), 2.0) < 1.0) result = max(result, 1.0);
	return result;
}

vec3 rainbow(float h) {
	return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = floor(local / pixel) * pixel;
	vec4 m = sample_mask(p);
	if (m.r < 0.5) {
		COLOR = vec4(0.0);
	} else {
		float t = flow_time;
		vec2 w = p + origin;
		float depth = m.g;
		bool flowing = m.b > 0.5;
		float dirt = pollution * smoothstep(outlet_y - 10.0, outlet_y + 85.0, w.y);
		dirt *= mix(1.0, 0.6, smoothstep(outlet_y + 100.0, outlet_y + 900.0, w.y));
		if (barriers.x > 0.0 && w.y > barriers.x + 6.0) dirt *= 0.65;
		if (barriers.y > 0.0 && w.y > barriers.y + 6.0) dirt *= 0.65;
		float shine = 1.0 - dirt * 0.85;

		// Profundidade em três tons, com pontilhado na transição.
		float checker = mod(p.x + p.y, 4.0) < pixel ? 0.04 : -0.04;
		vec3 col = depth + checker < 0.3 ? shallow_color.rgb : (depth + checker < 0.7 ? base_color.rgb : deep_color.rgb);
		vec3 murk = depth < 0.4 ? murky_color.rgb : murky_deep.rgb;
		col = mix(col, murk, clamp(dirt * 1.6, 0.0, 1.0));

		// Ondinhas: descem com a correnteza ou derivam devagar na água parada.
		if (flowing) {
			float column = floor(w.x / 16.0);
			float h = hash(vec2(column, 3.1));
			float fy = w.y - t * speed * (0.75 + 0.6 * h) * (1.0 - dirt * 0.6) + h * 517.0;
			vec2 c = vec2(column, floor(fy / 12.0));
			vec2 cell = vec2(w.x - column * 16.0, fy - c.y * 12.0);
			float r = hash(c + 0.5);
			float dash_w = pixel * (2.0 + floor(r * 3.0));
			float dash_x = floor(hash(c + 9.7) * (16.0 - dash_w) / pixel) * pixel;
			if (r > 0.45 && cell.x >= dash_x && cell.x < dash_x + dash_w && hash(c + 4.2) < shine) {
				if (cell.y < pixel) col = mix(col, r > 0.92 ? foam_color.rgb : glint_color.rgb, shine * 0.85);
				else if (cell.y < pixel * 2.0 && cell.x >= dash_x + pixel) col = mix(col, deep_color.rgb, 0.6);
			}
		} else {
			float row = floor(w.y / 6.0);
			float phase = hash(vec2(row, 1.7));
			float drift = t * (3.0 + 5.0 * phase) * (mod(row, 2.0) * 2.0 - 1.0);
			float span = 26.0 + 14.0 * phase;
			float x = mod(w.x + drift + phase * 97.0, span);
			if (mod(w.y, 6.0) < pixel && x < 6.0 + 4.0 * phase && sin(t * 2.0 + row * 1.3) > -0.3) {
				col = mix(col, glint_color.rgb, 0.7 * shine);
			}
		}
		vec2 sc = floor(vec2(w.x / 6.0, (w.y - t * speed * (flowing ? 1.2 : 0.0)) / 6.0));
		float sparkle = hash(sc);
		if (sparkle > 0.987 && fract(t * 1.3 + sparkle * 37.0) < 0.3 && dirt < 0.3) col = foam_color.rgb;

		// Margem: a linha d'água vai e volta e a areia projeta sombra.
		if (depth < 0.1 && sin(t * 2.2 + w.y * 0.15 + w.x * 0.11) > 0.35) col = mix(col, foam_color.rgb, 0.55 * shine);
		if (sample_mask(p - vec2(0.0, 4.0)).r < 0.5) col = mix(col, shadow_color.rgb, 0.6);
		else if (sample_mask(p - vec2(0.0, 8.0)).r < 0.5) col = mix(col, shadow_color.rgb, 0.4);
		else if (sample_mask(p - vec2(4.0, 0.0)).r < 0.5) col = mix(col, shadow_color.rgb, 0.25);

		if (shadow_band.x >= 0.0 && p.y >= shadow_band.x && p.y < shadow_band.y) col *= 0.8;
		float foam = max(max(obstacle_foam(obstacle_a, p, t), obstacle_foam(obstacle_b, p, t)), max(obstacle_foam(obstacle_c, p, t), obstacle_foam(obstacle_d, p, t)));
		if (foam > 1.5) col = mix(foam_color.rgb, scum_color.rgb, dirt);
		else if (foam > 0.5) col = mix(glint_color.rgb, scum_color.rgb, dirt);

		if (ring_center.x >= 0.0 && dirt < 0.5) {
			float d = length(p - floor(ring_center / pixel) * pixel);
			for (int k = 0; k < 2; k++) {
				float rr = mod(t * 10.0 + float(k) * ring_radius * 0.5, ring_radius);
				if (abs(d - rr) < pixel * 0.75 && rr < ring_radius * 0.75) col = rr < ring_radius * 0.35 ? glint_color.rgb : shallow_color.rgb;
			}
		}

		if (dirt > 0.05) {
			// Manchas de óleo: placas largas e suaves que escorrem devagar; a borda
			// da mancha tem um reflexo arco-íris discreto que muda com o tempo.
			vec2 oil_p = vec2(w.x, w.y - t * speed * 0.2) / 22.0;
			float oil = vnoise(oil_p) * 0.7 + vnoise(oil_p * 2.3 + 5.0) * 0.3;
			float limit = dirt * 0.7;
			if (oil < limit) {
				col = mix(col, vec3(0.24, 0.22, 0.18), 0.5);
				if (oil > limit - 0.06) {
					float hue = fract(oil * 4.0 + w.x * 0.01 + t * 0.1);
					col = mix(col, rainbow(hue) * 0.45 + vec3(0.28, 0.27, 0.22), 0.45);
				}
			}
			// Escuma amarelada acumulada nas margens e a montante das barreiras.
			float upstream = 0.0;
			if (barriers.x > 0.0 && w.y <= barriers.x + 6.0 && w.y > barriers.x - 40.0) upstream = 1.0 - (barriers.x - w.y) / 40.0;
			if (barriers.y > 0.0 && w.y <= barriers.y + 6.0 && w.y > barriers.y - 40.0) upstream = max(upstream, 1.0 - (barriers.y - w.y) / 40.0);
			float scum = hash(floor(vec2(w.x / 4.0, (w.y - t * 3.0) / 4.0)));
			if ((depth < 0.3 && scum < dirt * 0.95) || scum < upstream * 0.8) col = mix(col, scum_color.rgb, 0.8);
			if (upstream > 0.0 && vnoise(w / 8.0 + t * 0.2) < upstream * 0.7) {
				float hue2 = fract(w.x * 0.02 + t * 0.15);
				col = mix(col, rainbow(hue2) * 0.4 + vec3(0.25, 0.23, 0.18), 0.45);
			}
			// Bolhas ocasionais que sobem e estouram.
			vec2 bc = floor(w / 12.0);
			float bh = hash(bc + 11.0);
			float life = fract(t * 0.5 + bh * 7.0);
			if (bh < dirt * 0.12 && life < 0.35) {
				vec2 center = bc * 12.0 + 6.0;
				float bd = length(w - center);
				if (abs(bd - life * 8.0) < pixel * 0.75) col = mix(col, vec3(0.80, 0.78, 0.60), 0.8);
			}
		}
		COLOR = vec4(col, 1.0);
	}
}
