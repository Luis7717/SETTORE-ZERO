# Obiettivi della dirigenza e rivalità (solo versione Godot).
# - Obiettivo: a inizio stagione, dalla forza della mia squadra rispetto alle altre della divisione (posto nella
#   classifica delle forze): titolo / promozione / metà classifica / salvezza. A fine stagione premio o penalità in
#   soldi del mercato, in proporzione agli incassi della divisione. Stato in s.obiettivo.
# - Rivale: la squadra della mia divisione con la forza più vicina alla mia (scelta una volta e tenuta finché resta
#   nella mia divisione). Partita contro la rivale = derby: premio in più se si vince. Stato in s.rivale.
# Niente numeri casuali: le scelte vengono solo dallo stato.
extends RefCounted

## tipo → [posto massimo da raggiungere, testo, premio (× incasso della divisione)]
const TIPI := {
	"titolo": [1, "Vincere il titolo", 6.0],
	"promozione": [2, "Promozione (primi 2 posti)", 5.0],
	"meta": [5, "Metà classifica (primi 5)", 3.0],
	"salvezza": [8, "Salvezza (non negli ultimi 2)", 2.0],
}
const PENALITA := 1.5          # obiettivo mancato: −1,5 × incasso della divisione (mai sotto zero di cassa)
const DERBY_PREMIO := 0.5      # derby vinto: + metà dell'incasso della divisione


## posto della mia squadra tra le forze della divisione (1 = la più forte; a pari forza conto prima le altre)
static func posto_forza(mia: int, altre: Array) -> int:
	var n := 1
	for r: Variant in altre:
		if int(r) >= mia:
			n += 1
	return n


## tipo di obiettivo dalla divisione d (0 = Prima) e dal posto tra le forze, in una divisione di n squadre
## (con 20 squadre i posti raddoppiano: Luis 2026-12-01)
static func tipo_per(d: int, posto: int, n: int = 10) -> String:
	var k := n / 10.0
	if d == 0:
		return "titolo" if posto == 1 else ("meta" if posto <= int(5 * k) else "salvezza")
	return "promozione" if posto <= int(2 * k) else ("meta" if posto <= int(6 * k) else "salvezza")


## posto da raggiungere di un tipo con n squadre (10: come TIPI; 20: promozione 3, metà 10, salvezza 17)
static func posto_per(t: String, n: int) -> int:
	if n <= 10:
		return int(TIPI[t][0])
	var sale := 2 if n <= 10 else 3
	match t:
		"titolo":
			return 1
		"promozione":
			return sale
		"meta":
			return n / 2
	return n - sale


static func nuovo(stagione: int, d: int, mia: int, altre: Array) -> Dictionary:
	var n := altre.size() + 1
	var t := tipo_per(d, posto_forza(mia, altre), n)
	return {"stagione": stagione, "div": d, "tipo": t, "posto": posto_per(t, n)}


static func testo(ob: Variant) -> String:
	if not ob is Dictionary or not TIPI.has(ob.get("tipo")):
		return ""
	var t: String = ob.tipo
	var p := int(ob.get("posto", TIPI[t][0]))
	if p == int(TIPI[t][0]):
		return String(TIPI[t][1])
	match t:
		"promozione":
			return Lingua.t("Promozione (primi %d posti)") % p
		"meta":
			return Lingua.t("Metà classifica (primi %d)") % p
		"salvezza":
			return "Salvezza (non negli ultimi 3)"
	return String(TIPI[t][1])


## fine stagione: obiettivo ob, posto finale pos, incasso della divisione base, cassa attuale soldi.
## Ritorna {tipo, testo, riuscito, soldi (premio + o penalità −), messaggio}
static func valuta(ob: Dictionary, pos: int, base: int, soldi: int) -> Dictionary:
	var t: String = ob.get("tipo", "salvezza")
	var riuscito := pos <= int(ob.get("posto", 8))
	var delta: int
	var msg: String
	if riuscito:
		delta = int(round(base * float(TIPI[t][2])))
		msg = Lingua.t("La dirigenza è contenta, obiettivo raggiunto: %s.") % testo(ob)
	else:
		delta = -mini(maxi(soldi, 0), int(round(base * PENALITA)))
		msg = Lingua.t("La dirigenza è delusa, obiettivo mancato: %s.") % testo(ob)
	return {"tipo": t, "testo": testo(ob), "riuscito": riuscito, "soldi": delta, "messaggio": msg}


## rivale nella divisione `ids` (senza "me"): resta quella di prima se è ancora lì, altrimenti la forza più vicina
## alla mia (a pari distanza la più forte, poi l'id più piccolo). teams = s.teams
static func scegli_rivale(prima: Variant, ids: Array, teams: Dictionary, mia: int) -> String:
	if prima is String and prima != "" and ids.has(prima):
		return prima
	var best := ""
	var bd := 1 << 30
	var br := -1
	for id: String in ids:
		if id == "me" or not teams.has(id):
			continue
		var r := int(teams[id].get("rating", 55))
		var dd := absi(r - mia)
		if dd < bd or (dd == bd and (r > br or (r == br and id < best))):
			best = id
			bd = dd
			br = r
	return best


static func premio_derby(base: int, mie: int, loro: int) -> int:
	return int(round(base * DERBY_PREMIO)) if mie > loro else 0
