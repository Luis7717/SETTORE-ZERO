# 1 contro 1 in Wi-Fi (scripts/rete/lockstep.gd): due partite sullo stesso "filo" in memoria, con ritardo e
# fotogrammi diversi, comandi a caso da tutti e due: devono restare identiche (stessa impronta) fino alla fine.
extends "test_base.gd"

const Squadre := preload("res://scripts/partita/squadre_prova.gd")
const Lockstep := preload("res://scripts/rete/lockstep.gd")


static func _partita(seme: int) -> Object:
	return SimMatchScript.new({"seed": seme, "halfLen": 30, "human": [true, true], "autoGk": [true, true],
		"teams": [Squadre.casa(), Squadre.ospiti()], "testa": true, "parata": true, "rifiniture": true, "attacco": true,
		"portaAuto": true, "riprese": true, "falli": true, "contatti": true, "retropassaggio": true})


## filo con ritardo: i messaggi arrivano dopo `ritardo` fotogrammi
class Filo:
	extends RefCounted
	var coda: Array = []
	var ritardo := 3
	var verso: Object = null
	var ora := 0

	func manda(msg: Dictionary) -> void:
		coda.append([ora + ritardo, var_to_bytes(msg)])

	func consegna(adesso: int) -> void:
		ora = adesso
		while not coda.is_empty() and int(coda[0][0]) <= adesso:
			verso.ricevi(bytes_to_var(coda.pop_front()[1]))


static func _comando_a_caso(ls: Object, r: RandomNumberGenerator) -> void:
	var tm: int = ls.me
	var dir := 1.0 if tm == 0 else -1.0
	match r.randi_range(0, 6):
		0:
			ls.comandi().kick({"type": "auto", "tx": r.randf_range(-20, 20), "ty": r.randf_range(-40, 40), "tratto": true, "curve": r.randf_range(0, 4)})
		1:
			ls.comandi().kick({"type": "shot", "tx": r.randf_range(-3, 3), "ty": dir * 52.5, "th": r.randf_range(0, 2)})
		2:
			ls.comandi().move(r.randf_range(-30, 30), r.randf_range(-45, 45), true)
		3:
			ls.comandi().sw(r.randi_range(1, 10))
		4:
			ls.comandi().path([{"x": r.randf_range(-30, 30), "y": r.randf_range(-45, 45)}, {"x": r.randf_range(-30, 30), "y": r.randf_range(-45, 45)}])
		5:
			ls.comando("sprint")
		6:
			ls.comando("dribble")


func _gioca(seme: int, dt_a: float, dt_b: float, ritardo: int) -> Array:
	var ma := _partita(seme)
	var mb := _partita(seme)
	var a := Lockstep.new(ma, 0)
	var b := Lockstep.new(mb, 1)
	var fa := Filo.new()
	var fb := Filo.new()
	fa.verso = b
	fb.verso = a
	fa.ritardo = ritardo
	fb.ritardo = ritardo + 1
	a.invia = fa.manda
	b.invia = fb.manda
	var r := RandomNumberGenerator.new()
	r.seed = seme
	var fotogrammi := 0
	while fotogrammi < 40000 and not (ma.phase == "full" and mb.phase == "full"):
		fotogrammi += 1
		fa.consegna(fotogrammi)
		fb.consegna(fotogrammi)
		if r.randf() < 0.03:
			_comando_a_caso(a, r)
		if r.randf() < 0.03:
			_comando_a_caso(b, r)
		# rallenty ogni tanto da una parte sola: si rallenta tutti e due
		a.scala_mia = 0.25 if (fotogrammi / 300) % 4 == 1 else 1.0
		b.scala_mia = 0.0 if (fotogrammi / 500) % 7 == 3 else 1.0
		a.passo(dt_a)
		b.passo(dt_b)
	return [ma, mb, a, b, fotogrammi]


