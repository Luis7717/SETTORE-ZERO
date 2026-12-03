# Carta grande di un giocatore "un po' stile FUT" (Luis 2026-12-01) per i pacchetti: scudo con la sfumatura della
# rarità (bronzo, argento, oro, fuoriclasse viola e oro; scripts/carriera/pacchetti.gd rarita()), valutazione e
# ruolo in alto a sinistra, faccia a destra, nome, sei statistiche in due colonne. Disegnata in _draw rispetto alla
# sua grandezza (si ingrandisce e si gira con scale/rotation: l'animazione è in apertura_pacchetto.gd).
#   lucido = posizione del riflesso che attraversa la carta (fuori da −0,5..1,5 = nessuno)
#   alone  = 0..1 bagliore intorno alla carta del colore della rarità
class_name MenuCartaFut
extends Control

const T := preload("res://scripts/menu/tema_menu.gd")
const D := preload("res://scripts/menu/menu_dati.gd")
const Pk := preload("res://scripts/carriera/pacchetti.gd")

const W := 200.0                # misure di riferimento (tutto si scala con size.x / W)
const H := 290.0
## [chiaro, scuro, testo, bordo] per rarità
const COLORI := {
	"bronzo": [Color("#e8b483"), Color("#7a4524"), Color("#2b1708"), Color("#ffd2a8")],
	"argento": [Color("#f4f7fa"), Color("#7f8b98"), Color("#18202b"), Color("#ffffff")],
	"oro": [Color("#fff3b0"), Color("#c99212"), Color("#2a1d00"), Color("#fff8d6")],
	"fuoriclasse": [Color("#4b1d7a"), Color("#0c0420"), Color("#ffe9a0"), Color("#ffd93d")],
}
## forma dello scudo (frazioni di larghezza e altezza)
const SCUDO := [Vector2(0.09, 0.045), Vector2(0.37, 0.045), Vector2(0.5, 0.0), Vector2(0.63, 0.045),
	Vector2(0.91, 0.045), Vector2(1.0, 0.13), Vector2(1.0, 0.85), Vector2(0.5, 1.0), Vector2(0.0, 0.85),
	Vector2(0.0, 0.13)]
const STAT_CAMPO := [["vel", "VEL"], ["tir", "TIR"], ["pas", "PAS"], ["dri", "DRI"], ["dif", "DIF"], ["fis", "FIS"]]
const STAT_PORTIERE := [["por", "POR"], ["vel", "VEL"], ["pas", "PAS"], ["fis", "FIS"], ["dri", "DRI"], ["dif", "DIF"]]

var p: Dictionary = {}
var ovr := 50
var rarita := "bronzo"
var lucido := -9.0:
	set(v):
		lucido = v
		queue_redraw()
var alone := 0.0:
	set(v):
		alone = v
		queue_redraw()
var _faccia: MenuFaccia = null


static func nuova(giocatore: Dictionary, valutazione: int, rar: String, colori: Array, k1: int, larghezza := W) -> MenuCartaFut:
	var c := MenuCartaFut.new()
	c.p = giocatore
	c.ovr = valutazione
	c.rarita = rar if COLORI.has(rar) else "bronzo"
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.custom_minimum_size = Vector2(larghezza, larghezza * H / W)
	c.size = c.custom_minimum_size
	if colori.size() >= 2:
		var f := MenuFaccia.nuovo(D.look_of(giocatore), str(colori[0]), str(colori[1]), larghezza * 0.46, k1)
		f.tondo = false
		c._faccia = f
		c.add_child(f)
	c.resized.connect(c._disponi)
	c._disponi()
	return c


func _disponi() -> void:
	pivot_offset = size / 2.0
	if _faccia != null:
		var lato := size.x * 0.46
		_faccia.custom_minimum_size = Vector2(lato, lato)
		_faccia.size = Vector2(lato, lato)
		_faccia.position = Vector2(size.x * 0.42, size.y * 0.085)
	queue_redraw()


