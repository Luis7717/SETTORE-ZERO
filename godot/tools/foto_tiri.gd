# Foto dei calci da vicino per guardare le animazioni di tiro (figura_mocap.gd, mosse/calcio_posa.gd): una partita
# vera del motore col portatore che corre verso la porta, un passo del motore a ogni fotogramma (come prova_vista
# --scena=dribbling_ok, non dipende da quanto è veloce il PC), rallenty prima del calcio come nell'area di tiro e
# dito che disegna dal pallone (la carica) prima che parta il calcio; poi un foglio di fotogrammi intorno al
# contatto (da CARICA_DA s prima a DOPO s dopo, uno ogni --ogni s di partita) con la telecamera vicina di fianco.
# Uso (finestra vera, non --headless):
#   $G --path godot -s res://tools/foto_tiri.gd -- --cartella=DIR [--tipi=collo,giro,...] [--vista=lato|diag|dietro|fronte]
#      [--ogni=0.04] [--senza-carica] [--mancino]
# tipi: collo (tiro dritto alto), giro (tiro a giro), rasoterra, piatto (passaggio a terra), lancio, cross, volo (al
# volo), prima (di prima), rigore, fermo (tiro col portatore fermo: col dito la gamba resta carica).
# Scrive DIR/<tipo>_<vista>.png e stampa clip, contatto e piede in ogni foglio.
extends SceneTree

const VISTA := preload("res://scenes/vista_partita.tscn")
const PV := preload("res://scripts/partita/prova_vista.gd")
const R := preload("res://sim/records.gd")
const DT := 1.0 / 60.0
const RALLENTY := 0.22         # tempo nell'area di tiro (come gioco.gd)
const DITO_S := 0.6            # s veri di dito che disegna prima del calcio (nel rallenty: 0,13 s di partita)
const PRIMA := 0.32            # s di partita fotografati prima del calcio ...
const DOPO := 0.62             # ... e dopo
const TILE := Vector2i(240, 330)
const COLONNE := 6
const STILE_DITO := {"collo": "collo", "giro": "giro", "rasoterra": "rasoterra", "piatto": "piatto", "lancio": "lancio",
	"cross": "lancio", "fermo": "collo"}   # stile della carica col dito (gesti.gd carica_calcio)
const TIPI := ["collo", "giro", "rasoterra", "piatto", "lancio", "cross", "volo", "prima", "rigore", "fermo"]
const VISTE := {"lato": Vector3(5.2, 1.3, 0.6), "diag": Vector3(4.0, 1.6, -3.6), "dietro": Vector3(1.0, 1.7, 5.0),
	"fronte": Vector3(-1.2, 1.4, -5.2)}

var _opz := {}
var vista: Node3D
var m: SimMatch


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var p := a.substr(2).split("=", true, 1)
			_opz[p[0]] = p[1] if p.size() > 1 else "1"
	_giro.call_deferred()


func _giro() -> void:
	var tipi: Array = TIPI if not _opz.has("tipi") else Array(String(_opz.tipi).split(","))
	var cartella: String = _opz.get("cartella", "shots/tiri")
	if cartella.is_relative_path():
		cartella = ProjectSettings.globalize_path("res://").path_join("..").path_join(cartella).simplify_path()
	DirAccess.make_dir_recursive_absolute(cartella)
	for viste_s: String in String(_opz.get("vista", "lato")).split(","):
		for tipo: String in tipi:
			await _foglio(tipo, viste_s, cartella.path_join("%s_%s.png" % [tipo, viste_s]))
	quit()


