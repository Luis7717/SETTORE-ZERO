# Prova del 1 contro 1 col collegamento vero (ENet su 127.0.0.1) in un processo solo, senza finestra:
# due nodi rete_lan.gd (uno ospita, l'altro entra), accordo ciao/via, poi due partite a turni insieme (lockstep.gd)
# con comandi a caso dei due "diti". Alla fine le due partite devono essere identiche.
#   $G --headless --path godot -s res://tools/prova_rete.gd [-- --tempo=30]
# Uscita 0 = tutto bene.
extends SceneTree

const ReteLan := preload("res://scripts/rete/rete_lan.gd")
const Lockstep := preload("res://scripts/rete/lockstep.gd")
const SimMatchScript := preload("res://sim/match.gd")
const Squadre := preload("res://scripts/partita/squadre_prova.gd")
const LIMITE_S := 240.0

var a: Node
var b: Node
var la: Object = null
var lb: Object = null
var ma: Object = null
var mb: Object = null
var r := RandomNumberGenerator.new()
var t0 := 0
var tempo := 30.0
var fase := "collega"
var arrivati := {"ciao": false, "via": false}


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--tempo="):
			tempo = float(arg.substr(8))
	r.seed = 7
	t0 = Time.get_ticks_msec()
	a = ReteLan.new()
	b = ReteLan.new()
	root.add_child(a)
	root.add_child(b)
	var err: String = a.crea("Casa")
	if err != "":
		_fine(1, "crea: " + err)
		return
	err = b.entra("127.0.0.1")
	if err != "":
		_fine(1, "entra: " + err)
		return
	b.collegato.connect(func() -> void: b.manda({"t": "ciao", "v": ReteLan.VERSIONE, "squadra": Squadre.ospiti()}))
	a.messaggio.connect(_msg_a)
	b.messaggio.connect(_msg_b)


func _partita(seme: int, sq_a: Dictionary, sq_b: Dictionary) -> Object:
	return SimMatchScript.new({"seed": seme, "halfLen": tempo, "human": [true, true], "autoGk": [true, true],
		"teams": [sq_a, sq_b], "testa": true, "parata": true, "rifiniture": true, "attacco": true,
		"portaAuto": true, "riprese": true, "falli": true, "contatti": true, "retropassaggio": true, "cervello": true})


func _msg_a(msg: Dictionary) -> void:
	if str(msg.get("t")) == "ciao":
		arrivati.ciao = true
		var opz := {"seme": 1234, "squadra_a": Squadre.casa(), "squadra_b": msg.squadra}
		a.manda({"t": "via", "opz": opz})
		ma = _partita(int(opz.seme), opz.squadra_a, opz.squadra_b)
		la = Lockstep.new(ma, 0)
		la.invia = a.manda
	elif la != null:
		la.ricevi(msg)


func _msg_b(msg: Dictionary) -> void:
	if str(msg.get("t")) == "via":
		arrivati.via = true
		var opz: Dictionary = msg.opz
		mb = _partita(int(opz.seme), opz.squadra_a, opz.squadra_b)
		lb = Lockstep.new(mb, 1)
		lb.invia = b.manda
	elif lb != null:
		lb.ricevi(msg)


func _comando(ls: Object) -> void:
	match r.randi_range(0, 4):
		0:
			ls.comandi().kick({"type": "auto", "tx": r.randf_range(-20, 20), "ty": r.randf_range(-40, 40), "tratto": true, "curve": 0.0})
		1:
			ls.comandi().move(r.randf_range(-30, 30), r.randf_range(-45, 45), true)
		2:
			ls.comandi().sw(r.randi_range(1, 10))
		3:
			ls.comando("sprint")
		4:
			ls.comandi().kick({"type": "shot", "tx": r.randf_range(-3, 3), "ty": (52.5 if ls.me == 0 else -52.5), "th": 0.5})


func _process(delta: float) -> bool:
	if (Time.get_ticks_msec() - t0) / 1000.0 > LIMITE_S:
		_fine(1, "tempo scaduto (fase %s, turni %s/%s)" % [fase, str(la.tick if la else -1), str(lb.tick if lb else -1)])
		return true
	if la == null or lb == null:
		return false
	fase = "gioca"
	if r.randf() < 0.05:
		_comando(la)
	if r.randf() < 0.05:
		_comando(lb)
	for i in 4: # 4 fotogrammi da 1/60 per giro: va più veloce del tempo vero
		la.passo(1.0 / 60.0)
		lb.passo(1.0 / 60.0 if r.randf() < 0.8 else 1.0 / 30.0)
	if ma.phase == "full" and mb.phase == "full":
		var ia := Lockstep.impronta(ma)
		var ib := Lockstep.impronta(mb)
		print("prova_rete: ciao %s via %s, turni %d/%d, risultato %s / %s, impronte %s, desync %s/%s" % [arrivati.ciao, arrivati.via,
			la.tick, lb.tick, str(ma.score), str(mb.score), "uguali" if ia == ib else "DIVERSE", la.desync, lb.desync])
		_fine(0 if ia == ib and not la.desync and not lb.desync else 1, "")
	return false


func _fine(codice: int, perche: String) -> void:
	if perche != "":
		print("prova_rete: ERRORE " + perche)
	if a:
		a.chiudi()
	if b:
		b.chiudi()
	quit(codice)
