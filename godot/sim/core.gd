# Motore partita — costanti, formazioni, statistiche e fisica del pallone (porting di src/sim/core.js).
# Coordinate: x = larghezza (-HW..HW), y = lunghezza (-HL..HL), h = altezza.
# La squadra 0 attacca verso +y, la squadra 1 verso -y.
# Tutti i numeri sono float a 64 bit come in JS; le operazioni sono scritte nello stesso ordine del JS
# (anche l'ordine delle somme conta per avere gli stessi bit).
class_name SimCore
extends RefCounted

const R := preload("records.gd")
const Ruoli := preload("ruoli.gd")

const W := 64.0
const L := 100.0
const HW := W / 2.0
const HL := L / 2.0
const GW := 7.32
const GH := 2.44
const BOX_W := 40.32
const BOX_D := 16.5
const SIX_W := 18.32
const SIX_D := 5.5
const PEN_D := 11.0
const CIRCLE := 9.15
const G := 11.5
const ROLL := 5.0
const GK_HAND_HI := 2.8 # sui cross avversari il portiere prende il pallone con le mani, saltando, fino a questa altezza (m)

# [ruolo, x (-1..1), y (0 = propria porta .. 1 = porta avversaria)]
const FORMATIONS := {
	"4-4-2": [["P", 0.0, 0.03], ["D", -0.72, 0.2], ["D", -0.24, 0.16], ["D", 0.24, 0.16], ["D", 0.72, 0.2], ["C", -0.78, 0.44], ["C", -0.26, 0.4], ["C", 0.26, 0.4], ["C", 0.78, 0.44], ["A", -0.22, 0.66], ["A", 0.22, 0.66]],
	"4-3-3": [["P", 0.0, 0.03], ["D", -0.72, 0.2], ["D", -0.24, 0.16], ["D", 0.24, 0.16], ["D", 0.72, 0.2], ["C", -0.5, 0.42], ["C", 0.0, 0.37], ["C", 0.5, 0.42], ["A", -0.72, 0.64], ["A", 0.0, 0.69], ["A", 0.72, 0.64]],
	"3-5-2": [["P", 0.0, 0.03], ["D", -0.5, 0.19], ["D", 0.0, 0.16], ["D", 0.5, 0.19], ["C", -0.85, 0.45], ["C", -0.4, 0.41], ["C", 0.0, 0.36], ["C", 0.4, 0.41], ["C", 0.85, 0.45], ["A", -0.22, 0.66], ["A", 0.22, 0.66]],
	"4-2-3-1": [["P", 0.0, 0.03], ["D", -0.72, 0.2], ["D", -0.24, 0.16], ["D", 0.24, 0.16], ["D", 0.72, 0.2], ["C", -0.25, 0.35], ["C", 0.25, 0.35], ["C", -0.7, 0.53], ["C", 0.0, 0.52], ["C", 0.7, 0.53], ["A", 0.0, 0.7]],
	# solo Godot (Luis 2026-11-24): le 4 del web restano le prime, identiche (confronti col JS)
	"4-5-1": [["P", 0.0, 0.03], ["D", -0.72, 0.2], ["D", -0.24, 0.16], ["D", 0.24, 0.16], ["D", 0.72, 0.2], ["C", -0.84, 0.44], ["C", -0.42, 0.4], ["C", 0.0, 0.36], ["C", 0.42, 0.4], ["C", 0.84, 0.44], ["A", 0.0, 0.67]],
	"3-4-3": [["P", 0.0, 0.03], ["D", -0.5, 0.19], ["D", 0.0, 0.16], ["D", 0.5, 0.19], ["C", -0.8, 0.43], ["C", -0.26, 0.39], ["C", 0.26, 0.39], ["C", 0.8, 0.43], ["A", -0.7, 0.64], ["A", 0.0, 0.69], ["A", 0.7, 0.64]],
	# 2026-12-04 (Luis): tolto il 5-3-2 ("togli i moduli con 5 difensori", MODULI_TOLTI), aggiunti 3-4-2-1 e 3-4-1-2
	"3-4-2-1": [["P", 0.0, 0.03], ["D", -0.5, 0.19], ["D", 0.0, 0.16], ["D", 0.5, 0.19], ["C", -0.8, 0.43], ["C", -0.26, 0.39], ["C", 0.26, 0.39], ["C", 0.8, 0.43], ["A", -0.32, 0.57], ["A", 0.32, 0.57], ["A", 0.0, 0.7]],
	"3-4-1-2": [["P", 0.0, 0.03], ["D", -0.5, 0.19], ["D", 0.0, 0.16], ["D", 0.5, 0.19], ["C", -0.8, 0.43], ["C", -0.26, 0.38], ["C", 0.26, 0.38], ["C", 0.8, 0.43], ["C", 0.0, 0.53], ["A", -0.22, 0.67], ["A", 0.22, 0.67]],
	"4-1-4-1": [["P", 0.0, 0.03], ["D", -0.72, 0.2], ["D", -0.24, 0.16], ["D", 0.24, 0.16], ["D", 0.72, 0.2], ["C", 0.0, 0.31], ["C", -0.78, 0.47], ["C", -0.27, 0.45], ["C", 0.27, 0.45], ["C", 0.78, 0.47], ["A", 0.0, 0.69]],
	# Luis 2026-11-26 (ruoli specifici: il ruolo di ogni posto è in sim/ruoli.gd, POSTI)
	"4-2-4": [["P", 0.0, 0.03], ["D", -0.72, 0.2], ["D", -0.24, 0.16], ["D", 0.24, 0.16], ["D", 0.72, 0.2], ["C", -0.26, 0.38], ["C", 0.26, 0.38], ["A", -0.76, 0.63], ["A", -0.24, 0.68], ["A", 0.24, 0.68], ["A", 0.76, 0.63]],
	"4-3-2-1": [["P", 0.0, 0.03], ["D", -0.72, 0.2], ["D", -0.24, 0.16], ["D", 0.24, 0.16], ["D", 0.72, 0.2], ["C", -0.5, 0.4], ["C", 0.0, 0.36], ["C", 0.5, 0.4], ["A", -0.32, 0.57], ["A", 0.32, 0.57], ["A", 0.0, 0.7]],
	"4-2-2-2": [["P", 0.0, 0.03], ["D", -0.72, 0.2], ["D", -0.24, 0.16], ["D", 0.24, 0.16], ["D", 0.72, 0.2], ["C", -0.25, 0.34], ["C", 0.25, 0.34], ["C", -0.44, 0.51], ["C", 0.44, 0.51], ["A", -0.22, 0.68], ["A", 0.22, 0.68]],
	"4-3-3 offensivo": [["P", 0.0, 0.03], ["D", -0.72, 0.2], ["D", -0.24, 0.16], ["D", 0.24, 0.16], ["D", 0.72, 0.2], ["C", -0.3, 0.38], ["C", 0.3, 0.38], ["C", 0.0, 0.52], ["A", -0.72, 0.65], ["A", 0.0, 0.7], ["A", 0.72, 0.65]],
	"4-3-3 difensivo": [["P", 0.0, 0.03], ["D", -0.72, 0.2], ["D", -0.24, 0.16], ["D", 0.24, 0.16], ["D", 0.72, 0.2], ["C", 0.0, 0.3], ["C", -0.38, 0.43], ["C", 0.38, 0.43], ["A", -0.72, 0.64], ["A", 0.0, 0.69], ["A", 0.72, 0.64]],
	"4-1-2-1-2 largo": [["P", 0.0, 0.03], ["D", -0.72, 0.2], ["D", -0.24, 0.16], ["D", 0.24, 0.16], ["D", 0.72, 0.2], ["C", 0.0, 0.3], ["C", -0.76, 0.39], ["C", 0.76, 0.39], ["C", 0.0, 0.54], ["A", -0.22, 0.68], ["A", 0.22, 0.68]],
}
## posti diversi solo nel gioco Godot (squadre con "moduli": true; i confronti col JS usano FORMATIONS): nel 3-5-2 i
## due mediani più bassi e il trequartista più alto (Luis 2026-11-26)
const FORMATIONS_GODOT := {
	"3-5-2": [["P", 0.0, 0.03], ["D", -0.5, 0.19], ["D", 0.0, 0.16], ["D", 0.5, 0.19], ["C", -0.85, 0.45], ["C", -0.3, 0.35], ["C", 0.0, 0.52], ["C", 0.3, 0.35], ["C", 0.85, 0.45], ["A", -0.22, 0.67], ["A", 0.22, 0.67]],
}
## formazioni del web (src/sim.js): le squadre della CPU tirano a sorte tra queste come il JS (Carriera.aiMatchTeam)
const FORMATIONS_WEB := ["4-4-2", "4-3-3", "3-5-2", "4-2-3-1"]
## per ogni formazione del web la "cugina" solo Godot che la CPU può usare al suo posto (Carriera.formazioneDi)
const FORMAZIONE_CUGINA := {"4-4-2": "4-5-1", "4-3-3": "3-4-3", "3-5-2": "3-4-1-2", "4-2-3-1": "4-1-4-1"}
## moduli tolti → quello che prende il loro posto nei salvataggi (Carriera.completa, slotFormazioni)
const MODULI_TOLTI := {"5-3-2": "3-5-2"}
## tutte le formazioni solo Godot che la CPU può usare al posto di quella del web (la prima è la cugina di sempre)
const FORMAZIONE_CUGINE := {
	"4-4-2": ["4-5-1", "4-2-4", "4-2-2-2"],
	"4-3-3": ["3-4-3", "4-3-3 offensivo", "4-3-3 difensivo"],
	"3-5-2": ["3-4-1-2", "4-1-2-1-2 largo"],
	"4-2-3-1": ["4-1-4-1", "4-3-2-1", "3-4-2-1"],
}
## nome breve e una riga di spiegazione per il menu Formazione della Rosa
const FORMAZIONE_SPIEGA := {
	"4-4-2": "Classica: due punte e quattro a centrocampo, coperta in ogni zona.",
	"4-3-3": "Tre attaccanti larghi, ali che puntano il fondo e crossano.",
	"3-5-2": "Tre dietro, due mediani, due esterni e un trequartista per le due punte.",
	"4-2-3-1": "Due mediani, due esterni e un trequartista dietro all'unica punta.",
	"4-5-1": "Cinque a centrocampo e una punta sola: compatta, si chiude bene.",
	"3-4-3": "Tre difensori e tre attaccanti: tanta gente in avanti, rischiosa.",
	"3-4-2-1": "Tre dietro, quattro in mezzo e tre attaccanti: due mezze punte e la punta.",
	"3-4-1-2": "Tre dietro, quattro in mezzo, un trequartista dietro alle due punte.",
	"4-1-4-1": "Un mediano davanti alla difesa, quattro in mezzo, una punta.",
	"4-2-4": "Due ali e due punte: quattro davanti, solo due in mezzo a coprire.",
	"4-3-2-1": "Albero di Natale: due mezze punte strette dietro al centravanti.",
	"4-2-2-2": "Due mediani, due trequartisti e due punte: tutto per vie centrali.",
	"4-3-3 offensivo": "Come il 4-3-3, ma con un trequartista dietro ai tre davanti.",
	"4-3-3 difensivo": "Come il 4-3-3, ma con un mediano basso davanti alla difesa.",
	"4-1-2-1-2 largo": "Rombo largo: mediano, due esterni, trequartista e due punte.",
}

