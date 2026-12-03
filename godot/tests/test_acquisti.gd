# Crediti con soldi veri (scripts/carriera/acquisti.gd, Luis 2026-12-03, "bilanciati") e probabilità dei pacchetti
# (Pacchetti.probabilita, "metti le probabilità dei pacchetti"): la confezione dà i suoi crediti, la stessa
# transazione non accredita due volte, salvataggio vecchio senza la chiave; confezioni più grandi = più crediti per
# euro, la più piccola non vale più di 2 Argenti; probabilità di ogni carta che sommano a 1, d'accordo con le
# estrazioni vere dei pacchetti.
extends "test_base.gd"

const Salv := preload("res://scripts/carriera/salvataggio.gd")
const CarrieraScript := preload("res://scripts/carriera/carriera.gd")
const Acq := preload("res://scripts/carriera/acquisti.gd")
const Pk := preload("res://scripts/carriera/pacchetti.gd")
const JS := preload("res://scripts/carriera/js.gd")
const DIR := "user://prove_carriera/"


func _nuova(nome_file: String) -> CarrieraScript:
	DirAccess.make_dir_recursive_absolute(DIR)
	var c := CarrieraScript.new()
	c.percorso = DIR + nome_file
	Salv.cancella(c.percorso)
	c.create("Prova Acquisti", 2, 7)
	return c


func test_confezione_da_i_crediti_una_volta_sola() -> bool:
	var c := _nuova("acquisti_una.json")
	c.s.erase("acquisti")
	var soldi := int(c.s.money)
	eq(Acq.accredita(c, "crediti_1", "T1"), 500, "500 crediti")
	eq(int(c.s.money), soldi + 500, "nei crediti della carriera")
	eq(Acq.accredita(c, "crediti_1", "T1"), 0, "stessa transazione: niente")
	eq(Acq.accredita(c, "non_esiste", "T2"), 0, "prodotto sconosciuto: niente")
	eq(Acq.accredita(c, "crediti_2"), 1650, "in prova senza transazione")
	eq(Acq.comprati(c.s), 2150, "totale comprati")
	var c2 := CarrieraScript.new()
	c2.percorso = c.percorso
	c2.load()
	eq(Acq.comprati(c2.s), 2150, "resta dopo il salvataggio")
	eq(Acq.accredita(c2, "crediti_1", "T1"), 0, "la transazione resta ricordata")
	return done()


func test_confezioni_bilanciate() -> bool:
	var prima := 0.0
	for p: Dictionary in Acq.PRODOTTI:
		var per_euro := float(p.crediti) / float(p.euro)
		check(per_euro > prima, "%s: più crediti per euro della precedente (%.0f)" % [p.id, per_euro])
		prima = per_euro
		var atteso := float(p.euro) * Acq.PER_EURO * (1.0 + int(p.bonus) / 100.0)
		check(absf(float(p.crediti) - atteso) <= atteso * 0.02, "%s: crediti = euro × %d + bonus" % [p.id, Acq.PER_EURO])
	check(int(Acq.PRODOTTI[0].crediti) <= 2 * int(Pk.TIPI.argento.prezzo), "la più piccola non vale più di 2 Argenti")
	return done()


func test_probabilita_sommano_a_uno() -> bool:
	for tipo: String in Pk.TIPI:
		var pr := Pk.probabilita(tipo)
		eq((pr.carte as Array).size(), (Pk.TIPI[tipo].giocatori as Array).size(), "%s: una riga per carta" % tipo)
		for carta: Dictionary in pr.carte:
			var tot := float(carta.bronzo) + float(carta.argento) + float(carta.oro) + float(carta.fuoriclasse)
			check(absf(tot - 1.0) < 1e-6, "%s: somma %.6f" % [tipo, tot])
		for k: String in pr.almeno:
			check(float(pr.almeno[k]) >= 0.0 and float(pr.almeno[k]) <= 1.0, "%s: almeno un %s tra 0 e 1" % [tipo, k])
	check(float(Pk.probabilita("oro").almeno.fuoriclasse) > 0.0, "nell'Oro un fuoriclasse è possibile")
	eq(float(Pk.probabilita("bronzo").almeno.fuoriclasse), 0.0, "nel Bronzo mai un fuoriclasse")
	return done()


## le estrazioni vere (stesso modo di _pesca) danno le rarità dette dalle probabilità
func test_probabilita_come_le_estrazioni() -> bool:
	var fasce: Array = Pk.F_ORO
	var atteso := Pk.probabilita_fasce(fasce)
	var conta := {"bronzo": 0, "argento": 0, "oro": 0, "fuoriclasse": 0}
	var r := JS.rng32(12345)
	var n := 20000
	for i in n:
		var f: Array = fasce[Pk._scegli(r, fasce)]
		var ovr := int(f[0]) + int(floor((r.call() as float) * (int(f[1]) - int(f[0]) + 1)))
		conta[Pk.rarita(ovr)] += 1
	for k: String in conta:
		var misura := float(conta[k]) / n
		check(absf(misura - float(atteso[k])) < 0.015, "%s: misurato %.3f, detto %.3f" % [k, misura, float(atteso[k])])
	return done()
