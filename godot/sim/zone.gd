# Zone di movimento (Luis 2026-12-04: "dai a ogni giocatore dei quadrati (ovviamente invisibili) per cui hanno dei
# massimi range di movimento. Poi quei quadrati si spostano in base alle istruzioni date. Ovviamente se difendo e
# quel giocatore lo muovo io allora può andare, ma finita la linea lui torna alla sua posizione", con una foto di una
# griglia di caselle accese per ruolo). Opzione "zone" del Match (predefinita false, la accende il gioco tranne lezioni
# e prove di tiro; spenta = motore identico).
# Il campo è una griglia di COLONNE × RIGHE caselle: 5 corsie (fascia, mezzo spazio, centro, mezzo spazio, fascia) e
# 6 fasce di ~16,7 m dalla propria linea di fondo (riga 0 = la propria area, riga 5 = quella avversaria). Ogni ruolo ha
# le sue caselle senza palla (CASELLE_DIF) e con la palla (CASELLE_ATT): [colonne verso il centro dalla sua corsia,
# prima riga, ultima riga]; i ruoli centrali allargano le colonne da tutte e due le parti. Le istruzioni spostano le
# righe o aggiungono/tolgono la colonna più interna (ISTR_ZONA). Dopo la scelta della meta (assign) la meta finisce nel
# punto più vicino delle sue caselle. Restano liberi: chi ha il pallone, chi la persona muove col dito o con una linea
# disegnata (finita la linea torna nella zona), chi va sul pallone libero o lo riceve, chi pressa, copre o esce sul
# portatore (scelti tra chi ha il portatore vicino alle sue caselle, zonaPen), le marcature sugli angoli, i colpi di
# testa, il portiere. Niente numeri casuali.
extends "istruzioni_gioco.gd"

const COLONNE := 5
const RIGHE := 6
## ruoli larghi (la corsia del posto è la fascia): [quante colonne verso il centro, prima riga, ultima riga]
const LARGHI := ["TD", "TS", "ED", "ES", "QD", "QS", "AD", "AS"]
const CASELLE_DIF := {
	"T": [[0, 0, 2], [1, 0, 1]],             # terzino
	"Q": [[0, 0, 3], [1, 0, 1]],             # quinto della difesa a tre (esterno che rientra a cinque)
	"E": [[0, 1, 3], [1, 1, 2]],             # esterno di centrocampo
	"A": [[0, 2, 5], [1, 4, 5]],             # ala (anche in alto, sul terzino avversario)
	"DC": [[0, 0, 2], [1, 0, 1]],
	"CDC": [[0, 0, 3], [1, 1, 2]],
	"CC": [[0, 1, 3], [1, 1, 3]],
	"COC": [[0, 2, 3], [1, 2, 3]],
	"ATT": [[0, 3, 5], [1, 3, 4]],
}
const CASELLE_ATT := {
	"T": [[0, 0, 4], [1, 0, 2]],
	"Q": [[0, 1, 5], [1, 1, 3]],
	"E": [[0, 1, 5], [1, 2, 4]],
	"A": [[0, 2, 5], [1, 3, 5]],
	"DC": [[0, 0, 3], [1, 0, 2]],
	"CDC": [[0, 1, 3], [1, 1, 3]],
	"CC": [[0, 1, 4], [1, 2, 4]],
	"COC": [[0, 2, 5], [1, 3, 5]],
	"ATT": [[0, 3, 5], [1, 3, 5]],
}
## istruzione → scelta → [fase ("d" senza palla, "a" con la palla), righe in più in basso (−) / in alto della prima
## riga, ... dell'ultima riga, colonne verso il centro in più (+) o in meno (−)]
const ISTR_ZONA := {
	"spinta": {"bloccato": ["a", 0, -2, 0], "sovrapposizione": ["a", 0, 1, 0]},
	"salita": {"linea": ["a", 0, -1, 0], "sale": ["a", 0, 1, 0]},
	"marcatura": {"copre": ["d", 0, -1, 0], "stretta": ["d", 0, 1, 0]},
	"mediano": {"abbassa": ["a", -1, -1, 0], "accompagna": ["a", 0, 1, 0]},
	"mezzala": {"copertura": ["a", 0, -1, 0], "box": ["a", 0, 1, 0]},
	"ampiezza": {"linea": ["a", 0, 0, -1], "dentro": ["a", 0, 0, 1]},
	"area": {"tra_linee": ["a", 0, -1, 0], "inserimento": ["a", 1, 0, 0]},
	"cross": {"fuori": ["a", 0, -1, 0], "secondo_palo": ["a", 0, 0, 2]},
	"movimento": {"incontro": ["a", -1, -1, 0], "profondita": ["a", 1, 0, 0]},
	"pressing": {"posizione": ["d", 0, -1, 0], "pressa": ["d", 0, 1, 0]},
	"ripiego": {"alto": ["d", 1, 0, 0], "torna": ["d", -1, 0, 1]},
	"ripiego_coc": {"alto": ["d", 1, 0, 0], "aiuta": ["d", -1, 0, 0]},
	"pressione": {"resta": ["d", 1, 0, 0], "pressa": ["d", 0, 1, 0]},
}
const ZONA_MARGINE := 1.5      # m: la meta resta dentro le caselle di tanto dai bordi (niente corse lungo il bordo)
const ZONA_PRESSA_M := 6.0     # m: chi ha il portatore entro tanto dalle sue caselle può andargli addosso ...
const ZONA_PEN := 20.0         # ... gli altri si scelgono come se fossero più lontani di tanto (più i metri fuori)
## rientro dal fuorigioco (Luis 2026-12-04: "in attacco a volte i giocatori vanno in area e rimangono lì in
## fuorigioco"): la linea avversaria sale o il portatore rallenta, chi corre in area si trova oltre la linea con la meta
## appena dietro e ci torna camminando (misura tools/misura_fuorigioco.gd: 95% in area, meta quasi sempre dietro). Col
## pallone di un compagno chi è oltre di FUORI_OLTRE torna di corsa FUORI_RIENTRO dietro la linea.
const FUORI_OLTRE := 0.3
const FUORI_RIENTRO := 1.5