func _nuova_partita() -> void:
	if vista != null:
		vista.dispose()
		root.remove_child(vista)
		vista.free()
	var squadre := [PV.squadra("Rossi", 78.0, 22), PV.squadra("Blu", 72.0, 23)]
	if _opz.has("mancino"):   # nomi che fanno mancino (1 su 5, figura_mocap.gd): si cerca un nome che lo dia
		for i in 200:
			var n := "Rossi9x%d" % i
			if absi(hash("0:" + n)) % 5 == 0:
				squadre[0].players[9].name = n
				break
	m = SimMatch.new({"seed": 5, "halfLen": 600.0, "human": [true, false], "kickoff": 0, "teams": squadre,
		"testa": true, "parata": true, "rifiniture": true, "attacco": true, "portaAuto": true, "contatti": true,
		"retropassaggio": true})
	vista = VISTA.instantiate()
	root.add_child(vista)
	vista.setup(m, 0)
	for i in 3:   # prima posa (figure create)
		vista.update_view(0.0, DT)
		await process_frame


# tutti fermi lontano dall'azione (tranne il portiere avversario e chi serve): niente contrasti che rovinano la foto
func _sgombra(tieni: Array) -> void:
	for q: R.Player in m.players:
		if tieni.has(q) or (q.team == 1 and q.pos == "P"):
			continue
		q.x = clampf(q.x, -30.0, 30.0)
		q.y = -20.0 - q.i * 1.5 if q.team == 0 else -12.0 - q.i * 1.5
		q.vx = 0.0
		q.vy = 0.0


func _metti(p: R.Player, x: float, y: float, fx: float, fy: float, v: float) -> void:
	p.x = x
	p.y = y
	p.fx = fx
	p.fy = fy
	p.vx = fx * v
	p.vy = fy * v
	p.state = "play"


func _palla(p: R.Player) -> void:
	m.phase = "play"
	m.restart = null
	m.ball.owner = p
	m.ball.last = p
	m.ball.kick = null
	m.ball.x = p.x + p.fx * 0.6
	m.ball.y = p.y + p.fy * 0.6
	m.ball.h = 0.0
	m.ctrl[0] = p