# Colpi di testa (`tes`): i giocatori dei salvataggi vecchi non ce l'hanno e lo si ricava da fisico e tiro,
# con un aggiustamento per ruolo e una piccola variazione fissa presa dalle altre statistiche (niente numeri casuali,
# così lo stesso giocatore ha sempre lo stesso valore). Non viene scritto nel salvataggio.
const TES_ROLE := {"P": -5, "D": 8, "C": -1, "A": 2}
const POSPEN := {"PP": 1.0, "DD": 1.0, "CC": 1.0, "AA": 1.0, "DC": 0.92, "CD": 0.92, "CA": 0.92, "AC": 0.92, "DA": 0.82, "AD": 0.82}


static func clamp_(v: float, a: float, b: float) -> float:
	return a if v < a else (b if v > b else v)


# Math.hypot di V8, rifatto passo per passo (normalizza sul massimo e somma con la compensazione di Kahan):
# sqrt(a*a + b*b) differisce dal risultato di V8 nell'ultima cifra in circa un caso su tre, e la partita divergerebbe.
static func hyp(a: float, b: float) -> float:
	a = absf(a)
	b = absf(b)
	var mx: float = 0.0
	if a > mx:
		mx = a
	if b > mx:
		mx = b
	if mx == 0.0:
		return 0.0
	var n: float = a / mx
	var s1: float = n * n
	n = b / mx
	var summand: float = n * n
	return sqrt(s1 + summand) * mx