func test_due_partite_uguali_con_comandi_e_ritardo() -> bool:
	var g := _gioca(11, 1.0 / 60.0, 1.0 / 30.0, 4)
	var ma: Object = g[0]
	var mb: Object = g[1]
	check(ma.phase == "full" and mb.phase == "full", "tutte e due finite (%s %s, %d fotogrammi)" % [ma.phase, mb.phase, g[4]])
	eq(Lockstep.impronta(ma), Lockstep.impronta(mb), "stessa partita fino alla fine")
	eq(ma.score, mb.score, "stesso risultato")
	check(not g[2].desync and not g[3].desync, "nessuna differenza durante la partita")
	eq(g[2].tick, g[3].tick, "stessi turni")
	note("risultato %s, turni %d" % [str(ma.score), g[2].tick])
	return done()


func test_comandi_arrivano_e_valgono() -> bool:
	var g := _gioca(5, 1.0 / 60.0, 1.0 / 60.0, 2)
	eq(Lockstep.impronta(g[0]), Lockstep.impronta(g[1]), "stessa partita")
	# una partita sola senza rete con gli stessi comandi sarebbe diversa da una senza comandi: i comandi contano
	var sola := _partita(5)
	var tk := 0
	while sola.phase != "full" and tk < 20000:
		tk += 1
		if sola.phase == "half":
			sola.startSecondHalf()
		sola.step(Lockstep.DT)
	check(Lockstep.impronta(sola) != Lockstep.impronta(g[0]), "i comandi hanno cambiato la partita")
	return done()


func test_attesa_senza_cornici() -> bool:
	var m := _partita(3)
	var a := Lockstep.new(m, 0)
	var mandati: Array = []
	a.invia = func(msg: Dictionary) -> void: mandati.append(msg)
	var fatti := 0
	for i in 30:
		fatti += a.passo(1.0 / 60.0)
	eq(fatti, 0, "senza l'altro non si gioca")
	eq(mandati.size(), Lockstep.RITARDO, "le prime cornici partono subito")
	check(a.attese > 0, "in attesa")
	# arriva l'altro
	for k in 40:
		a.ricevi({"t": "f", "k": k, "c": [], "s": 1.0})
	fatti = 0
	for i in 10:
		fatti += a.passo(1.0 / 60.0)
	check(fatti >= 9, "poi si gioca (%d turni)" % fatti)
	a.ricevi("spazzatura")
	a.ricevi({"t": "f", "k": "x"})
	a.ricevi({"t": "f", "k": 50, "c": [["sw", [999]], ["boh", []], ["kick", ["no"]]], "s": 1.0})
	check(true, "messaggi sbagliati ignorati senza errori")
	return done()


## la squadra della carriera passa dalla rete (var_to_bytes senza oggetti) e il controllo di uno_contro_uno.gd la accetta;
## una squadra rovinata no
func test_squadra_della_carriera_passa_dalla_rete() -> bool:
	var Uno: GDScript = load("res://scripts/menu/uno_contro_uno.gd")
	var c: RefCounted = (load("res://scripts/carriera/carriera.gd") as GDScript).new()
	c.percorso = "user://prove_carriera/rete_squadra.json"
	c.create("Rete FC", 2, 41)
	var sq: Dictionary = c.squadraPartita()
	var b := var_to_bytes(sq)
	var arrivata: Variant = bytes_to_var(b)
	check(arrivata is Dictionary, "arriva un Dictionary")
	check(Uno.squadra_valida(arrivata), "squadra valida dopo la rete")
	var rotta: Dictionary = (arrivata as Dictionary).duplicate(true)
	rotta.players[2]["vel"] = 9999
	check(not Uno.squadra_valida(rotta), "statistica assurda rifiutata")
	check(not Uno.squadra_valida({"players": []}), "squadra vuota rifiutata")
	check(not Uno.squadra_valida("ciao"), "non un Dictionary rifiutato")
	var ReteLan: GDScript = load("res://scripts/rete/rete_lan.gd")
	check(ReteLan.ip_valido("192.168.1.20") and not ReteLan.ip_valido("192.168.1") and not ReteLan.ip_valido("300.1.1.1"), "indirizzi")
	c.reset()
	return done()
