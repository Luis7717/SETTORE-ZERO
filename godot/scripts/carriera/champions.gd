# Champions (Luis 2026-12-01: "alla categoria numero uno, se la stagione prima della categoria uno si è arrivati tra
# le prime 3, si gioca la champions: prendi le prime 3 del campionato e il resto sono squadre inedite con giocatori
# molto forti").
#
# Chi: a fine stagione (Carriera.endSeason) se ho chiuso la Prima Divisione tra i primi 3, nella stagione dopo gioco
# la Champions con le altre due delle prime 3 e 5 squadre inedite (non del campionato, forza OSPITI_LVL).
# Come: girone all'italiana di sola andata (7 turni con 8 squadre) e finale tra le prime due del girone. I turni si
# giocano tra le giornate di campionato (turno k dopo la giornata dopo()[k]): Carriera.nextMatch dà prima il turno
# di Champions se è il suo momento, Carriera.finishMatch lo registra (registra()) senza far avanzare il campionato.
# Le altre partite del turno si simulano coi numeri casuali propri (mai s.seed: il campionato resta identico).
# Premi: a partita (incasso della Prima × INCASSO_K, in finishMatch) e coppa (PREMIO_COPPA, finale persa PREMIO_FINALE).
# Stato: s.champions = {stagione, ospiti: {id: squadra}, squadre: [id], fix: [[[casa, ospiti]]], turno: turni
# giocati, tab: {id: riga}, finale: [id, id] | null, vincitore: id | ""}; null = niente Champions. s.coppe = storia.
# Prove: tests/test_champions.gd.
extends RefCounted

const JS := preload("res://scripts/carriera/js.gd")
const Asp := preload("res://scripts/carriera/aspetto.gd")

const NOME := "Champions"
const SQUADRE := 8
const POSTI := 3                # prime 3 della Prima Divisione
const OSPITI_LVL := [90, 95]    # forza delle squadre inedite ("giocatori molto forti"; Luis 2026-12-09: 90-95, prima 84-90)
const INCASSO_K := 1.5          # incasso di una partita di Champions: × incasso della Prima
const PREMIO_COPPA := 5000
const PREMIO_FINALE := 1500     # finale persa
const CITTA := ["Nordhavn", "Valencor", "Lisboa Nova", "Brennberg", "Castelgrande", "Aurenza", "Kervalo", "Montrive",
	"Esterburgo", "Sanmarte", "Vellard", "Odranza", "Porto Alcor", "Bergamonte", "Rhenvik", "Sevraine"]
const PRE := ["Real", "Sporting", "Atletico", "Internazionale", "Racing", "Olympique", "Dinamo", "Union"]


## a fine stagione: tab0 = classifica finale della Prima Divisione ([{id, ...}]). Prepara s.champions della stagione
## che sta per iniziare (stagione) o lo toglie
static func qualifica(c: RefCounted, tab0: Array, stagione: int) -> void:
	var s: Dictionary = c.s
	var prime: Array = tab0.slice(0, POSTI).map(func(r: Dictionary) -> String: return str(r.id))
	if not prime.has("me"):
		s["champions"] = null
		return
	var r := JS.rng32(Asp.hash32("champions", s.get("semeB", 0), stagione))
	var ospiti := {}
	var citta: Array = CITTA.duplicate()
	var ids: Array = prime.duplicate()
	for i in SQUADRE - prime.size():
		var town: String = citta.pop_at(int(floor(r.call() * citta.size())))
		var id := "ch%d" % i
		ospiti[id] = {"id": id, "name": "%s %s" % [PRE[int(floor(r.call() * PRE.size()))], town],
			"short": town.substr(0, 3).to_upper(), "kit": int(floor(r.call() * c.KITS.size())),
			"rating": OSPITI_LVL[0] + int(floor(r.call() * (OSPITI_LVL[1] - OSPITI_LVL[0] + 1))),
			"seed": int(floor(r.call() * 1e9)), "ospite": true}
		ids.append(id)
	for i in range(ids.size() - 1, 0, -1): # ordine a caso del calendario
		var j := int(floor(r.call() * (i + 1)))
		var x: String = ids[i]
		ids[i] = ids[j]
		ids[j] = x
	var fix: Array = c.roundRobin(ids).slice(0, ids.size() - 1) # sola andata
	var tab := {}
	for id: String in ids:
		tab[id] = {"p": 0, "w": 0, "d": 0, "l": 0, "gf": 0, "ga": 0, "pts": 0}
	s["champions"] = {"stagione": stagione, "ospiti": ospiti, "squadre": ids, "fix": fix, "turno": 0,
		"tab": tab, "finale": null, "vincitore": ""}


## giornate di campionato dopo cui si gioca ogni turno (girone + finale), sparse nella stagione
static func dopo(giornate: int, turni_: int) -> Array:
	var out: Array = []
	for k in turni_:
		out.append(int(round((k + 1) * giornate / float(turni_ + 1))))
	return out


## la Champions di questa stagione, o null
static func stato(s: Dictionary) -> Variant:
	var ch: Variant = s.get("champions")
	if ch is Dictionary and int(ch.get("stagione", 0)) == int(s.get("season", 0)) and ch.get("fix") is Array:
		return ch
	return null


static func turni(ch: Dictionary) -> int:
	return (ch.fix as Array).size() + 1


static func in_corso(s: Dictionary) -> bool:
	var ch: Variant = stato(s)
	return ch != null and str(ch.vincitore) == ""


## squadra della Champions (ospite o del campionato)
static func squadra(c: RefCounted, id: String) -> Variant:
	var ch: Variant = stato(c.s)
	if ch != null and (ch.ospiti as Dictionary).has(id):
		return ch.ospiti[id]
	return c.s.teams.get(id)