# Math.hypot con tre argomenti (Kahan completo: qui la compensazione può non essere zero)
static func hyp3(a: float, b: float, c: float) -> float:
	a = absf(a)
	b = absf(b)
	c = absf(c)
	var mx: float = 0.0
	if a > mx:
		mx = a
	if b > mx:
		mx = b
	if c > mx:
		mx = c
	if mx == 0.0:
		return 0.0
	var sum: float = 0.0
	var comp: float = 0.0
	for v: float in [a, b, c]:
		var n: float = v / mx
		var summand: float = n * n - comp
		var prelim: float = sum + summand
		comp = (prelim - sum) - summand
		sum = prelim
	return sqrt(sum) * mx


# Math.sign del JS (tiene lo zero col segno: -0 resta -0)
static func sign_(x: float) -> float:
	if x > 0.0:
		return 1.0
	if x < 0.0:
		return -1.0
	return x


# Math.round del JS: arrotonda la metà verso +infinito (round di Godot la allontana dallo zero)
static func round_(x: float) -> float:
	return floor(x + 0.5)


# `x || d` del JS per i numeri: d se x è 0 (o NaN)
static func orf(x: float, d: float) -> float:
	return d if (x == 0.0 or is_nan(x)) else x


static func formationNames() -> Array:
	return FORMATIONS.keys()


