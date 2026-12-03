# Obiettivi che danno crediti (Luis 2026-12-02: "obiettivi da completare giornalieri che ti danno crediti", "poi metti
# degli obiettivi per tutto il gioco, dai più bassi ai più alti. Alcuni si raggiungono subito, altri ci vuole tempo.
# Tante partite. O anche impegno, tipo fai 3 assist con il tuo COC").
#
# - Giornalieri: ogni giorno (data del telefono) 3 obiettivi presi dal mazzo GIORNALIERI col seme della carriera e
#   della data (stessi tutto il giorno, chiavi diverse). Contano le partite della carriera giocate quel giorno
#   (campionato, Champions, amichevole). Completato = crediti subito; tutti e 3 = BONUS_TUTTI in più.
# - Traguardi: scale per conteggio di tutta la carriera (TRAGUARDI: soglie dalle più basse alle più alte, ognuna coi
#   suoi crediti), anche per ruolo del posto in campo (assist dei COC, gol degli ATT, dei difensori, delle fasce).
#
# Ogni partita diventa un dizionario di conteggi (`conti_partita`, dall'esito della partita: risultato e tabellino di
# conta_giocatori.gd); `dopo_partita` lo somma ai giornalieri e ai totali, dà i crediti e ritorna cosa è stato
# completato. `controlla` guarda i traguardi che non vengono dalle partite (pacchetti aperti).
#
# Stato nella carriera (chiave nuova, valori predefiniti in `prepara`):
#   s.obiettivi = {giorno: "AAAA-MM-GG", oggi: {chiave: quanti}, fatti: [id giornalieri completati oggi],
#                  tutti: bool (bonus di oggi già dato), totali: {chiave: quanti}, presi: {"chiave:soglia": true}}
extends RefCounted

const JS := preload("res://scripts/carriera/js.gd")
const Asp := preload("res://scripts/carriera/aspetto.gd")

const QUANTI_AL_GIORNO := 3
const BONUS_TUTTI := 100

## mazzo dei giornalieri: [id, testo, chiave, quanti, crediti]
const GIORNALIERI := [
	["g_partita", "Gioca una partita", "partite", 1, 50],
	["g_partite3", "Gioca 3 partite", "partite", 3, 120],
	["g_vinci", "Vinci una partita", "vittorie", 1, 100],
	["g_vinci2", "Vinci 2 partite", "vittorie", 2, 180],
	["g_gol3", "Segna 3 gol", "gol", 3, 100],
	["g_gol6", "Segna 6 gol", "gol", 6, 180],
	["g_campione", "Fai segnare il tuo campione", "gol_campione", 1, 100],
	["g_assist2", "Fai 2 assist", "assist", 2, 90],
	["g_inviolata", "Chiudi una partita senza subire gol", "inviolata", 1, 150],
	["g_inporta", "Fai 6 tiri in porta", "in_porta", 6, 90],
	["g_dribbling", "Fai 3 dribbling riusciti", "dribbling", 3, 90],
	["g_recuperi", "Recupera 6 palloni (contrasti e intercetti)", "recuperi", 6, 90],
	["g_scarto", "Vinci con almeno 2 gol di scarto", "vinte_scarto2", 1, 150],
	["g_testa", "Segna di testa", "gol_testa", 1, 150],
	["g_passaggi", "Fai 40 passaggi riusciti", "passaggi", 40, 90],
]

