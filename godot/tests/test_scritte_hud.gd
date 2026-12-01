# Scritte della partita dentro lo schermo (Luis 2026-12-01: "alcune scritte sono a metà perché vanno fuori schermo",
# "Fuorigioco", "Dribbling fallito/riuscito"): la scritta grande e la nota del giochetto si rimpiccioliscono (e al
# minimo vanno a capo) finché stanno nei 390 punti dello schermo meno i margini.
extends "test_base.gd"

const Hud := preload("res://scripts/partita/hud_partita.gd")

const SCHERMO := 390.0

# tutte le scritte grandi della partita (gioco.gd, prove, allenamento)
const GRANDI: Array[String] = ["Dribbling fallito", "Fuorigioco", "Si torna alla punizione", "Colpo di testa!",
	"Al volo!", "Calcio d'angolo", "Allenamento finito!", "Vantaggio!", "Respinta!", "Sponda!", "Scatto!",
	"Parata!", "Palo!", "GOL!", "Gol subito", "RIGORE!", "Ammonito", "Espulso!", "Fallo", "DERBY!", "Amichevole",
	"Campionato · Giornata 18", "Punizioni lontane", "Allenamento libero"]


func _font() -> Font:
	var f := FontVariation.new()
	f.base_font = ThemeDB.fallback_font
	f.variation_embolden = Hud.FONT_GRASSETTO
	return f


func _entra(font: Font, testo: String, dim: int, largo: float) -> bool:
	var d := Hud.dim_che_entra(font, testo, dim, largo, Hud.BIG_DIM_MIN, float(Hud.BIG_CONTORNO))
	var t := testo
	if Hud.larghezza_testo(font, t, d) + Hud.BIG_CONTORNO > largo:
		t = Hud._a_capo(t, font, d, largo - Hud.BIG_CONTORNO)
	return Hud.larghezza_testo(font, t, d) + Hud.BIG_CONTORNO <= largo + 0.5


func test_scritte_grandi_dentro_lo_schermo() -> bool:
	var font := _font()
	var largo := SCHERMO - 2.0 * Hud.BIG_MARGINE
	var prima_fuori := 0
	for t in GRANDI:
		if Hud.larghezza_testo(font, t, Hud.BIG_DIM) + Hud.BIG_CONTORNO > largo:
			prima_fuori += 1
		check(_entra(font, t, Hud.BIG_DIM, largo), "scritta dentro lo schermo: %s" % t)
	check(prima_fuori > 0, "almeno una scritta a carattere pieno sborda (il caso di Luis)")
	return done()


func test_nomi_dei_giochetti_dentro_lo_schermo() -> bool:
	var font := _font()
	var largo := SCHERMO - 2.0 * Hud.BIG_MARGINE
	var n := 0
	for nome in _nomi_giochetti():
		n += 1
		check(_entra(font, nome + "!", Hud.NOTA_DIM, largo), "nome del giochetto dentro lo schermo: %s" % nome)
	check(n >= 20, "letti i nomi dei giochetti (%d)" % n)
	return done()


func test_carattere_si_riduce_solo_se_serve() -> bool:
	var font := _font()
	eq(Hud.dim_che_entra(font, "GOL!", Hud.BIG_DIM, 362.0), Hud.BIG_DIM, "scritta corta: carattere pieno")
	var d := Hud.dim_che_entra(font, "Si torna alla punizione", Hud.BIG_DIM, 362.0)
	check(d < Hud.BIG_DIM and d >= Hud.BIG_DIM_MIN, "scritta lunga: carattere più piccolo (%d)" % d)
	check(Hud.larghezza_testo(font, "Si torna alla punizione", d) <= 362.0, "e ci sta")
	eq(Hud.dim_che_entra(font, "una scritta lunghissima che non entrerà mai in una riga sola", 46, 362.0),
		Hud.BIG_DIM_MIN, "al minimo si ferma (poi va a capo)")
	return done()


# nomi dei giochetti dalla tabella del motore (sim/skill.gd)
func _nomi_giochetti() -> Array[String]:
	var r: Array[String] = []
	var src := FileAccess.get_file_as_string("res://sim/skill.gd")
	var re := RegEx.new()
	re.compile("\"name\":\\s*\"([^\"]+)\"")
	for m in re.search_all(src):
		r.append(m.get_string(1))
	return r
