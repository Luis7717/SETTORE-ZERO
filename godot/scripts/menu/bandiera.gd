# Bandierine delle nazioni dei calciatori (scripts/carriera/nazioni.gd), disegnate qui con forme semplici (niente
# immagini prese da fuori): bande, croci, dischi, stelle, mezzelune. Coordinate di ogni forma da 0 a 1 sul rettangolo
# della bandiera (3 × 2); raggi e spessori in frazioni dell'altezza. Usate sulle carte della Rosa, nel pannello e
# nelle Statistiche del giocatore e nel primo indizio dell'apertura dei pacchetti.
# Forme: ["v", colori, pesi?] bande verticali · ["h", colori, pesi?] bande orizzontali · ["r", colore, x, y, w, h]
# rettangolo · ["d", colore, cx, cy, r] disco · ["s", colore, cx, cy, r] stella a 5 punte · ["p", colore, [x, y, ...]]
# poligono · ["c", colore, cx, cy, spessore] croce piena · ["x", colore, spessore] croce di sant'Andrea ·
# ["l", colore, cx, cy, r] mezzaluna aperta a destra · ["m", colore, cx, cy, r] metà bassa di un disco.
class_name MenuBandiera
extends RefCounted

const BORDO := Color(0, 0, 0, 0.35)
const PUNTE := 5
const LATI_DISCO := 24