## traguardi: chiave → [testo con %d, [soglie], [crediti]] (stessa lunghezza, dalle più basse alle più alte)
const TRAGUARDI := {
	"partite": ["Gioca %d partite", [1, 5, 10, 25, 50, 100, 200, 400], [50, 100, 150, 300, 500, 900, 1500, 3000]],
	"vittorie": ["Vinci %d partite", [1, 5, 15, 30, 60, 120, 250], [80, 150, 300, 500, 900, 1600, 3000]],
	"gol": ["Segna %d gol", [1, 10, 30, 60, 120, 250, 500, 1000], [50, 120, 250, 400, 700, 1200, 2000, 4000]],
	"gol_campione": ["Il tuo campione segna %d gol", [1, 5, 15, 30, 60, 120, 250], [80, 150, 300, 500, 900, 1600, 3000]],
	"assist": ["Fai %d assist", [1, 10, 30, 75, 150, 300], [50, 150, 300, 600, 1000, 2000]],
	"inviolata": ["Chiudi %d partite senza subire gol", [1, 5, 15, 30, 60], [100, 250, 500, 900, 1600]],
	"vinte_scarto3": ["Vinci %d partite con 3 o più gol di scarto", [1, 5, 15, 40], [100, 300, 700, 1500]],
	"triplette": ["Il tuo campione fa %d triplette", [1, 3, 10, 25], [200, 500, 1200, 2500]],
	"gol_testa": ["Segna %d gol di testa", [1, 5, 15, 40, 100], [100, 200, 400, 800, 1600]],
	"assist_COC": ["Fai %d assist coi tuoi trequartisti (COC)", [3, 10, 25, 60], [150, 300, 600, 1200]],
	"gol_ATT": ["Segna %d gol coi tuoi attaccanti (ATT)", [5, 25, 75, 200], [100, 300, 700, 1500]],
	"gol_difesa": ["Segna %d gol coi tuoi difensori", [1, 5, 15, 40], [150, 400, 900, 1800]],
	"assist_fasce": ["Fai %d assist coi giocatori di fascia (terzini, esterni, ali)", [3, 15, 40, 100], [100, 300, 700, 1500]],
	"dribbling": ["Fai %d dribbling riusciti", [5, 25, 75, 200, 500], [50, 150, 300, 700, 1500]],
	"recuperi": ["Recupera %d palloni", [10, 50, 150, 400, 1000], [50, 150, 300, 700, 1500]],
	"parate": ["Il tuo portiere fa %d parate", [10, 50, 150, 400], [80, 250, 600, 1200]],
	"pacchetti": ["Apri %d pacchetti", [1, 10, 25, 50, 100], [50, 150, 300, 600, 1200]],
	"promozioni": ["Ottieni %d promozioni", [1, 2], [1500, 3000]],
	"scudetti": ["Vinci %d volte la Prima Divisione", [1, 3, 5], [5000, 10000, 20000]],
	"champions": ["Vinci %d volte la Champions", [1, 3], [8000, 16000]],
}

## testo della soglia 1 (al singolare) delle scale che partono da 1
const PRIMA_VOLTA := {
	"partite": "Gioca la prima partita", "vittorie": "Vinci la prima partita", "gol": "Segna il primo gol",
	"gol_campione": "Il tuo campione segna il primo gol", "assist": "Fai il primo assist",
	"inviolata": "Chiudi una partita senza subire gol", "vinte_scarto3": "Vinci con 3 o più gol di scarto",
	"triplette": "Il tuo campione fa una tripletta", "gol_testa": "Segna il primo gol di testa",
	"gol_difesa": "Segna un gol con un difensore", "pacchetti": "Apri il primo pacchetto",
	"promozioni": "Ottieni la promozione", "scudetti": "Vinci la Prima Divisione", "champions": "Vinci la Champions",
}

## ruoli dei posti per i traguardi "di reparto"
const DIFESA := ["TD", "TS", "DC"]
const FASCE := ["TD", "TS", "ED", "ES", "AD", "AS"]


# ---------------------------------------------------------------- stato
## s.obiettivi con le chiavi mancanti (salvataggi vecchi e carriere nuove): chiamata da Carriera.novita()
static func prepara(s: Dictionary) -> void:
	var o: Variant = s.get("obiettivi")
	if not o is Dictionary:
		o = {}
	if not o.get("giorno") is String:
		o["giorno"] = ""
	for k: String in ["oggi", "totali", "presi"]:
		if not o.get(k) is Dictionary:
			o[k] = {}
	if not o.get("fatti") is Array:
		o["fatti"] = []
	if not o.get("tutti") is bool:
		o["tutti"] = false
	s["obiettivi"] = o


static func stato(s: Dictionary) -> Dictionary:
	if not s.get("obiettivi") is Dictionary or not s.obiettivi.has("presi"):
		prepara(s)
	return s.obiettivi


