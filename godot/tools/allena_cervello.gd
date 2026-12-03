# Regolazione automatica dei pesi del cervello (sim/cervello.gd, costanti W_*). Non è un test.
# Strategia evolutiva semplice (1+λ): a ogni generazione λ varianti dei pesi migliori (2-3 pesi cambiati di un fattore
# casuale, generatore con seme), ognuna giocata da un processo Godot a parte (tools/misura_cervello.gd con --pesi) sulle
# STESSE partite (semi fissi: il motore è ripetibile, quindi il confronto è esatto su quelle partite). Si tiene la
# variante con l'obiettivo più basso; il passo si allarga se si migliora spesso e si stringe se no (regola di 1/5).
# Obiettivo = indicatori dei movimenti senza palla di tutte e due le squadre (meno corse incontro e tagli addosso, più
# linee libere, spazio alla ricezione, profondità, occasioni) più un freno sull'equilibrio (xG della CPU rispetto alla
# persona simulata, che non deve peggiorare rispetto alla partenza).
#   $G --headless --path godot -s res://tools/allena_cervello.gd -- --cartella=C:/percorso --generazioni=20
#   opzioni: --lavoratori=4 (varianti per generazione, = λ) · --pezzi=1 (processi per variante: le partite si
#            dividono) · --partite=12 --seme=101 (partite di ogni prova)
#            --tempo=60 · --sigma=0.35 · --da=FILE.json (pesi di partenza) · --rng=7 (seme delle varianti)
# Scrive in cartella: allena.log (una riga per prova), migliori.json (pesi migliori finora), p_*.json / r_*.json.
extends SceneTree

const Cervello := preload("res://sim/cervello.gd")
const Misura := preload("res://tools/misura_cervello.gd")

const ATTESA_MS := 500
const PESO_MAX_K := 6.0        # un peso al massimo tante volte il suo valore di partenza ...
const PESO_ZERO := 0.05        # ... e un peso a zero può ripartire da tanto
const SIGMA_MIN := 0.08
const SIGMA_MAX := 0.8
# obiettivo (da abbassare): peso di ogni indicatore (media delle due squadre; la persona conta PERSONA_K)
const OBIETTIVO := {"incontro": 4.0, "addosso": 3.0, "coppie": 0.4, "stessa_linea": 0.3, "linee": -0.3,
	"linee_avanti": -2.0, "profondita": -1.5, "in_fuorigioco": 1.0, "ampiezza": -0.5, "tagli_addosso": 2.0,
	"tagli_lato_palla": 1.0, "ric_spazio": -0.15, "pass_ok": -1.5, "ric_avanti": -0.1, "occasioni": -0.5,
	"xg": -2.0, "tiri": -0.1}
const PERSONA_K := 1.5
const EQUILIBRIO_K := 6.0      # per ogni xG in più della CPU sulla persona oltre la partenza (+ tolleranza)
const EQUILIBRIO_TOL := 0.05
const CALO_K := 4.0            # per ogni xG totale (le due squadre) sotto CALO_MIN della partenza: niente partite sterili
const CALO_MIN := 0.8

var cartella := ""
var opz := {}
var rng := RandomNumberGenerator.new()
var prova := 0
var base_diff := 0.0
var base_xg := 0.0
var log_f: FileAccess = null


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			opz[kv[0]] = kv[1] if kv.size() > 1 else "1"
	cartella = String(opz.get("cartella", ""))
	if cartella == "" or not DirAccess.dir_exists_absolute(cartella):
		push_error("allena_cervello: serve --cartella=PERCORSO esistente")
		quit(2)
		return
	rng.seed = int(opz.get("rng", "7"))
	log_f = FileAccess.open(cartella.path_join("allena.log"), FileAccess.READ_WRITE if FileAccess.file_exists(cartella.path_join("allena.log")) else FileAccess.WRITE)
	log_f.seek_end()
	var pesi: Dictionary = Cervello.PESI.duplicate()
	if opz.has("da"):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(String(opz.da)))
		if d is Dictionary:
			for k: String in d:
				if pesi.has(k):
					pesi[k] = float(d[k])
	_allena(pesi)
	log_f.close()
	quit(0)


func _scrivi(riga: String) -> void:
	print(riga)
	log_f.store_line(riga)
	log_f.flush()


func _allena(pesi: Dictionary) -> void:
	var gen := int(opz.get("generazioni", "20"))
	var lam := int(opz.get("lavoratori", "4"))
	var sigma := float(opz.get("sigma", "0.35"))
	# partenza: cervello spento (per il freno sull'equilibrio) e pesi di partenza
	var due := _gioca([{"_spento": 1.0}, pesi])
	var spento: Dictionary = due[0]
	base_diff = _xg_diff(spento)
	base_xg = _xg_tot(spento)
	_scrivi("SPENTO J=%.4f xgdiff=%.3f %s" % [_obiettivo(spento), base_diff, _riassunto(spento)])
	var migliore: Dictionary = pesi
	var ris: Dictionary = due[1]
	var jm := _obiettivo(ris)
	_scrivi("PARTENZA J=%.4f %s %s" % [jm, _riassunto(ris), JSON.stringify(pesi)])
	_salva(migliore, jm)
	for g in gen:
		var varianti: Array = []
		for k in lam:
			varianti.append(_variante(migliore, sigma))
		var esiti := _gioca(varianti)
		var meglio := 0
		for k in lam:
			var j := _obiettivo(esiti[k])
			_scrivi("gen %d var %d J=%.4f %s %s" % [g, k, j, _riassunto(esiti[k]), JSON.stringify(varianti[k])])
			if j < jm:
				jm = j
				migliore = varianti[k]
				meglio += 1
		# regola di 1/5: con λ varianti, se ne migliora almeno una su cinque il passo cresce
		sigma = clampf(sigma * (1.25 if meglio * 5 >= lam else 0.85), SIGMA_MIN, SIGMA_MAX)
		_scrivi("GEN %d migliore J=%.4f sigma=%.3f %s" % [g, jm, sigma, JSON.stringify(migliore)])
		_salva(migliore, jm)