var zoneOn: bool = false


func zoneOpzioni(o: Dictionary) -> void:
	zoneOn = bool(o.get("zone", false))


## ruolo per la zona: quello del posto se c'è, altrimenti dal gruppo (pos) e da quanto è largo il posto; l'esterno di
## centrocampo di una squadra con tre difensori è un quinto (QD/QS)
func ruoloZona(p: R.Player) -> String:
	var r := p.ruolo
	if r == "" or not (r in LARGHI or CASELLE_DIF.has(r)):
		var largo: bool = absf(p.bx) > 0.6
		var dx: bool = p.bx > 0.0
		match p.pos:
			"D":
				r = ("TD" if dx else "TS") if largo else "DC"
			"C":
				r = ("ED" if dx else "ES") if largo else "CC"
			"A":
				r = ("AD" if dx else "AS") if largo else "ATT"
			_:
				return ""
	if (r == "ED" or r == "ES") and back3[p.team]:
		r = "QD" if r == "ED" else "QS"
	return r


static func _chiave(r: String) -> String:
	return r.substr(0, 1) if r in LARGHI else r


## colonna della griglia (0 = fascia sinistra, 4 = fascia destra) di una x del campo
static func colonna(x: float) -> int:
	return clampi(int(floor((x / HW + 1.0) * 0.5 * COLONNE)), 0, COLONNE - 1)


## caselle del giocatore adesso: Array di Vector2i (colonna, riga); riga 0 = la sua area, riga 5 = quella avversaria
func caselle(p: R.Player, attacca: bool) -> Array:
	if p.pos == "P":
		return []
	return caselle_ruolo(ruoloZona(p), p.bx, p.src.get("istr"), attacca)


## caselle di un ruolo (anche QD/QS) nel posto di larghezza bx con le istruzioni istr (anche per i menu, senza partita)
static func caselle_ruolo(r: String, bx: float, istr: Variant, attacca: bool) -> Array:
	if r == "" or not (CASELLE_DIF.has(_chiave(r))):
		return []
	var base: Array = (CASELLE_ATT if attacca else CASELLE_DIF)[_chiave(r)]
	var dr0: int = 0
	var dr1: int = 0
	var dcol: int = 0
	if istr is Dictionary and not (istr as Dictionary).is_empty():
		var del_r := r.replace("Q", "E") if r.begins_with("Q") else r
		for k: String in Istr.del_ruolo(del_r):
			var v: Variant = ISTR_ZONA.get(k, {}).get(Istr.di(istr, k))
			if v == null or String(v[0]) != ("a" if attacca else "d"):
				continue
			dr0 += int(v[1])
			dr1 += int(v[2])
			dcol += int(v[3])
	# colonne verso il centro: righe di ogni colonna (le colonne aggiunte copiano la più interna)
	var righe: Array = []
	for e: Array in base:
		righe.append([int(e[1]), int(e[2])])
	while dcol > 0:
		righe.append(righe[-1])
		dcol -= 1
	while dcol < 0 and righe.size() > 1:
		righe.pop_back()
		dcol += 1
	var c: int = colonna(bx * HW)
	var largo: bool = r in LARGHI
	var verso: int = -1 if bx > 0.0 else 1 # verso il centro
	var out: Array = []
	var visti := {}
	for k in righe.size():
		var r0: int = clampi(int(righe[k][0]) + dr0, 0, RIGHE - 1)
		var r1: int = clampi(int(righe[k][1]) + dr1, r0, RIGHE - 1)
		var cols: Array = [c + verso * k] if largo else ([c] if k == 0 else [c - k, c + k])
		for cc: int in cols:
			if cc < 0 or cc >= COLONNE:
				continue
			for rr in range(r0, r1 + 1):
				var v2 := Vector2i(cc, rr)
				if not visti.has(v2):
					visti[v2] = true
					out.append(v2)
	return out