## posti [gruppo, x, y] del modulo; godot = true (gioco, squadre con "moduli") usa le posizioni di FORMATIONS_GODOT
static func schema(modulo: String, godot: bool = true) -> Array:
	if godot and FORMATIONS_GODOT.has(modulo):
		return FORMATIONS_GODOT[modulo]
	return FORMATIONS.get(modulo, FORMATIONS["4-4-2"])


## schema del modulo col ruolo specifico al posto del gruppo: [ruolo, x, y] (menu della Rosa)
static func schema_ruoli(modulo: String) -> Array:
	var F := schema(modulo)
	var rr: Array = Ruoli.posti(modulo, F)
	var out: Array = []
	for i in F.size():
		out.append([rr[i], F[i][1], F[i][2]])
	return out


static func headingOf(src: Dictionary) -> float:
	var tes: Variant = src.get("tes")
	if typeof(tes) == TYPE_FLOAT or typeof(tes) == TYPE_INT:
		return float(tes)
	var vary: int = ((int(src.get("vel", 0)) * 7 + int(src.get("dri", 0)) * 13 + int(src.get("pas", 0)) * 3) % 9) - 4
	var base: float = float(int(src.get("fis", 0)) + int(src.get("tir", 0))) / 2.0
	return clamp_(round_(base + TES_ROLE.get(src.get("pos", ""), 0) + vary), 18.0, 99.0)