# prepara il tipo e ritorna {p: chi calcia, calcia: Callable (fa partire il calcio dal motore), a: s di partita in cui
# chiamarla (−1 = la fa partire il motore da solo), carica: true se c'è il dito che disegna prima}
func _prepara(tipo: String) -> Dictionary:
	var p: R.Player = m.players[9]
	var q: R.Player = m.players[10]
	var dir := 1.0
	match tipo:
		"fermo":
			# punizione: il battitore aspetta fermo sul pallone mentre il dito disegna il tiro (la gamba resta carica)
			_sgombra([p])
			m.setRestart("freekick", 0, 3.0, 24.0, p)
			var tk: R.Player = m.restart.taker
			m.ctrl[0] = tk
			var sf := {"type": "shot", "tx": 1.2, "ty": 50.0, "th": 1.7, "tratto": true, "curve": 0.0}
			return {"p": tk, "calcia": func() -> void: m.userKick(0, sf), "a": 1.6, "carica": true}
		"collo", "giro", "rasoterra":
			_sgombra([p])
			_metti(p, 3.0, 22.0, 0.0, 1.0, 5.5)
			_palla(p)
			var spec := {"type": "shot", "tx": 1.2, "ty": 50.0, "th": 1.7, "tratto": true, "curve": 0.0}
			if tipo == "giro":
				spec = {"type": "shot", "tx": -2.6, "ty": 50.0, "th": 1.6, "tratto": true, "curve": 7.0}
			elif tipo == "rasoterra":
				spec.th = 0.0
			return {"p": p, "calcia": func() -> void: m.userKick(0, spec), "a": 0.75, "carica": true}
		"piatto", "lancio":
			_sgombra([p, q])
			_metti(p, 3.0, 4.0, 0.0, 1.0, 5.0)
			_metti(q, -6.0 if tipo == "piatto" else -18.0, 14.0 if tipo == "piatto" else 34.0, 0.0, 1.0, 0.0)
			_palla(p)
			var sp := {"type": "auto", "tx": q.x, "ty": q.y, "tratto": true, "curve": 0.0}
			return {"p": p, "calcia": func() -> void: m.userKick(0, sp), "a": 0.75, "carica": true}
		"cross":
			_sgombra([p, q])
			_metti(p, 24.0, 30.0, 0.0, 1.0, 5.5)
			_metti(q, -1.0, 40.0, 0.0, 1.0, 0.0)
			_palla(p)
			var sc := {"type": "auto", "tx": q.x, "ty": q.y + 2.0, "tratto": true, "curve": -5.0}
			return {"p": p, "calcia": func() -> void: m.userKick(0, sc), "a": 0.75, "carica": true}
		"volo":
			_sgombra([p, q])
			_metti(p, 2.0, 38.0, 0.0, 1.0, 0.0)
			_metti(q, 22.0, 34.0, -1.0, 0.0, 0.0)
			m.phase = "play"
			m.restart = null
			m.ball.owner = null
			m.ball.kick = R.Kick.make(0, q, "loft", 0.0, [], true)
			# pallone che arriva di lato all'altezza del ginocchio, già a portata del destro: colpo al volo subito
			# (sotto 1,7 m il motore lo stopperebbe al primo contatto); come tests/test_tiri.gd
			m.ball.x = p.x + 0.45 * dir
			m.ball.y = p.y + 0.55
			m.ball.h = 0.85
			m.ball.vx = 4.0
			m.ball.vy = 0.0
			m.ball.vh = 0.5
			return {"p": p, "calcia": func() -> void: m.airHit(p, "volley"), "a": 0.02, "carica": false}
		"prima":
			_sgombra([p, q])
			# nella nostra metà, pallone che arriva da davanti a sinistra (come tests/test_tiri.gd)
			_metti(p, 2.0, -12.0, 0.0, 1.0, 0.0)
			_metti(q, -6.0, -4.0, 0.0, -1.0, 0.0)
			m.ctrl[0] = q
			_palla(q)
			m.userKick(0, {"type": "auto", "tx": p.x + 0.5, "ty": p.y + 1.5, "tratto": true, "curve": 0.0})
			m.ctrl[0] = p
			m.userQueue(0, p, {"type": "shot", "tx": 1.5, "ty": 50.0, "th": 1.2, "tratto": true, "curve": 0.0})
			return {"p": p, "calcia": Callable(), "a": -1.0, "carica": false}
		"rigore":
			_sgombra([p])
			m.setRestart("penalty", 0, 0.0, 39.0, p)
			var rg: R.Player = m.restart.taker   # il rigorista lo sceglie il motore
			m.ctrl[0] = rg
			var sr := {"type": "shot", "tx": 2.4, "ty": 50.0, "th": 0.9}
			return {"p": rg, "calcia": func() -> void: m.userKick(0, sr), "a": 2.5, "carica": false}
	return {}