# ---------------------------------------------------------------- giornalieri
## i 3 obiettivi del giorno (righe di GIORNALIERI), sempre gli stessi per la stessa carriera e la stessa data,
## con chiavi diverse
static func del_giorno(s: Dictionary, giorno: String) -> Array:
	var r := JS.rng32(Asp.hash32("obiettivi", s.get("semeB", 0), giorno))
	var mazzo: Array = GIORNALIERI.duplicate()
	var out: Array = []
	var chiavi: Array = []
	while out.size() < QUANTI_AL_GIORNO and not mazzo.is_empty():
		var i := int(floor(r.call() * mazzo.size())) % mazzo.size()
		var g: Array = mazzo[i]
		mazzo.remove_at(i)
		if chiavi.has(g[2]):
			continue
		chiavi.append(g[2])
		out.append(g)
	return out


## porta lo stato al giorno `giorno`: giorno nuovo = conteggi, fatti e bonus da capo
static func al_giorno(s: Dictionary, giorno: String) -> void:
	var o := stato(s)
	if str(o.giorno) == giorno:
		return
	o.giorno = giorno
	o.oggi = {}
	o.fatti = []
	o.tutti = false


## righe per la schermata: [{id, testo, quanti, fatto (conteggio fino a quanti), crediti, completato}]
static func giornalieri(s: Dictionary, giorno: String = "") -> Array:
	var d := giorno if giorno != "" else oggi()
	al_giorno(s, d)
	var o := stato(s)
	var out: Array = []
	for g: Array in del_giorno(s, d):
		out.append({"id": g[0], "testo": g[1], "quanti": int(g[3]), "fatto": mini(int(g[3]), int(o.oggi.get(g[2], 0))),
			"crediti": int(g[4]), "completato": (o.fatti as Array).has(g[0])})
	return out


static func oggi() -> String:
	return Time.get_date_string_from_system()


# ---------------------------------------------------------------- traguardi
## righe per la schermata, una per scala: {chiave, testo (prossima soglia), totale, soglia, crediti, fatti, quante}
## (soglia 0 = scala finita)
static func traguardi(s: Dictionary) -> Array:
	var o := stato(s)
	var out: Array = []
	for k: String in TRAGUARDI:
		var t: Array = TRAGUARDI[k]
		var soglie: Array = t[1]
		var fatti := 0
		var prossima := -1
		for i in soglie.size():
			if o.presi.get("%s:%d" % [k, soglie[i]], false):
				fatti += 1
			elif prossima < 0:
				prossima = i
		var soglia: int = soglie[prossima] if prossima >= 0 else soglie[-1]
		out.append({"chiave": k, "testo": testo_traguardo(k, soglia), "totale": int(o.totali.get(k, 0)),
			"soglia": soglia if prossima >= 0 else 0, "crediti": int(t[2][prossima]) if prossima >= 0 else 0,
			"fatti": fatti, "quante": soglie.size()})
	return out


# ---------------------------------------------------------------- partita
## conteggi di una partita dall'esito (gol_a, gol_b, me, tabellino.giocatori[{pos, ruolo, champ, conti}])
static func conti_partita(esito: Dictionary) -> Dictionary:
	var me := int(esito.get("me", 0))
	var mie := int(esito.get("gol_a", 0)) if me == 0 else int(esito.get("gol_b", 0))
	var loro := int(esito.get("gol_b", 0)) if me == 0 else int(esito.get("gol_a", 0))
	var c := {"partite": 1, "vittorie": 1 if mie > loro else 0, "gol": mie, "inviolata": 1 if loro == 0 else 0,
		"vinte_scarto2": 1 if mie - loro >= 2 else 0, "vinte_scarto3": 1 if mie - loro >= 3 else 0}
	var tab: Variant = esito.get("tabellino")
	var gioc: Array = tab.get("giocatori", []) if tab is Dictionary else []
	for g: Variant in gioc:
		if not g is Dictionary or not g.get("conti") is Dictionary:
			continue
		var n: Dictionary = g.conti
		var ruolo := str(g.get("ruolo", ""))
		var gol := int(n.get("gol", 0))
		var ass := int(n.get("assist", 0))
		_piu(c, "assist", ass)
		_piu(c, "in_porta", int(n.get("in_porta", 0)))
		_piu(c, "dribbling", int(n.get("dribbling", 0)))
		_piu(c, "recuperi", int(n.get("contrasti", 0)) + int(n.get("intercetti", 0)))
		_piu(c, "passaggi", int(n.get("passaggi", 0)))
		_piu(c, "parate", int(n.get("parate", 0)))
		_piu(c, "gol_testa", int(n.get("gol_testa", 0)))
		if g.get("champ", false):
			_piu(c, "gol_campione", gol)
			_piu(c, "triplette", 1 if gol >= 3 else 0)
		if ruolo == "COC":
			_piu(c, "assist_COC", ass)
		if ruolo == "ATT":
			_piu(c, "gol_ATT", gol)
		if DIFESA.has(ruolo):
			_piu(c, "gol_difesa", gol)
		if FASCE.has(ruolo):
			_piu(c, "assist_fasce", ass)
	return c