## prossima partita di Champions se è il suo momento: {home, opp, day, div, coppa: true, turno, finale}; null se no
static func prossima(c: RefCounted) -> Variant:
	var s: Dictionary = c.s
	var ch: Variant = stato(s)
	if ch == null or str(ch.vincitore) != "":
		return null
	var k := int(ch.turno)
	var quando := dopo(c.giornate(), turni(ch))
	if k >= quando.size() or int(s.day) < int(quando[k]):
		return null
	var m: Array = []
	if k < (ch.fix as Array).size():
		for hw: Array in ch.fix[k]:
			if hw[0] == "me" or hw[1] == "me":
				m = hw
				break
	elif ch.finale is Array and (ch.finale as Array).has("me"):
		m = ch.finale
	if m.is_empty():
		return null
	var home: bool = m[0] == "me"
	return {"home": home, "opp": squadra(c, m[1] if home else m[0]), "day": int(s.day), "div": 0, "coppa": true,
		"turno": k + 1, "finale": k >= (ch.fix as Array).size()}


## risultato simulato tra due forze coi numeri casuali r (come Carriera.simScore)
static func _sim(r: Callable, rh: float, ra: float) -> Array:
	var d := (rh + 2.0 - ra) / 13.0
	return [_poisson(r, 1.35 * exp(d * 0.5)), _poisson(r, 1.2 * exp(-d * 0.5))]


static func _poisson(r: Callable, l: float) -> int:
	var k := 0
	var p := exp(-l)
	var s2 := p
	var u: float = r.call()
	while u > s2 and k < 8:
		k += 1
		p *= l / k
		s2 += p
	return k


static func _registra_riga(ch: Dictionary, h: String, a: String, gh: int, ga: int) -> void:
	for x: Array in [[h, gh, ga], [a, ga, gh]]:
		var row: Dictionary = ch.tab[x[0]]
		row.p += 1
		row.gf += int(x[1])
		row.ga += int(x[2])
		if int(x[1]) > int(x[2]):
			row.w += 1
			row.pts += 3
		elif int(x[1]) == int(x[2]):
			row.d += 1
			row.pts += 1
		else:
			row.l += 1


## registra il mio turno (my, opp = miei gol e loro), simula le altre partite del turno e, finito il girone, prepara
## la finale (o la simula subito se non ci sono). In finale col pareggio vince chi vince i rigori simulati.
## Ritorna {turno, finale, altri: [[sigla, gol, gol, sigla]], vinta, persa, eliminato, premio}
static func registra(c: RefCounted, my: int, opp: int) -> Dictionary:
	var s: Dictionary = c.s
	var ch: Variant = stato(s)
	var out := {"turno": 0, "finale": false, "altri": [], "vinta": false, "persa": false, "eliminato": false, "premio": 0}
	if ch == null:
		return out
	var k := int(ch.turno)
	out.turno = k + 1
	var r := JS.rng32(Asp.hash32("champions", s.get("semeB", 0), int(ch.stagione), k))
	if k < (ch.fix as Array).size():
		for hw: Array in ch.fix[k]:
			var h: String = hw[0]
			var a: String = hw[1]
			var gh: int
			var ga: int
			if h == "me" or a == "me":
				gh = my if h == "me" else opp
				ga = opp if h == "me" else my
			else:
				var sc := _sim(r, float(squadra(c, h).rating), float(squadra(c, a).rating))
				gh = sc[0]
				ga = sc[1]
				out.altri.append([str(squadra(c, h).short), gh, ga, str(squadra(c, a).short)])
			_registra_riga(ch, h, a, gh, ga)
		ch.turno = k + 1
		if int(ch.turno) == (ch.fix as Array).size():
			var cl := classifica(c)
			ch.finale = [str(cl[0].id), str(cl[1].id)]
			if not (ch.finale as Array).has("me"): # finale senza di me: si gioca subito
				var sc := _sim(r, float(squadra(c, ch.finale[0]).rating), float(squadra(c, ch.finale[1]).rating))
				ch.vincitore = ch.finale[0] if sc[0] > sc[1] or (sc[0] == sc[1] and r.call() < 0.5) else ch.finale[1]
				ch.turno = int(ch.turno) + 1
				out.eliminato = true
				_storia(s, int(ch.stagione), false)
	else:
		out.finale = true
		var vinco: bool = my > opp or (my == opp and (r.call() as float) < 0.5)
		ch.vincitore = "me" if vinco else (ch.finale[1] if ch.finale[0] == "me" else ch.finale[0])
		ch.turno = k + 1
		out.vinta = vinco
		out.persa = not vinco
		out.premio = PREMIO_COPPA if vinco else PREMIO_FINALE
		s.money = int(s.money) + int(out.premio)
		_storia(s, int(ch.stagione), vinco)
	return out


static func _storia(s: Dictionary, stagione: int, vinta: bool) -> void:
	var storia: Array = s.get("coppe", []) if s.get("coppe") is Array else []
	storia.append({"stagione": stagione, "vinta": vinta})
	s["coppe"] = storia


## classifica del girone: [{id, p, w, d, l, gf, ga, pts}] dal primo all'ultimo
static func classifica(c: RefCounted) -> Array:
	var ch: Variant = stato(c.s)
	if ch == null:
		return []
	var rows: Array = []
	for id: String in ch.squadre:
		var row := {"id": id}
		row.merge(ch.tab[id])
		rows.append(row)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.pts != b.pts:
			return a.pts > b.pts
		if a.gf - a.ga != b.gf - b.ga:
			return a.gf - a.ga > b.gf - b.ga
		if a.gf != b.gf:
			return a.gf > b.gf
		return str(a.id) < str(b.id))
	return rows