const FORME := {
	"Italia": [["v", ["009246", "ffffff", "ce2b37"]]],
	"Spagna": [["h", ["aa151b", "f1bf00", "aa151b"], [1, 2, 1]]],
	"Portogallo": [["v", ["046a38", "da291c"], [2, 3]], ["d", "ffe900", 0.4, 0.5, 0.2]],
	"Brasile": [["r", "009c3b", 0, 0, 1, 1], ["p", "ffdf00", [0.08, 0.5, 0.5, 0.1, 0.92, 0.5, 0.5, 0.9]], ["d", "002776", 0.5, 0.5, 0.22]],
	"Argentina": [["h", ["74acdf", "ffffff", "74acdf"]], ["d", "f6b40e", 0.5, 0.5, 0.1]],
	"Uruguay": [["h", ["ffffff", "0038a8", "ffffff", "0038a8", "ffffff", "0038a8", "ffffff", "0038a8", "ffffff"]],
		["r", "ffffff", 0, 0, 0.36, 0.556], ["d", "fcd116", 0.18, 0.28, 0.15]],
	"Colombia": [["h", ["fcd116", "003893", "ce1126"], [2, 1, 1]]],
	"Messico": [["v", ["006847", "ffffff", "ce1126"]], ["d", "8c5a2b", 0.5, 0.5, 0.12]],
	"Francia": [["v", ["0055a4", "ffffff", "ef4135"]]],
	"Belgio": [["v", ["000000", "fdda24", "ef3340"]]],
	"Germania": [["h", ["000000", "dd0000", "ffce00"]]],
	"Austria": [["h", ["ed2939", "ffffff", "ed2939"]]],
	"Svizzera": [["r", "da291c", 0, 0, 1, 1], ["r", "ffffff", 0.433, 0.2, 0.134, 0.6], ["r", "ffffff", 0.3, 0.4, 0.4, 0.2]],
	"Olanda": [["h", ["ae1c28", "ffffff", "21468b"]]],
	"Inghilterra": [["r", "ffffff", 0, 0, 1, 1], ["c", "ce1124", 0.5, 0.5, 0.2]],
	"Scozia": [["r", "005eb8", 0, 0, 1, 1], ["x", "ffffff", 0.2]],
	"Irlanda": [["v", ["169b62", "ffffff", "ff883e"]]],
	"Svezia": [["r", "006aa7", 0, 0, 1, 1], ["c", "fecc00", 0.36, 0.5, 0.2]],
	"Danimarca": [["r", "c8102e", 0, 0, 1, 1], ["c", "ffffff", 0.36, 0.5, 0.2]],
	"Norvegia": [["r", "ba0c2f", 0, 0, 1, 1], ["c", "ffffff", 0.36, 0.5, 0.28], ["c", "00205b", 0.36, 0.5, 0.14]],
	"Finlandia": [["r", "ffffff", 0, 0, 1, 1], ["c", "003580", 0.36, 0.5, 0.24]],
	"Serbia": [["h", ["c6363c", "0c4076", "ffffff"]], ["r", "c6363c", 0.28, 0.3, 0.12, 0.4]],
	"Croazia": [["h", ["ff0000", "ffffff", "171796"]], ["r", "ffffff", 0.42, 0.25, 0.16, 0.4],
		["r", "ff0000", 0.42, 0.25, 0.053, 0.133], ["r", "ff0000", 0.527, 0.25, 0.053, 0.133],
		["r", "ff0000", 0.473, 0.383, 0.054, 0.134], ["r", "ff0000", 0.42, 0.517, 0.053, 0.133],
		["r", "ff0000", 0.527, 0.517, 0.053, 0.133]],
	"Slovenia": [["h", ["ffffff", "005ce5", "ed1c24"]], ["p", "005ce5", [0.2, 0.2, 0.34, 0.2, 0.34, 0.48, 0.27, 0.58, 0.2, 0.48]]],
	"Albania": [["r", "e41e20", 0, 0, 1, 1], ["p", "000000", [0.5, 0.18, 0.56, 0.3, 0.72, 0.24, 0.62, 0.5, 0.56, 0.82,
		0.5, 0.72, 0.44, 0.82, 0.38, 0.5, 0.28, 0.24, 0.44, 0.3]]],
	"Polonia": [["h", ["ffffff", "dc143c"]]],
	"Repubblica Ceca": [["h", ["ffffff", "d7141a"]], ["p", "11457e", [0, 0, 0.5, 0.5, 0, 1]]],
	"Russia": [["h", ["ffffff", "0039a6", "d52b1e"]]],
	"Romania": [["v", ["002b7f", "fcd116", "ce1126"]]],
	"Ucraina": [["h", ["0057b7", "ffd700"]]],
	"Georgia": [["r", "ffffff", 0, 0, 1, 1], ["c", "ff0000", 0.5, 0.5, 0.16],
		["r", "ff0000", 0.2, 0.14, 0.04, 0.2], ["r", "ff0000", 0.16, 0.2, 0.12, 0.08],
		["r", "ff0000", 0.76, 0.14, 0.04, 0.2], ["r", "ff0000", 0.72, 0.2, 0.12, 0.08],
		["r", "ff0000", 0.2, 0.66, 0.04, 0.2], ["r", "ff0000", 0.16, 0.72, 0.12, 0.08],
		["r", "ff0000", 0.76, 0.66, 0.04, 0.2], ["r", "ff0000", 0.72, 0.72, 0.12, 0.08]],
	"Bulgaria": [["h", ["ffffff", "00966e", "d62612"]]],
	"Ungheria": [["h", ["cd2a3e", "ffffff", "436f4d"]]],
	"Turchia": [["r", "e30a17", 0, 0, 1, 1], ["l", "ffffff", 0.4, 0.5, 0.25], ["s", "ffffff", 0.6, 0.5, 0.1]],
	"Marocco": [["r", "c1272d", 0, 0, 1, 1], ["s", "006233", 0.5, 0.5, 0.24]],
	"Algeria": [["v", ["006233", "ffffff"]], ["l", "d21034", 0.48, 0.5, 0.25], ["s", "d21034", 0.62, 0.5, 0.1]],
	"Tunisia": [["r", "e70013", 0, 0, 1, 1], ["d", "ffffff", 0.5, 0.5, 0.3], ["l", "e70013", 0.48, 0.5, 0.22],
		["s", "e70013", 0.56, 0.5, 0.1]],
	"Egitto": [["h", ["ce1126", "ffffff", "000000"]], ["d", "c09300", 0.5, 0.5, 0.1]],
	"Libano": [["h", ["ed1c24", "ffffff", "ed1c24"], [1, 2, 1]], ["p", "00a651", [0.5, 0.3, 0.62, 0.68, 0.38, 0.68]]],
	"Ghana": [["h", ["ce1126", "fcd116", "006b3f"]], ["s", "000000", 0.5, 0.5, 0.15]],
	"Nigeria": [["v", ["008751", "ffffff", "008751"]]],
	"Mali": [["v", ["14b53a", "fcd116", "ce1126"]]],
	"Costa d'Avorio": [["v", ["f77f00", "ffffff", "009e60"]]],
	"Guinea": [["v", ["ce1126", "fcd116", "009460"]]],
	"Senegal": [["v", ["00853f", "fdef42", "e31b23"]], ["s", "00853f", 0.5, 0.5, 0.14]],
	"RD del Congo": [["r", "007fff", 0, 0, 1, 1], ["p", "f7d618", [0, 0.78, 0.78, 0, 1, 0, 1, 0.22, 0.22, 1, 0, 1]],
		["p", "ce1021", [0, 0.88, 0.88, 0, 1, 0, 1, 0.12, 0.12, 1, 0, 1]], ["s", "f7d618", 0.16, 0.24, 0.15]],
	"Camerun": [["v", ["007a5e", "ce1126", "fcd116"]], ["s", "fcd116", 0.5, 0.5, 0.14]],
	"Sierra Leone": [["h", ["1eb53a", "ffffff", "0072c6"]]],
	"Kenya": [["h", ["000000", "ffffff", "bb0000", "ffffff", "006600"], [6, 1, 6, 1, 6]], ["d", "bb0000", 0.5, 0.5, 0.18]],
	"Zambia": [["r", "198a00", 0, 0, 1, 1], ["r", "de2010", 0.62, 0.4, 0.127, 0.6], ["r", "000000", 0.747, 0.4, 0.127, 0.6],
		["r", "ef7d00", 0.874, 0.4, 0.126, 0.6], ["d", "ef7d00", 0.8, 0.22, 0.09]],
	"Giappone": [["r", "ffffff", 0, 0, 1, 1], ["d", "bc002d", 0.5, 0.5, 0.3]],
	"Corea del Sud": [["r", "ffffff", 0, 0, 1, 1], ["d", "cd2e3a", 0.5, 0.5, 0.25], ["m", "0047a0", 0.5, 0.5, 0.25],
		["r", "000000", 0.12, 0.16, 0.12, 0.05], ["r", "000000", 0.76, 0.16, 0.12, 0.05],
		["r", "000000", 0.12, 0.79, 0.12, 0.05], ["r", "000000", 0.76, 0.79, 0.12, 0.05]],
	"Stati Uniti": [["h", ["b22234", "ffffff", "b22234", "ffffff", "b22234", "ffffff", "b22234", "ffffff", "b22234",
		"ffffff", "b22234", "ffffff", "b22234"]], ["r", "3c3b6e", 0, 0, 0.4, 0.538],
		["d", "ffffff", 0.1, 0.13, 0.035], ["d", "ffffff", 0.2, 0.13, 0.035], ["d", "ffffff", 0.3, 0.13, 0.035],
		["d", "ffffff", 0.15, 0.27, 0.035], ["d", "ffffff", 0.25, 0.27, 0.035], ["d", "ffffff", 0.1, 0.41, 0.035],
		["d", "ffffff", 0.2, 0.41, 0.035], ["d", "ffffff", 0.3, 0.41, 0.035]],
	"Australia": [["r", "012169", 0, 0, 1, 1], ["r", "ffffff", 0.2, 0, 0.1, 0.5], ["r", "ffffff", 0, 0.19, 0.5, 0.12],
		["r", "c8102e", 0.225, 0, 0.05, 0.5], ["r", "c8102e", 0, 0.22, 0.5, 0.06], ["s", "ffffff", 0.25, 0.76, 0.14],
		["s", "ffffff", 0.76, 0.22, 0.08], ["s", "ffffff", 0.88, 0.48, 0.08], ["s", "ffffff", 0.76, 0.82, 0.08],
		["s", "ffffff", 0.64, 0.44, 0.07]],
}