## conteggi di fine stagione e di Champions dal risultato di Carriera.finishMatch/dopoPartita (res)
static func conti_stagione(res: Variant) -> Dictionary:
	var c := {}
	if not res is Dictionary:
		return c
	var st: Variant = res.get("season")
	if st is Dictionary:
		if int(st.get("newDiv", 0)) < int(st.get("div", 0)):
			c["promozioni"] = 1
		if int(st.get("div", -1)) == 0 and int(st.get("pos", 0)) == 1:
			c["scudetti"] = 1
	var cp: Variant = res.get("coppa")
	if cp is Dictionary and cp.get("vinta", false):
		c["champions"] = 1
	return c


## somma la partita ai giornalieri di `giorno` e ai totali, dà i crediti; ritorna i completati:
## [{testo, crediti, tipo: "giornaliero" | "bonus" | "traguardo"}]
static func dopo_partita(c: RefCounted, esito: Dictionary, res: Variant = null, giorno: String = "") -> Array:
	var s: Dictionary = c.s
	var conti := conti_partita(esito)
	conti.merge(conti_stagione(res))
	var d := giorno if giorno != "" else oggi()
	al_giorno(s, d)
	var o := stato(s)
	for k: String in conti:
		_piu(o.oggi, k, int(conti[k]))
		_piu(o.totali, k, int(conti[k]))
	var out: Array = []
	var tutti := true
	for g: Array in del_giorno(s, d):
		if (o.fatti as Array).has(g[0]):
			continue
		if int(o.oggi.get(g[2], 0)) >= int(g[3]):
			o.fatti.append(g[0])
			out.append({"testo": g[1], "crediti": int(g[4]), "tipo": "giornaliero"})
		else:
			tutti = false
	if tutti and not o.tutti:
		o.tutti = true
		out.append({"testo": "Tutti gli obiettivi di oggi", "crediti": BONUS_TUTTI, "tipo": "bonus"})
	out.append_array(_traguardi_nuovi(s))
	for x: Dictionary in out:
		s.money = int(s.money) + int(x.crediti)
	c.save()
	return out


## traguardi che non vengono dalle partite (pacchetti aperti): da chiamare entrando nei menu; crediti dati
static func controlla(c: RefCounted) -> Array:
	var s: Variant = c.s
	if not s is Dictionary or (s as Dictionary).is_empty():
		return []
	var out := _traguardi_nuovi(s)
	if out.is_empty():
		return out
	for x: Dictionary in out:
		s.money = int(s.money) + int(x.crediti)
	c.save()
	return out


# soglie appena superate (segnate come prese, crediti NON ancora dati)
static func _traguardi_nuovi(s: Dictionary) -> Array:
	var o := stato(s)
	var pk: Variant = s.get("pacchetti")
	if pk is Dictionary:
		o.totali["pacchetti"] = int(pk.get("aperti", 0))
	var out: Array = []
	for k: String in TRAGUARDI:
		var t: Array = TRAGUARDI[k]
		var tot := int(o.totali.get(k, 0))
		for i in (t[1] as Array).size():
			var soglia: int = t[1][i]
			var id := "%s:%d" % [k, soglia]
			if tot >= soglia and not o.presi.get(id, false):
				o.presi[id] = true
				out.append({"testo": testo_traguardo(k, soglia), "crediti": int(t[2][i]), "tipo": "traguardo"})
	return out


static func testo_traguardo(k: String, soglia: int) -> String:
	if soglia == 1 and PRIMA_VOLTA.has(k):
		return PRIMA_VOLTA[k]
	return Lingua.t(str(TRAGUARDI[k][0])) % soglia


static func _piu(d: Dictionary, k: String, n: int) -> void:
	if n != 0:
		d[k] = int(d.get(k, 0)) + n
