// Velo della guida dei menu (scripts/menu/velo_guida.gd, Luis 2026-12-04: "farei diventare le cose intorno
// leggermente sfocate e spente"): tutto lo schermo sfocato, meno colorato e più scuro, tranne il rettangolo ad angoli
// smussati del bersaglio, che resta nitido. dim = misura del velo in punti (UV * dim = punto dello schermo),
// buco = x, y, larghezza, altezza del bersaglio in punti (ha_buco 0 = niente bersaglio: tutto sfocato).
shader_type canvas_item;

uniform sampler2D schermo : hint_screen_texture, filter_linear_mipmap;
uniform vec2 dim = vec2(390.0, 844.0);
uniform vec4 buco = vec4(0.0);
uniform float ha_buco = 0.0;
uniform float raggio = 14.0;
uniform float sfoca = 1.1;        // livello di mipmap: quanto sfoca
uniform float grigio = 0.5;       // 0 = colori pieni, 1 = grigio
uniform float luce = 0.5;         // quanto resta della luce
uniform float forza = 1.0;        // 0..1 per la dissolvenza all'apertura

float rettangolo_tondo(vec2 p, vec2 c, vec2 h, float r) {
	vec2 q = abs(p - c) - h + vec2(r);
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = UV * dim;
	float fuori = 1.0;
	if (ha_buco > 0.5) {
		vec2 h = buco.zw * 0.5;
		float r = min(raggio, min(h.x, h.y));
		float d = rettangolo_tondo(p, buco.xy + h, h, r);
		fuori = smoothstep(-0.75, 0.75, d);
	}
	// sfocatura: mipmap sfocata più quattro campioni intorno, per non vedere i quadretti
	vec2 px = SCREEN_PIXEL_SIZE * exp2(sfoca) * 0.75;
	vec3 c = textureLod(schermo, SCREEN_UV, sfoca).rgb * 0.4;
	c += textureLod(schermo, SCREEN_UV + vec2(px.x, px.y), sfoca).rgb * 0.15;
	c += textureLod(schermo, SCREEN_UV + vec2(-px.x, px.y), sfoca).rgb * 0.15;
	c += textureLod(schermo, SCREEN_UV + vec2(px.x, -px.y), sfoca).rgb * 0.15;
	c += textureLod(schermo, SCREEN_UV + vec2(-px.x, -px.y), sfoca).rgb * 0.15;
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(g), grigio) * luce;
	COLOR = vec4(c, fuori * forza);
}
