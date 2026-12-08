# "Dito finto" dell'allenamento guidato (gioco.gd --allenamento --bot): supera ogni lezione SOLO coi gesti veri,
# cioè posizioni sullo schermo passate a gesti.gd come farebbe un dito (giù, trascina, su), più il tasto Dribbling / Scatto e
# "Prova (3 volte)" sulla scheda. Usa gli aiuti di bot_dito.gd (linee disegnate nel tempo di più fotogrammi).
#   Passaggio rasoterra / a effetto: linea dritta / curva dal pallone al compagno
#   Tiro rasoterra / a giro: linea dritta / curva dal pallone dentro la porta
#   Colpo di testa: nel fermatempo linea da chi colpisce dentro la porta
#   Recupera palla: linea dal proprio giocatore al portatore · Dribbling: aspetta il duello (il difensore viene incontro), poi il tasto
#   Scatto: con l'avversario alle spalle si apre la fuga, poi il tasto
#   Portiere: linea dal portiere al punto della porta dove arriva il tiro
extends "res://scripts/partita/bot_dito.gd"

const DRIB_ATTESA := 0.5      # s veri di duello (o di fuga) prima di toccare il tasto (come una persona)
const PORTA_H := 1.0          # altezza a cui finisce la linea del tiro (m)
const PROFONDITA_MIN := 0.05  # m davanti alla telecamera sotto cui un punto non si proietta

var _duello_ms := 0


func _decidi(g, now: int) -> void:
	var t = g.allenamento
	if t == null or t.card or t.finished or t.done > 0.0 or t.errore > 0.0: # "Riprova": aspetta la prova da capo
		return
	var m = g.m
	var c: R.Player = m.ctrl[0]
	var b: R.Ball = m.ball
	var titolo: String = t.lesson().title
	if m.hint(0) == "dive":
		var s: R.Shot = b.shot
		var gk: R.Player = m.gk(0)
		_linea(g, now, _sch(g, gk.x, gk.y, 1.0), _sch(g, s.cx, -C.HL, s.ch), "tuffo")
		return
	if not m.duelFor(0) and not m.fleeFor(0):
		_duello_ms = 0
	match titolo:
		"Passaggio rasoterra", "Passaggio a effetto":
			if c != null and b.owner == c:
				var q: R.Player = m.players[9]
				var a := _sch(g, b.x, b.y, 0.3)
				var z := _sch(g, q.x, q.y, 0.0)
				if t.lesson().id == "passaggio_alto":
					_segui_guida(g, now, a, t.guida(), "curvo") # come una persona: sopra la linea guida
				else:
					_linea(g, now, a, z, "passaggio")
		"Tiro rasoterra", "Tiro a giro":
			if c != null and b.owner == c:
				var porta := Vector3(1.5, C.HL, PORTA_H)
				var a := _sch(g, b.x, b.y, 0.3)
				var z := _sch(g, porta.x, porta.y, porta.z)
				if t.lesson().id == "tiro_giro":
					var gd: Array = t.guida()
					_segui_guida(g, now, a, gd, "tiro", gd[-1] if not gd.is_empty() else null)
				else:
					_linea(g, now, a, z, "tiro", porta)
		"Colpo di testa": # fermatempo aperto: linea dalla testa di chi colpisce dentro la porta
			if m.headFor(0):
				var hp: R.Player = m.headWin.p
				var porta := Vector3(-1.5 if hp.x >= 0.0 else 1.5, C.HL, PORTA_H)
				_linea(g, now, _sch(g, hp.x, hp.y, 1.0), _sch(g, porta.x, porta.y, porta.z), "tiro", porta)
		"Recupera palla":
			if c != null and b.owner != null and b.owner.team == 1 and m.runOf(c) == null:
				_linea(g, now, _sch(g, c.x, c.y, 0.9), _sch(g, b.x, b.y, 0.0), "difesa")
		"Dribbling":
			if c == null or b.owner != c:
				return
			if m.duelFor(0):
				_tasto_dopo_attesa(g, now)
		"Scatto": # l'avversario è già alle spalle: la fuga si apre da sola
			if c != null and b.owner == c and m.fleeFor(0):
				_tasto_dopo_attesa(g, now)


# tocca il tasto in basso dopo DRIB_ATTESA s veri di duello o di fuga, una volta sola
func _tasto_dopo_attesa(g, now: int) -> void:
	if _duello_ms == 0:
		_duello_ms = now
	elif now - _duello_ms > DRIB_ATTESA * 1000.0:
		tocca_tasto(g)
		_duello_ms = now + 100000 # una volta per duello


# come bot_dito, ma un punto alla stessa profondità della telecamera (o dietro) non si proietta: si salta il gesto
# (subito dopo che una prova si rimette a posto la telecamera può essere ancora lontana)
func _sch(g, x: float, y: float, h: float) -> Vector3:
	var v = g.vista
	if "cam" in v and v.cam != null:
		var w := Vector3(v.flip * x, h, -v.flip * y)
		var vicino: Vector3 = (v.cam as Camera3D).global_transform.affine_inverse() * w
		if vicino.z > -PROFONDITA_MIN:
			return Vector3(-1.0, -1.0, 0.0)
	return super(g, x, y, h)


## linea disegnata sopra la guida dell'allenamento (punti del campo di allenamento.guida()), partendo dal pallone a:
## col compagno a 27-30 m una curva fatta sullo schermo (pancia 30%) in prospettiva restava quasi dritta sul campo
func _segui_guida(g, now: int, a: Vector3, guida: Array, tipo: String, fine_mondo: Variant = null) -> void:
	var punti: Array[Vector2] = []
	for w: Vector3 in guida.slice(1):
		var s := _sch(g, w.x, w.y, w.z)
		if not _dentro(g, s):
			conti.saltati += 1
			return
		punti.append(Vector2(s.x, s.y))
	if punti.is_empty() or not _dentro(g, a):
		conti.saltati += 1
		return
	_fine_mondo = fine_mondo
	g.gesti.down(Vector2(a.x, a.y), now, 0)
	_gesto.clear()
	for i in punti.size():
		var u0: Vector2 = Vector2(a.x, a.y) if i == 0 else punti[i - 1]
		_gesto.append(u0.lerp(punti[i], 0.5))
		_gesto.append(punti[i])
	conti[tipo] += 1