func _foglio(tipo: String, dove: String, file: String) -> void:
	await _nuova_partita()
	var cfg := _prepara(tipo)
	var p: R.Player = cfg.p
	var fig: Node3D = vista._figs[m.players.find(p)]
	var a: float = cfg.a
	var ogni := float(_opz.get("ogni", "0.04"))
	var carica: bool = cfg.carica and not _opz.has("senza-carica")
	var tempo := 0.0
	var calciato := -1.0          # tempo di partita del calcio (−1 = non ancora)
	var dito := -1.0              # secondi veri di dito (−1 = non ancora)
	var buf: Array = []           # [tempo di partita, Image] degli ultimi PRIMA s
	var scatti: Array = []
	var prossimo := 0.0
	var cam := Vector3.ZERO
	var info := ""
	var n := 0
	while n < 4000:
		n += 1
		# rallenty da poco prima del calcio (come l'area di tiro); il rigore e il volo a velocità vera
		var ts := 1.0
		if a > 0.0 and tipo != "rigore" and tipo != "volo" and tempo > a - 0.25 and calciato < 0.0:
			ts = RALLENTY
		if calciato >= 0.0:
			ts = RALLENTY if tipo != "rigore" and tipo != "volo" else 1.0
		var dt := DT * ts
		# dito che disegna dal pallone per DITO_S s veri prima del calcio
		if a > 0.0 and calciato < 0.0 and tempo >= a:
			if carica and dito < 0.0:
				dito = 0.0
			if carica and dito < DITO_S:
				dito += DT
				if "carica" in vista:
					vista.carica = {"p": p, "stile": STILE_DITO.get(tipo, "collo")}
			else:
				if "carica" in vista:
					vista.carica = {}
				if cfg.calcia.is_valid():
					cfg.calcia.call()
				a = -1.0
		m.step(dt)
		m.events.clear()
		tempo += dt
		if calciato < 0.0 and p.kickAnim > 0.3:
			calciato = tempo
			prossimo = tempo - PRIMA
			var b: Object = m.ball
			info = "%s: calcio %s vh %.2f curl %.2f v %.1f" % [tipo, b.kick.type if b.kick != null else "-", b.vh, Vector2(b.cax, b.cay).length(), Vector2(b.vx, b.vy).length()]
		vista.update_view(dt, DT)
		var s: float = vista.flip
		var c := Vector3(s * p.x, 0.0, -s * p.y)
		cam = c if n == 1 or calciato < 0.0 and tempo < 0.05 else cam.lerp(c, 0.15)
		var o: Vector3 = VISTE.get(dove, VISTE.lato)
		vista.cam.fov = 34.0
		vista.cam.look_at_from_position(cam + o, cam + Vector3(0, 0.75, 0), Vector3.UP)
		await RenderingServer.frame_post_draw
		var img := _ritaglio()
		if calciato < 0.0:
			buf.append([tempo, img])
			while buf.size() > 0 and buf[0][0] < tempo - PRIMA - 0.05:
				buf.pop_front()
		else:
			if scatti.is_empty():
				for x: Array in buf:
					if x[0] >= prossimo:
						scatti.append(x)
						prossimo = x[0] + ogni
			if tempo >= prossimo:
				scatti.append([tempo, img])
				prossimo += ogni
			if tempo > calciato + DOPO:
				break
	if calciato < 0.0:
		print("foto_tiri %s: nessun calcio" % tipo)
		return
	var st: Dictionary = fig.mocap.stato()
	print("%s  clip %s  (fotogrammi %d)" % [info, st.clip, scatti.size()])
	var righe := ceili(scatti.size() / float(COLONNE))
	var foglio := Image.create(TILE.x * COLONNE, TILE.y * righe, false, Image.FORMAT_RGBA8)
	for i in scatti.size():
		var im: Image = scatti[i][1]
		foglio.blit_rect(im, Rect2i(Vector2i.ZERO, TILE), Vector2i((i % COLONNE) * TILE.x, (i / COLONNE) * TILE.y))
		# segno rosso sul fotogramma del calcio (il primo dopo il contatto)
		if scatti[i][0] >= calciato and (i == 0 or scatti[i - 1][0] < calciato):
			foglio.fill_rect(Rect2i((i % COLONNE) * TILE.x, (i / COLONNE) * TILE.y, TILE.x, 6), Color.RED)
	foglio.save_png(file)
	print("foglio %s" % file)


func _ritaglio() -> Image:
	var img := root.get_viewport().get_texture().get_image()
	var w := img.get_width()
	var h := img.get_height()
	# 300×412 su 390×844 (proporzionale: la finestra può essere più grande con lo schermo scalato)
	var cw := int(w * 300.0 / 390.0)
	var ch := int(h * 412.0 / 844.0)
	var cut := img.get_region(Rect2i((w - cw) / 2, maxi(0, (h - ch) / 2 - int(h * 20.0 / 844.0)), cw, ch))
	cut.resize(TILE.x, TILE.y, Image.INTERPOLATE_BILINEAR)
	cut.convert(Image.FORMAT_RGBA8)   # come il foglio (blit_rect vuole lo stesso formato)
	return cut