## c'è la bandiera di questa nazione?
static func esiste(nazione: String) -> bool:
	return FORME.has(nazione)


## disegna la bandiera della nazione nel rettangolo r del CanvasItem ci (dentro _draw); bordo sottile scuro
static func disegna(ci: CanvasItem, r: Rect2, nazione: String) -> void:
	var forme: Array = FORME.get(nazione, [])
	if forme.is_empty():
		ci.draw_rect(r, Color(1, 1, 1, 0.25))
	for f: Array in forme:
		_forma(ci, r, f)
	ci.draw_rect(r, BORDO, false, 1.0)


## nodo della bandiera grande w × h (pannelli, statistiche, apertura dei pacchetti)
static func nodo(nazione: String, w: float, h: float) -> Control:
	var c := Control.new()
	c.name = "Bandiera"
	c.custom_minimum_size = Vector2(w, h)
	c.size = Vector2(w, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.set_meta("nazione", nazione)
	c.draw.connect(func() -> void: disegna(c, Rect2(Vector2.ZERO, Vector2(w, h)), nazione))
	return c


static func _col(x: Variant) -> Color:
	return Color("#" + str(x))


static func _p(r: Rect2, x: float, y: float) -> Vector2:
	return r.position + Vector2(x * r.size.x, y * r.size.y)


static func _forma(ci: CanvasItem, r: Rect2, f: Array) -> void:
	var h := r.size.y
	match str(f[0]):
		"v", "h":
			var colori: Array = f[1]
			var pesi: Array = f[2] if f.size() > 2 else []
			var tot := 0.0
			for i in colori.size():
				tot += float(pesi[i]) if i < pesi.size() else 1.0
			var a := 0.0
			for i in colori.size():
				var k := (float(pesi[i]) if i < pesi.size() else 1.0) / tot
				var rr := Rect2(_p(r, a, 0), Vector2(r.size.x * k, h)) if f[0] == "v" else Rect2(_p(r, 0, a), Vector2(r.size.x, h * k))
				ci.draw_rect(rr, _col(colori[i]))
				a += k
		"r":
			ci.draw_rect(Rect2(_p(r, f[2], f[3]), Vector2(r.size.x * float(f[4]), h * float(f[5]))), _col(f[1]))
		"d":
			ci.draw_circle(_p(r, f[2], f[3]), h * float(f[4]), _col(f[1]), true, -1.0, true)
		"s":
			ci.draw_colored_polygon(stella(_p(r, f[2], f[3]), h * float(f[4])), _col(f[1]))
		"p":
			var pt := PackedVector2Array()
			var xy: Array = f[2]
			for i in range(0, xy.size() - 1, 2):
				pt.append(_p(r, xy[i], xy[i + 1]))
			ci.draw_colored_polygon(pt, _col(f[1]))
		"c":
			var sp := h * float(f[4])
			var c := _p(r, f[2], f[3])
			ci.draw_rect(Rect2(r.position.x, c.y - sp / 2.0, r.size.x, sp), _col(f[1]))
			ci.draw_rect(Rect2(c.x - sp / 2.0, r.position.y, sp, h), _col(f[1]))
		"x":
			# due bande diagonali tagliate sul bordo (una linea spessa uscirebbe dagli angoli)
			var t := h * float(f[2]) / 2.0
			var lung := r.size.length()
			var ox := t * lung / h        # di quanto la banda è larga sul bordo in alto e in basso
			var oy := t * lung / r.size.x # ... e sui bordi di lato
			var w := r.size.x
			for giro in 2:
				var pt := PackedVector2Array([Vector2(0, 0), Vector2(ox, 0), Vector2(w, h - oy), Vector2(w, h), Vector2(w - ox, h), Vector2(0, oy)])
				for i in pt.size():
					pt[i] = r.position + (pt[i] if giro == 0 else Vector2(w - pt[i].x, pt[i].y))
				ci.draw_colored_polygon(pt, _col(f[1]))
		"l":
			ci.draw_colored_polygon(mezzaluna(_p(r, f[2], f[3]), h * float(f[4])), _col(f[1]))
		"m":
			var c := _p(r, f[2], f[3])
			var rag := h * float(f[4])
			var pt := PackedVector2Array()
			for i in LATI_DISCO + 1:
				var a := PI * float(i) / LATI_DISCO
				pt.append(c + Vector2(cos(a), sin(a)) * rag)
			ci.draw_colored_polygon(pt, _col(f[1]))


## stella a 5 punte con la punta in alto
static func stella(c: Vector2, rag: float) -> PackedVector2Array:
	var pt := PackedVector2Array()
	for i in PUNTE * 2:
		var a := -PI / 2.0 + PI * float(i) / PUNTE
		pt.append(c + Vector2(cos(a), sin(a)) * (rag if i % 2 == 0 else rag * 0.42))
	return pt


## mezzaluna aperta a destra: cerchio di raggio rag meno un cerchio più piccolo spostato a destra
static func mezzaluna(c: Vector2, rag: float) -> PackedVector2Array:
	var d := rag * 0.35
	var r2 := rag * 0.8
	var ci := (rag * rag + d * d - r2 * r2) / (2.0 * rag * d)   # coseno dell'angolo dove i due cerchi si toccano
	var t0 := acos(clampf(ci, -1.0, 1.0))
	var c2 := c + Vector2(d, 0)
	var pt := PackedVector2Array()
	for i in LATI_DISCO + 1: # arco esterno, dalla punta in basso a quella in alto passando a sinistra
		var a := lerpf(t0, TAU - t0, float(i) / LATI_DISCO)
		pt.append(c + Vector2(cos(a), sin(a)) * rag)
	var su := pt[pt.size() - 1] - c2
	var giu := pt[0] - c2
	var a1 := atan2(su.y, su.x)
	var a0 := atan2(giu.y, giu.x)
	if a1 < 0.0:
		a1 += TAU
	if a0 < 0.0:
		a0 += TAU
	for i in range(1, LATI_DISCO): # arco interno, di nuovo dall'alto in basso passando a sinistra
		pt.append(c2 + Vector2(cos(lerpf(a1, a0, float(i) / LATI_DISCO)), sin(lerpf(a1, a0, float(i) / LATI_DISCO))) * r2)
	return pt