func _punti(inset := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	var c := size / 2.0
	for v: Vector2 in SCUDO:
		var q := Vector2(v.x * size.x, v.y * size.y)
		out.append(c + (q - c) * (1.0 - inset))
	return out


func _draw() -> void:
	if size.x < 4.0:
		return
	var k: float = size.x / W
	var col: Array = COLORI[rarita]
	var forma := _punti()
	# alone: contorni sempre più larghi e trasparenti
	if alone > 0.01:
		for i in 6:
			var pts := _punti(-0.025 * (i + 1))
			pts.append(pts[0])
			draw_polyline(pts, Color(col[3], alone * 0.16 * (1.0 - i / 6.0)), 7.0 * k, true)
	# fondo: sfumatura dall'alto (chiaro) al basso (scuro), con una fascia diagonale più chiara
	var cols := PackedColorArray()
	for v: Vector2 in forma:
		cols.append((col[0] as Color).lerp(col[1], clampf(v.y / size.y, 0.0, 1.0) * 0.95))
	draw_polygon(forma, cols)
	_dentro(PackedVector2Array([Vector2(size.x * 0.55, 0), Vector2(size.x * 0.8, 0), Vector2(size.x * 0.25, size.y), Vector2(0, size.y)]), Color(1, 1, 1, 0.07), forma)
	if rarita == "fuoriclasse": # fuoriclasse: righe dorate sottili
		for i in 5:
			var y := size.y * (0.18 + i * 0.14)
			_dentro(PackedVector2Array([Vector2(0, y), Vector2(size.x, y - size.y * 0.1), Vector2(size.x, y - size.y * 0.1 + 1.5 * k), Vector2(0, y + 1.5 * k)]), Color(col[3], 0.18), forma)
	var b1 := _punti(0.0)
	b1.append(b1[0])
	draw_polyline(b1, Color(col[3], 0.9), 2.5 * k, true)
	var b2 := _punti(0.06)
	b2.append(b2[0])
	draw_polyline(b2, Color(col[2], 0.25), 1.2 * k, true)
	# valutazione, ruolo, rarità
	var tc: Color = col[2]
	var f_nero := T.font(900)
	var f_forte := T.font(T.PESO_FORTE)
	var x0 := size.x * 0.13
	draw_string(f_nero, Vector2(x0, size.y * 0.235), str(ovr), HORIZONTAL_ALIGNMENT_LEFT, -1, int(46 * k), tc)
	draw_string(f_forte, Vector2(x0 + 2 * k, size.y * 0.305), Lingua.t(D.ruolo_di(p)), HORIZONTAL_ALIGNMENT_LEFT, -1, int(19 * k), tc)
	draw_line(Vector2(x0, size.y * 0.33), Vector2(x0 + 44 * k, size.y * 0.33), Color(tc, 0.35), 1.2 * k)
	draw_string(f_forte, Vector2(x0 + 2 * k, size.y * 0.385), Lingua.t(str(Pk.NOMI_RARITA.get(rarita, ""))).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, int(9.5 * k), Color(tc, 0.75))
	# nome (rimpicciolito finché entra)
	var nome := str(p.get("name", "")).to_upper()
	var dim := int(19 * k)
	while dim > 8 and f_nero.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, dim).x > size.x * 0.8:
		dim -= 1
	var nw := f_nero.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, dim).x
	draw_string(f_nero, Vector2((size.x - nw) / 2.0, size.y * 0.635), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, dim, tc)
	draw_line(Vector2(size.x * 0.18, size.y * 0.665), Vector2(size.x * 0.82, size.y * 0.665), Color(tc, 0.3), 1.2 * k)
	# statistiche: due colonne di tre
	var chiavi: Array = STAT_PORTIERE if str(p.get("pos", "")) == "P" else STAT_CAMPO
	var fl := T.font(T.PESO_MEDIO)
	for i in 6:
		var x := size.x * (0.2 if i < 3 else 0.56)
		var y := size.y * (0.735 + (i % 3) * 0.068)
		draw_string(f_nero, Vector2(x, y), str(D.stat_of(p, chiavi[i][0])), HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * k), tc)
		draw_string(fl, Vector2(x + 26 * k, y), Lingua.t(chiavi[i][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * k), Color(tc, 0.8))
	draw_line(Vector2(size.x * 0.5, size.y * 0.69), Vector2(size.x * 0.5, size.y * 0.88), Color(tc, 0.25), 1.0 * k)
	# riflesso che attraversa la carta
	if lucido >= -0.5 and lucido <= 1.5:
		var cx := lerpf(-0.4, 1.4, lucido) * size.x
		var banda := PackedVector2Array([Vector2(cx, -10), Vector2(cx + 34 * k, -10), Vector2(cx - 50 * k, size.y + 10), Vector2(cx - 84 * k, size.y + 10)])
		_dentro(banda, Color(1, 1, 1, 0.42), forma)


## disegna la parte di poly che sta dentro la forma della carta
func _dentro(poly: PackedVector2Array, colore: Color, forma: PackedVector2Array) -> void:
	for pezzo: PackedVector2Array in Geometry2D.intersect_polygons(poly, forma):
		if pezzo.size() >= 3:
			draw_colored_polygon(pezzo, colore)