func _salva(pesi: Dictionary, j: float) -> void:
	var f := FileAccess.open(cartella.path_join("migliori.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(pesi))
	f.close()
	var f2 := FileAccess.open(cartella.path_join("migliori_j.txt"), FileAccess.WRITE)
	f2.store_string("%.5f" % j)
	f2.close()


## variante: 2-3 pesi moltiplicati per exp(sigma · gauss), dentro i limiti
func _variante(pesi: Dictionary, sigma: float) -> Dictionary:
	var v := pesi.duplicate()
	var chiavi: Array = v.keys()
	var n := 2 + rng.randi_range(0, 1)
	for i in n:
		var k: String = chiavi[rng.randi_range(0, chiavi.size() - 1)]
		var p0: float = float(Cervello.PESI[k])
		var x: float = float(v[k])
		if x <= 0.0:
			x = PESO_ZERO * maxf(p0, 0.1)
		x *= exp(sigma * rng.randfn(0.0, 1.0))
		v[k] = clampf(x, 0.0, PESO_MAX_K * maxf(p0, 0.1))
	return v


## gioca le prove in parallelo (un processo per prova) e ritorna i totali di misura_cervello; pesi con la chiave
## "_spento" = partita col cervello spento
func _gioca(lista: Array) -> Array:
	var pids: Array = []
	var outs: Array = []
	var exe := OS.get_executable_path()
	var progetto := ProjectSettings.globalize_path("res://")
	var pezzi := maxi(1, int(opz.get("pezzi", "1")))
	var tutte := int(opz.get("partite", "12"))
	var seme0 := int(opz.get("seme", "101"))
	for pesi: Dictionary in lista:
		var cervello: bool = not pesi.has("_spento")
		prova += 1
		var fp := cartella.path_join("p_%d.json" % prova)
		var f := FileAccess.open(fp, FileAccess.WRITE)
		f.store_string(JSON.stringify(pesi))
		f.close()
		var parti: Array = []
		var fatte := 0
		for k in pezzi:
			var n := (tutte - fatte) / (pezzi - k)
			var fo := cartella.path_join("r_%d_%d.json" % [prova, k])
			if FileAccess.file_exists(fo):
				DirAccess.remove_absolute(fo)
			var args := ["--headless", "--path", progetto, "-s", "res://tools/misura_cervello.gd", "--",
				"--partite=%d" % n, "--seme=%d" % (seme0 + fatte), "--tempo=" + String(opz.get("tempo", "60")),
				"--cervello=" + ("1" if cervello else "0"), "--json=" + fo, "--zitto"]
			if cervello and not pesi.is_empty():
				args.append("--pesi=" + fp)
			pids.append(OS.create_process(exe, args))
			parti.append(fo)
			fatte += n
		outs.append(parti)
	var vivi := true
	while vivi:
		OS.delay_msec(ATTESA_MS)
		vivi = false
		for pid: int in pids:
			if pid > 0 and OS.is_process_running(pid):
				vivi = true
	var esiti: Array = []
	for parti: Array in outs:
		var somma := {}
		var ok := true
		for fo: String in parti:
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(fo)) if FileAccess.file_exists(fo) else null
			if not d is Dictionary:
				push_error("allena_cervello: prova senza risultato %s" % fo)
				ok = false
				continue
			for k: String in d:
				somma[k] = float(somma.get(k, 0.0)) + float(d[k])
		esiti.append(somma if ok else {})
	return esiti


static func _xg_tot(d: Dictionary) -> float:
	return float(Misura.indicatori(d, "_c").xg) + float(Misura.indicatori(d, "_u").xg)


static func _xg_diff(d: Dictionary) -> float:
	return float(Misura.indicatori(d, "_c").xg) - float(Misura.indicatori(d, "_u").xg)


func _obiettivo(d: Dictionary) -> float:
	if d.is_empty() or float(d.get("partite", 0.0)) < 1.0:
		return 1e9
	var iu := Misura.indicatori(d, "_u")
	var ic := Misura.indicatori(d, "_c")
	var j := 0.0
	for k: String in OBIETTIVO:
		j += float(OBIETTIVO[k]) * (float(iu[k]) * PERSONA_K + float(ic[k])) / (PERSONA_K + 1.0)
	j += EQUILIBRIO_K * maxf(0.0, _xg_diff(d) - base_diff - EQUILIBRIO_TOL)
	j += CALO_K * maxf(0.0, base_xg * CALO_MIN - _xg_tot(d))
	return j


static func _riassunto(d: Dictionary) -> String:
	if d.is_empty():
		return "(vuoto)"
	var iu := Misura.indicatori(d, "_u")
	var ic := Misura.indicatori(d, "_c")
	return "[inc %.3f/%.3f add %.3f/%.3f lin %.2f/%.2f av %.2f/%.2f prof %.2f/%.2f tagliA %.2f/%.2f ricS %.2f/%.2f ok %.2f/%.2f xg %.2f/%.2f gol %.2f/%.2f]" % [
		iu.incontro, ic.incontro, iu.addosso, ic.addosso, iu.linee, ic.linee, iu.linee_avanti, ic.linee_avanti,
		iu.profondita, ic.profondita, iu.tagli_addosso, ic.tagli_addosso, iu.ric_spazio, ic.ric_spazio, iu.pass_ok,
		ic.pass_ok, iu.xg, ic.xg, iu.gol, ic.gol]