## rettangolo del campo (x0, y0 in coordinata di squadra = metri dalla propria linea di fondo, larghezza, altezza)
static func rettangolo(v: Vector2i) -> Rect2:
	var w: float = 2.0 * HW / COLONNE
	var h: float = L / RIGHE
	return Rect2(-HW + v.x * w, v.y * h, w, h)


## punto delle caselle più vicino a (x, f) (f = metri dalla propria linea di fondo), ristrette di g dai bordi;
## Vector3(x, f, distanza)
static func piu_vicino(cas: Array, x: float, f: float, g: float = 0.0) -> Vector3:
	var best := Vector3(x, f, INF)
	for v: Vector2i in cas:
		var rr := rettangolo(v)
		var gx: float = minf(g, rr.size.x * 0.5)
		var gy: float = minf(g, rr.size.y * 0.5)
		var qx: float = clampf(x, rr.position.x + gx, rr.end.x - gx)
		var qf: float = clampf(f, rr.position.y + gy, rr.end.y - gy)
		var d: float = C.hyp(qx - x, qf - f)
		if d < best.z:
			best = Vector3(qx, qf, d)
			if d == 0.0:
				break
	return best


## ai.gd computeChasers: chi pressa, copre o esce sul portatore si sceglie tra chi ha (x, y) entro ZONA_PRESSA_M dalle
## sue caselle senza palla; gli altri contano come più lontani di ZONA_PEN più i metri fuori
func zonaPen(p: R.Player, x: float, y: float) -> float:
	if not zoneOn or p.pos == "P" or ball.owner == null or ball.owner.team == p.team:
		return 0.0
	var cas := caselle(p, false)
	if cas.is_empty():
		return 0.0
	var dir: float = -1.0 if p.team else 1.0
	var d: float = piu_vicino(cas, x, y * dir + HL).z
	return 0.0 if d <= ZONA_PRESSA_M else ZONA_PEN + d - ZONA_PRESSA_M


## la meta di p resta libera dalla zona? (vedi in cima)
func zonaLibera(p: R.Player) -> bool:
	var tm := p.team
	var b := ball
	if p == b.owner or p.state != "play" or p.stickT > 0.0:
		return true
	if human[tm] and ctrl[tm] == p and move[tm] != null:
		return true
	if runOf(p) != null:
		return true
	if headWin != null or headGive != null:
		return true
	if b.owner == null:
		var ch: R.Chase = chase[tm]
		if ch != null and (ch.p == p or ch.p2 == p):
			return true
	elif b.owner.team != tm:
		if presser[tm] == p or presser2[tm] == p or cover[tm] == p or blocker[tm] == p:
			return true
		if hPress != null and (hPress[tm] as Array).has(p):
			return true
		if human[tm] and ctrl[tm] == p:
			return true # il controllato senza dito fa contenimento sul portatore (ai.gd defend)
	if rifiniture and cornerMarks.has(tm * 11 + p.i):
		return true
	return false


## la squadra di p attacca adesso? (pallone suo, o pallone libero che viene da un suo calcio)
func attaccaZona(p: R.Player) -> bool:
	var b := ball
	return (b.owner.team == p.team) if b.owner != null else (b.kick != null and b.kick.team == p.team)


## vedi FUORI_OLTRE; non chi ha il pallone, chi segue una linea della persona o chi taglia apposta (attacco.gd _gamble)
func rientroFuorigioco(p: R.Player) -> void:
	var b := ball
	var c := b.owner
	var tm := p.team
	if c == null or c.team != tm or c == p or runOf(p) != null or _gambling(p) or p.stickT > 0.0:
		return
	if human[tm] and ctrl[tm] == p and move[tm] != null:
		return
	var dir: float = -1.0 if tm else 1.0
	var line: float = maxf(float(offLine[tm]), b.y * dir)
	if p.y * dir <= line + FUORI_OLTRE:
		return
	if p.ty * dir > line - FUORI_RIENTRO:
		p.ty = (line - FUORI_RIENTRO) * dir
	p.sprint = true


func assign(p: R.Player) -> void:
	super(p)
	if not zoneOn or phase != "play" or p.pos == "P" or p.off:
		return
	rientroFuorigioco(p)
	if zonaLibera(p):
		return
	var cas := caselle(p, attaccaZona(p))
	if cas.is_empty():
		return
	var dir: float = -1.0 if p.team else 1.0
	var q := piu_vicino(cas, p.tx, p.ty * dir + HL, ZONA_MARGINE)
	p.tx = q.x
	p.ty = (q.y - HL) * dir