## ruoloPosto (facoltativo) = ruolo specifico del posto (sim/ruoli.gd): se il giocatore ha il suo `ruolo`, il malus
## fuori ruolo viene da Ruoli.fattore (seconda scelta e ruoli compatibili quasi niente); senza, POSPEN come sempre
static func effStats(src: Dictionary, slotPos: String, ruoloPosto: String = "") -> R.Stats:
	var f: float = POSPEN.get(String(src.get("pos", "")) + slotPos, 0.6)
	var m := 0.0 # malus fisso su ogni statistica (seconda scelta -2, compatibili -5: Ruoli.meno, Luis 2026-12-08)
	if ruoloPosto != "" and src.get("ruolo") is String and Ruoli.GRUPPO.has(src.ruolo):
		f = Ruoli.fattore(src, ruoloPosto)
		m = Ruoli.meno(src, ruoloPosto)
	var s := R.Stats.new()
	s.vel = maxf(1.0, float(src.get("vel", 0)) - m)
	s.tir = maxf(1.0, float(src.get("tir", 0)) * f - m)
	s.pas = maxf(1.0, float(src.get("pas", 0)) * f - m)
	s.dri = maxf(1.0, float(src.get("dri", 0)) * f - m)
	s.dif = maxf(1.0, float(src.get("dif", 0)) * f - m)
	s.fis = maxf(1.0, float(src.get("fis", 0)) - m)
	s.por = float(src.get("por", 0))
	s.tes = maxf(1.0, headingOf(src) * f - m)
	if m == 0.0: # senza malus fisso esattamente come prima (confronti col JS)
		s.vel = float(src.get("vel", 0))
		s.fis = float(src.get("fis", 0))
		s.tir = float(src.get("tir", 0)) * f
		s.pas = float(src.get("pas", 0)) * f
		s.dri = float(src.get("dri", 0)) * f
		s.dif = float(src.get("dif", 0)) * f
		s.tes = headingOf(src) * f
	if slotPos == "P" and src.get("pos", "") != "P":
		s.por = minf(float(src.get("por", 0)), 25.0)
	if src.get("sub") is Dictionary:
		s.sub = subEff(src.sub, f, slotPos == "P" and src.get("pos", "") != "P", m)
	return s


## sotto-statistiche col malus del ruolo, come le loro grandi in effStats: vel, fis e por senza malus,
## le altre ×f; il portiere fuori ruolo al massimo 25 come `por`
## m = malus fisso (seconda scelta, compatibili) su tutte tranne `por`
static func subEff(sub: Dictionary, f: float, gkFuori: bool, m: float = 0.0) -> Dictionary:
	var out := {}
	for k: String in sub:
		if not R.GRANDE_DI.has(k):
			continue
		var g: String = R.GRANDE_DI[k]
		var v: float = float(sub[k])
		if g == "por":
			out[k] = minf(v, 25.0) if gkFuori else v
		elif g == "vel" or g == "fis":
			out[k] = v if m == 0.0 else maxf(1.0, v - m)
		else:
			out[k] = v * f if m == 0.0 else maxf(1.0, v * f - m)
	return out


## roll = attrito del rotolamento (m/s²): la partita passa il suo (meteo, SimMatch.roll); senza, ROLL come sempre
static func ballPhys(s: R.Ball, dt: float, roll: float = ROLL) -> void:
	if s.ct > 0.0:
		s.vx += s.cax * dt
		s.vy += s.cay * dt
		s.ct -= dt
	s.x += s.vx * dt
	s.y += s.vy * dt
	if s.h > 0.0 or s.vh > 0.0:
		s.vh -= G * dt
		s.h += s.vh * dt
		if s.h <= 0.0:
			s.h = 0.0
			if s.vh < -2.2:
				s.vh = -s.vh * 0.5
				s.vx *= 0.8
				s.vy *= 0.8
			else:
				s.vh = 0.0
	else:
		var v: float = hyp(s.vx, s.vy)
		if v > 0.0:
			var nv: float = maxf(0.0, v - roll * dt)
			s.vx *= nv / v
			s.vy *= nv / v


# distanza del punto P dal segmento A-B e posizione t (0..1) del punto più vicino: [d, t]
static func segInfo(px: float, py: float, ax: float, ay: float, bx: float, by: float) -> PackedFloat64Array:
	var dx: float = bx - ax
	var dy: float = by - ay
	var l2: float = orf(dx * dx + dy * dy, 1e-9)
	var t: float = clamp_(((px - ax) * dx + (py - ay) * dy) / l2, 0.0, 1.0)
	return PackedFloat64Array([hyp(px - (ax + dx * t), py - (ay + dy * t)), t])
