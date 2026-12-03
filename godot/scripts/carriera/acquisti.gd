# Crediti con soldi veri (Luis 2026-12-03, "metti anche l'acquisto di crediti con soldi veri, bilanciati"): sei
# confezioni da 0,99 a 49,99 €. Base 500 crediti per euro, con un bonus che cresce con la confezione (fino a +50%).
# Bilanciamento (DECISIONI.md, tools/bilancio_crediti.gd): in Terza Divisione una partita dà circa 100 crediti, il
# bonus giornaliero 60-150 e i video 200 al giorno, quindi una stagione intera vale circa 8.700 crediti. La
# confezione più piccola (500) vale circa 5 partite o un Argento e mezzo, la più grande (37.500) circa 4 stagioni.
# Si possono comprare solo crediti: i giocatori arrivano sempre dai pacchetti, che mostrano le probabilità
# (Pacchetti.probabilita).
#
# Per ora è una PROVA (PROVA = true): nessun pagamento, conferma a schermo (pacchetti.gd) e crediti dati subito. Il
# negozio vero (StoreKit su iOS, Google Play Billing su Android: prodotti "consumabili" con gli ID di PRODOTTI,
# creati in App Store Connect / Play Console) si collega solo per l'uscita; a pagamento confermato chiamerà
# accredita(c, id, transazione). Il prezzo mostrato sarà quello del negozio (valuta del telefono), non quello in euro.
# Salvataggio: chiave nuova s.acquisti {fatti: [{id, crediti, tid, giorno}], crediti: totale comprati}; la stessa
# transazione (tid) non accredita due volte (il negozio può riconsegnarla dopo un riavvio).
class_name Acquisti
extends RefCounted

const PROVA := true
const PER_EURO := 500           # crediti per euro prima del bonus
## confezioni: id del prodotto nel negozio, prezzo in euro (solo per la prova), crediti, bonus in % (già dentro)
const PRODOTTI := [
	{"id": "crediti_1", "euro": 0.99, "crediti": 500, "bonus": 0},
	{"id": "crediti_2", "euro": 2.99, "crediti": 1650, "bonus": 10},
	{"id": "crediti_3", "euro": 4.99, "crediti": 2900, "bonus": 16},
	{"id": "crediti_4", "euro": 9.99, "crediti": 6250, "bonus": 25},
	{"id": "crediti_5", "euro": 19.99, "crediti": 13500, "bonus": 35},
	{"id": "crediti_6", "euro": 49.99, "crediti": 37500, "bonus": 50},
]
const STORICO_MAX := 50         # acquisti ricordati nel salvataggio (per non rifare la stessa transazione)


static func _stato(s: Dictionary) -> Dictionary:
	if not (s.get("acquisti") is Dictionary):
		s["acquisti"] = {"fatti": [], "crediti": 0}
	var a: Dictionary = s.acquisti
	if not (a.get("fatti") is Array):
		a["fatti"] = []
	if not (a.get("crediti") is int or a.get("crediti") is float):
		a["crediti"] = 0
	return a


static func prodotto(id: String) -> Dictionary:
	for p: Dictionary in PRODOTTI:
		if p.id == id:
			return p
	return {}


## prezzo da mostrare in prova ("0,99 €")
static func prezzo_prova(p: Dictionary) -> String:
	return ("%.2f €" % float(p.euro)).replace(".", ",")


## pagamento confermato: dà i crediti e salva. tid = id della transazione del negozio ("" in prova: se ne fa uno).
## Ritorna i crediti dati (0 se il prodotto non esiste o la transazione era già stata accreditata)
static func accredita(c: RefCounted, id: String, tid: String = "") -> int:
	var p := prodotto(id)
	if p.is_empty():
		return 0
	var s: Dictionary = c.s
	var a := _stato(s)
	var t := tid if tid != "" else "prova_%d_%d" % [(a.fatti as Array).size(), Time.get_ticks_usec()]
	for f: Dictionary in a.fatti:
		if str(f.get("tid", "")) == t:
			return 0
	var cr := int(p.crediti)
	s.money = int(s.money) + cr
	a.crediti = int(a.crediti) + cr
	(a.fatti as Array).append({"id": id, "crediti": cr, "tid": t, "giorno": Time.get_date_string_from_system()})
	while (a.fatti as Array).size() > STORICO_MAX:
		(a.fatti as Array).pop_front()
	c.save()
	return cr


## crediti comprati in tutto
static func comprati(s: Dictionary) -> int:
	return int(_stato(s).crediti)
