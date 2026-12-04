# Apertura di un pacchetto (Luis 2026-12-01: "animazioni fighe e lunghe, più forte il giocatore più animato. Un
# po' stile FUT"). Velo su tutto lo schermo sopra la schermata Pacchetti (scripts/menu/pacchetti.gd):
#   1. il pacchetto fluttua, con un bagliore del colore del giocatore migliore (indizio); "Tocca per aprire"
#   2. si scuote (più a lungo e più forte se dentro c'è un oro o un fuoriclasse), lampo e scoppio di scintille
#   3. un giocatore alla volta, dal più forte (Pacchetti.apri li dà già in ordine), con la regia della sua rarità:
#      bronzo  = la carta si gira in fretta;
#      argento = raggi d'argento, la carta si gira, riflesso;
#      oro     = "walkout": schermo scuro, raggi dorati che girano, tre indizi uno dopo l'altro (nazionalità con
#                la bandierina, ruolo, valutazione che sale), poi la carta cade dall'alto con onda d'urto e scintille;
#      fuoriclasse = come l'oro ma più lungo, viola e oro, fuochi d'artificio, battito degli indizi, scritta
#                FUORICLASSE, la carta gira su se stessa due volte, scossa dello schermo.
#      Dentro ogni rarità gli indizi durano di più col giocatore più forte (_piano).
#   Un tocco salta al momento in cui la carta è girata; carta girata + tocco = giocatore dopo. "Salta" in alto
#   a destra va subito alla fine. Alla fine il segnale `finita` (la schermata mostra Tieni / Scarta).
# Tutto disegnato qui (_draw: fondo, raggi, onde, scintille, pacchetto) più la carta (MenuCartaFut) e le scritte.
extends Control

signal finita

const T := preload("res://scripts/menu/tema_menu.gd")
const U := preload("res://scripts/menu/ui.gd")
const D := preload("res://scripts/menu/menu_dati.gd")
const Pk := preload("res://scripts/carriera/pacchetti.gd")

const FONDO := Color(0.015, 0.02, 0.05, 0.96)
## colore dei raggi e delle scintille per rarità
const LUCE := {"bronzo": Color("#d9935a"), "argento": Color("#e6eef6"), "oro": Color("#ffd23f"), "fuoriclasse": Color("#b46cff")}
const ORO_FUOCHI := Color("#ffd93d")
## [colore in alto, colore in basso, scritta] del disegno di ogni pacchetto
const PACCHETTO := {
	"benvenuto": [Color("#38d6b5"), Color("#0b5d63"), Color("#eafffb")],
	"bronzo": [Color("#e0a36c"), Color("#6b3a1c"), Color("#fff1e3")],
	"argento": [Color("#f2f6fa"), Color("#6f7c89"), Color("#17202c")],
	"oro": [Color("#ffe685"), Color("#b98207"), Color("#2a1d00")],
	"campioni": [Color("#5a23a0"), Color("#12052a"), Color("#ffd93d")],
	"speciale": [Color("#ff4f7b"), Color("#2a0533"), Color("#fff3b0")],
}
## secondi dello scuotimento del pacchetto secondo il giocatore migliore
const SCUOTI := {"bronzo": 0.7, "argento": 1.1, "oro": 1.9, "fuoriclasse": 3.0}
const LARGHEZZA_CARTA := 210.0
const BANDIERA_W := 42.0         # px: bandierina della nazione sotto il primo indizio
const MAX_SCINTILLE := 450

var giocatori: Array = []
var tipo := "bronzo"
var colori: Array = []
var k1 := -1
var vibra := true

var _ovr: Array = []
var _rar: Array = []
var _fase := "pacchetto"         # pacchetto, apertura, rivela, fine
var _t := 0.0
var _i := 0
var _piano := {}
var _carta: MenuCartaFut = null
var _scritte: Array = []         # Label degli indizi (e la bandierina della nazione)
var _testo_sotto: Label = null   # rarità e "2 / 3" sotto la carta
var _hint: Label = null
var _lampo: ColorRect = null
var _scintille: Array = []       # {p, v, t, vita, c, r, g}
var _onde: Array = []            # {t, c}
var _raggi := 0.0                # 0..1 quanto si vedono
var _raggi_col := Color.WHITE
var _raggi_giro := 0.0
var _tinta := Color(0, 0, 0, 0)
var _scossa := 0.0
var _fuochi_t := 0.0
var _indizi_fatti := 0
var _atterrata := false
var _rng := RandomNumberGenerator.new()


## velo dell'apertura: giocatori dal più forte (Pacchetti.apri), valutazioni già calcolate (ovr)
static func nuova(lista: Array, valutazioni: Array, tipo_pacchetto: String, colori_squadra: Array, k1_squadra: int, vibrazione: bool) -> Control:
	var a: Control = load("res://scripts/menu/apertura_pacchetto.gd").new()
	a.name = "AperturaPacchetto"
	a.giocatori = lista
	a._ovr = valutazioni
	for o: int in valutazioni:
		a._rar.append(Pk.rarita(o))
	a.tipo = tipo_pacchetto
	a.colori = colori_squadra
	a.k1 = k1_squadra
	a.vibra = vibrazione
	return a


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 60
	_rng.randomize()
	_lampo = ColorRect.new()
	_lampo.color = Color(1, 1, 1, 0)
	_lampo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lampo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lampo.z_index = 5
	add_child(_lampo)
	_hint = _scritta("Tocca per aprire", 15, T.DIM, T.PESO_FORTE)
	var salta := U.bottone("Salta", "BtnFantasma", _vai_alla_fine, 36)
	salta.custom_minimum_size.x = 84
	salta.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	salta.position = Vector2(-96, 54)
	salta.z_index = 6
	add_child(salta)
	resized.connect(func() -> void: salta.position = Vector2(size.x - 96.0, 54.0))
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)


# ---------------------------------------------------------------- tocchi
func _gui_input(ev: InputEvent) -> void:
	var su: bool = (ev is InputEventMouseButton and not ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and not ev.pressed)
	if su:
		accept_event()
		tocco()


## un tocco: apre il pacchetto, salta alla carta girata o passa al giocatore dopo
func tocco() -> void:
	match _fase:
		"pacchetto":
			_fase = "apertura"
			_t = 0.0
			_hint.visible = false
		"apertura":
			_t = maxf(_t, float(SCUOTI[_migliore()]) - 0.05)
		"rivela":
			if not _atterrata:
				_t = float(_piano.atterra)
			elif _t > float(_piano.atterra) + 0.25:
				_prossimo()


func _vai_alla_fine() -> void:
	if _fase == "fine":
		return
	_fase = "fine"
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func() -> void:
		finita.emit()
		queue_free())


func _migliore() -> String:
	return _rar[0] if not _rar.is_empty() else "bronzo"


# ---------------------------------------------------------------- tempo
func _process(dt: float) -> void:
	_t += dt
	_raggi_giro += dt * (0.35 + _raggi * 0.5)
	_scossa = maxf(0.0, _scossa - dt * 2.2)
	_lampo.color.a = maxf(0.0, _lampo.color.a - dt * 2.5)
	_aggiorna_scintille(dt)
	match _fase:
		"pacchetto":
			_tinta = Color(LUCE[_migliore()], 0.10 + 0.05 * sin(_t * 3.0))
		"apertura":
			_passo_apertura()
		"rivela":
			_passo_rivela(dt)
	queue_redraw()


func _passo_apertura() -> void:
	var d: float = SCUOTI[_migliore()]
	var u := clampf(_t / d, 0.0, 1.0)
	_tinta = Color(LUCE[_migliore()], 0.12 + 0.35 * u)
	if _migliore() == "oro" or _migliore() == "fuoriclasse":
		_raggi = u * 0.7
		_raggi_col = LUCE[_migliore()]
	if _t >= d:
		_lampo.color.a = 1.0
		_scoppio(_centro(), (PACCHETTO.get(tipo, PACCHETTO.bronzo) as Array)[0], 90, 520.0)
		_vibra(40)
		_i = 0
		_inizia_rivela()


## tempi del giocatore _i: quando arrivano gli indizi e la carta, e come entra
func _piano_per(i: int) -> Dictionary:
	var r: String = _rar[i]
	var o: int = _ovr[i]
	var base := {"bronzo": 46, "argento": 65, "oro": 75, "fuoriclasse": 85}[r] as int
	var forza := clampf((o - base) / 10.0, 0.0, 1.0)  # dentro la rarità: più forte = più lungo
	match r:
		"bronzo":
			return {"indizi": [], "carta": 0.15, "entra": 0.45, "giri": 1.0, "cade": false}
		"argento":
			return {"indizi": [], "carta": 0.35 + 0.2 * forza, "entra": 0.6, "giri": 1.0, "cade": false}
		"oro":
			var d := 1.0 + 0.5 * forza
			return {"indizi": [0.5, 0.5 + d, 0.5 + 2.0 * d], "durata": d, "carta": 0.5 + 3.0 * d, "entra": 0.55, "giri": 0.0, "cade": true}
		_:
			var d2 := 1.4 + 0.6 * forza
			return {"indizi": [0.7, 0.7 + d2, 0.7 + 2.0 * d2], "durata": d2, "banner": 0.7 + 3.0 * d2,
				"carta": 0.7 + 3.0 * d2 + 1.3, "entra": 1.1, "giri": 2.0, "cade": true}


func _inizia_rivela() -> void:
	_fase = "rivela"
	_t = 0.0
	_piano = _piano_per(_i)
	_piano["atterra"] = float(_piano.carta) + float(_piano.entra)
	_atterrata = false
	_indizi_fatti = 0
	_togli_scritte()
	if _carta != null:
		_carta.queue_free()
		_carta = null
	if _testo_sotto != null:
		_testo_sotto.queue_free()
		_testo_sotto = null
	_hint.visible = false
	var r: String = _rar[_i]
	_raggi_col = LUCE[r]
	_raggi = {"bronzo": 0.0, "argento": 0.35, "oro": 0.85, "fuoriclasse": 1.0}[r]
	_tinta = Color(LUCE[r], {"bronzo": 0.08, "argento": 0.14, "oro": 0.26, "fuoriclasse": 0.34}[r])


func _passo_rivela(dt: float) -> void:
	var r: String = _rar[_i]
	var p: Dictionary = giocatori[_i]
	var indizi: Array = _piano.indizi
	# indizi uno alla volta (oro e fuoriclasse)
	while _indizi_fatti < indizi.size() and _t >= float(indizi[_indizi_fatti]) and _t < float(_piano.carta):
		_mostra_indizio(_indizi_fatti, p, r)
		_indizi_fatti += 1
		_vibra(15)
	if _piano.has("banner") and _t >= float(_piano.banner) and _t < float(_piano.carta) and not _piano.get("banner_fatto", false):
		_piano["banner_fatto"] = true
		_togli_scritte()
		var b := _scritta("FUORICLASSE", 40, ORO_FUOCHI, 900)
		b.position.y = _centro().y - 30.0
		_pop(b, 0.35)
		_scritte.append(b)
		_scossa = 1.0
		_lampo.color.a = 0.5
		_vibra(60)
	# battito delle scritte del fuoriclasse e valutazione che sale
	for l: Control in _scritte:
		if r == "fuoriclasse":
			l.scale = Vector2.ONE * (1.0 + 0.06 * maxf(0.0, sin(_t * 7.5)))
		if l.has_meta("sale"):
			var da: int = l.get_meta("da")
			var u := clampf((_t - float(l.get_meta("t0"))) / (float(_piano.get("durata", 1.0)) * 0.8), 0.0, 1.0)
			(l as Label).text = str(roundi(lerpf(da, int(l.get_meta("sale")), u)))
	# fuochi d'artificio del fuoriclasse
	if r == "fuoriclasse":
		_fuochi_t -= dt
		if _fuochi_t <= 0.0:
			_fuochi_t = 0.28 if _t < float(_piano.atterra) else 0.6
			var at := Vector2(_rng.randf_range(0.15, 0.85) * size.x, _rng.randf_range(0.12, 0.55) * size.y)
			_scoppio(at, ORO_FUOCHI if _rng.randf() < 0.5 else LUCE.fuoriclasse, 34, 260.0)
	# la carta
	if _t >= float(_piano.carta):
		if _carta == null:
			_togli_scritte()
			_carta = MenuCartaFut.nuova(p, _ovr[_i], r, colori, k1, LARGHEZZA_CARTA)
			_carta.z_index = 2
			add_child(_carta)
		var u := clampf((_t - float(_piano.carta)) / float(_piano.entra), 0.0, 1.0)
		_trasforma_carta(u)
		if u >= 1.0 and not _atterrata:
			_atterra(r)
		if _atterrata:
			var dopo := _t - float(_piano.atterra)
			if r != "bronzo":
				_carta.lucido = fmod(dopo * 0.7, 2.2) - 0.3
			if r == "oro" or r == "fuoriclasse":
				_carta.alone = 0.6 + 0.4 * sin(dopo * 3.0)
			if dopo > 0.6 and not _hint.visible:
				_hint.text = "Tocca per continuare" if _i < giocatori.size() - 1 else "Tocca per finire"
				_hint.visible = true


func _trasforma_carta(u: float) -> void:
	var c := _centro() + Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * 10.0 * _scossa
	_carta.position = c - _carta.size / 2.0
	if _piano.cade:
		var e := _esce_indietro(u)
		var s := lerpf(2.2, 1.0, e)
		var giri: float = _piano.giri
		var sx := absf(cos((1.0 - u) * PI * giri)) if giri > 0.0 else 1.0
		_carta.scale = Vector2(s * maxf(sx, 0.02), s)
		_carta.modulate.a = clampf(u * 3.0, 0.0, 1.0)
	else:
		var e2 := 1.0 - pow(1.0 - u, 3.0)
		_carta.scale = Vector2(maxf(absf(sin(e2 * PI * 0.5)), 0.02), lerpf(0.7, 1.0, e2))
		_carta.modulate.a = clampf(u * 4.0, 0.0, 1.0)


static func _esce_indietro(u: float) -> float:
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(u - 1.0, 3.0) + c1 * pow(u - 1.0, 2.0)


func _atterra(r: String) -> void:
	_atterrata = true
	_t = maxf(_t, float(_piano.atterra))
	_trasforma_carta(1.0)
	_carta.scale = Vector2.ONE
	_carta.modulate.a = 1.0
	var col: Color = LUCE[r]
	match r:
		"bronzo":
			_scoppio(_centro(), col, 22, 220.0)
			_vibra(10)
		"argento":
			_scoppio(_centro(), col, 45, 300.0)
			_onde.append({"t": 0.0, "c": col})
			_vibra(20)
		"oro":
			_lampo.color.a = 0.7
			_scoppio(_centro(), col, 120, 560.0)
			_onde.append({"t": 0.0, "c": col})
			_onde.append({"t": -0.15, "c": Color.WHITE})
			_scossa = 0.5
			_vibra(50)
		_:
			_lampo.color.a = 1.0
			_scoppio(_centro(), ORO_FUOCHI, 160, 700.0)
			_scoppio(_centro(), col, 120, 480.0)
			for k in 3:
				_onde.append({"t": -0.12 * k, "c": ORO_FUOCHI if k % 2 == 0 else col})
			_scossa = 1.0
			_vibra(120)
	_testo_sotto = _scritta("%s · %d / %d" % [Lingua.t(str(Pk.NOMI_RARITA[r])).to_upper(), _i + 1, giocatori.size()], 14, col.lerp(Color.WHITE, 0.3), T.PESO_NERO)
	_testo_sotto.position.y = _centro().y + LARGHEZZA_CARTA * MenuCartaFut.H / MenuCartaFut.W / 2.0 + 14.0


func _prossimo() -> void:
	if _i < giocatori.size() - 1:
		_i += 1
		_inizia_rivela()
	else:
		_vai_alla_fine()


# ---------------------------------------------------------------- scritte
func _scritta(t: String, dim: float, col: Color, peso: int) -> Label:
	var l := U.testo(t, dim, col, peso, HORIZONTAL_ALIGNMENT_CENTER)
	l.size = Vector2(size.x if size.x > 0.0 else 390.0, dim * 1.6)
	l.position = Vector2(0, size.y * 0.82 if size.y > 0.0 else 690.0)
	l.pivot_offset = l.size / 2.0
	l.z_index = 3
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("outline_size", int(dim / 5.0))
	add_child(l)
	return l


func _pop(l: Control, durata: float) -> void:
	l.scale = Vector2.ONE * 0.3
	l.modulate.a = 0.0
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "scale", Vector2.ONE, durata).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 1.0, durata * 0.6)


func _mostra_indizio(k: int, p: Dictionary, r: String) -> void:
	var c := _centro()
	var col: Color = LUCE[r].lerp(Color.WHITE, 0.35)
	match k:
		0:
			# nazionalità (Luis 2026-12-04: "invece che dire Europa dell'est dagli una nazionalità") con la bandierina
			var naz := Pk.nazione(p)
			var t1 := _scritta("ARRIVA DA", 13, T.DIM, T.PESO_NERO)
			t1.position.y = c.y - 150.0
			var t2 := _scritta(Lingua.t(naz), 26, col, 900)
			t2.position.y = c.y - 128.0
			t2.name = "TestoNazione"
			_pop(t2, 0.4)
			var b := MenuBandiera.nodo(naz, BANDIERA_W, BANDIERA_W * 2.0 / 3.0)
			b.position = Vector2(c.x - BANDIERA_W / 2.0, c.y - 84.0)
			b.pivot_offset = b.size / 2.0
			b.z_index = 3
			add_child(b)
			_pop(b, 0.45)
			_scritte.append_array([t1, t2, b])
		1:
			var t3 := _scritta(D.ruolo_nome(D.ruolo_di(p)).to_upper(), 30, col, 900)
			t3.position.y = c.y - 40.0
			_pop(t3, 0.4)
			_scritte.append(t3)
		2:
			var o: int = _ovr[_i]
			var t4 := _scritta(str(o - 8), 72, col, 900)
			t4.position.y = c.y + 50.0
			t4.set_meta("sale", o)
			t4.set_meta("da", o - 8)
			t4.set_meta("t0", _t)
			_pop(t4, 0.45)
			_scritte.append(t4)
	_onde.append({"t": 0.0, "c": Color(col, 0.6)})


func _togli_scritte() -> void:
	for l: Control in _scritte:
		if is_instance_valid(l):
			l.queue_free()
	_scritte.clear()


# ---------------------------------------------------------------- effetti
func _centro() -> Vector2:
	var s := size if size.x > 0.0 else Vector2(390, 844)
	return Vector2(s.x / 2.0, s.y * 0.45)


func _vibra(ms: int) -> void:
	if vibra and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)


func _scoppio(at: Vector2, col: Color, n: int, forza: float) -> void:
	for k in n:
		if _scintille.size() >= MAX_SCINTILLE:
			_scintille.pop_front()
		var a := _rng.randf() * TAU
		var v := Vector2(cos(a), sin(a)) * forza * _rng.randf_range(0.25, 1.0)
		_scintille.append({"p": at, "v": v, "t": 0.0, "vita": _rng.randf_range(0.6, 1.5),
			"c": col.lerp(Color.WHITE, _rng.randf() * 0.4), "r": _rng.randf_range(1.5, 4.0), "g": 380.0})


func _aggiorna_scintille(dt: float) -> void:
	var tenute: Array = []
	for s: Dictionary in _scintille:
		s.t += dt
		if s.t >= s.vita:
			continue
		s.v = s.v * (1.0 - 1.6 * dt) + Vector2(0, s.g * dt)
		s.p += s.v * dt
		tenute.append(s)
	_scintille = tenute
	for o: Dictionary in _onde:
		o.t += dt
	_onde = _onde.filter(func(o: Dictionary) -> bool: return o.t < 1.0)


# ---------------------------------------------------------------- disegno
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), FONDO)
	var c := _centro()
	# luce colorata al centro (cerchi sovrapposti sempre più grandi e trasparenti)
	if _tinta.a > 0.0:
		for k in 8:
			draw_circle(c, size.x * (0.15 + k * 0.12), Color(_tinta, _tinta.a * 0.14))
	# raggi che girano
	if _raggi > 0.01:
		var n := 16
		var lungo := size.length()
		for k in n:
			var a := _raggi_giro + TAU * k / n
			var w := 0.07 if k % 2 == 0 else 0.04
			var pts := PackedVector2Array([c, c + Vector2(cos(a - w), sin(a - w)) * lungo, c + Vector2(cos(a + w), sin(a + w)) * lungo])
			draw_colored_polygon(pts, Color(_raggi_col, _raggi * (0.16 if k % 2 == 0 else 0.09)))
	# onde d'urto
	for o: Dictionary in _onde:
		if o.t > 0.0:
			draw_arc(c, 40.0 + o.t * size.x * 0.9, 0, TAU, 64, Color(o.c, (1.0 - o.t) * 0.8), 6.0 * (1.0 - o.t) + 1.0, true)
	# pacchetto
	if _fase == "pacchetto" or _fase == "apertura":
		var scuoti := 0.0
		var u := 0.0
		if _fase == "apertura":
			u = clampf(_t / float(SCUOTI[_migliore()]), 0.0, 1.0)
			scuoti = u * u * 14.0
		var off := Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * scuoti
		off.y += sin(_t * 2.2) * 6.0 if _fase == "pacchetto" else 0.0
		var r := Rect2(c - Vector2(85, 120) + off, Vector2(170, 240))
		var bagliore: Color = LUCE[_migliore()]
		for k in 5:
			draw_rect(r.grow(6.0 + k * 7.0), Color(bagliore, (0.10 + 0.25 * u) * (1.0 - k / 5.0)), false, 6.0)
		disegna_pacchetto(self, r, tipo, fmod(_t * 0.45, 1.6) - 0.3)
	# scintille
	for s: Dictionary in _scintille:
		var a: float = 1.0 - float(s.t) / float(s.vita)
		draw_circle(s.p, s.r * (0.5 + 0.5 * a), Color(s.c, a))


## disegno di un pacchetto nel rettangolo r (anche nella schermata Pacchetti): sfumatura del tipo, righe
## diagonali, nome grande, riflesso a `lucido` (fuori da −0,3..1,3 = nessuno)
static func disegna_pacchetto(ci: CanvasItem, r: Rect2, tipo_p: String, lucido := -9.0) -> void:
	var col: Array = PACCHETTO.get(tipo_p, PACCHETTO.bronzo)
	var pts := PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)])
	ci.draw_polygon(pts, PackedColorArray([col[0], col[0], col[1], col[1]]))
	var k := r.size.x / 170.0
	for i in 7: # righe diagonali
		var x := r.position.x + (i * 0.22 - 0.4) * r.size.x
		var banda := PackedVector2Array([Vector2(x, r.end.y), Vector2(x + 14 * k, r.end.y), Vector2(x + 14 * k + r.size.x * 0.6, r.position.y), Vector2(x + r.size.x * 0.6, r.position.y)])
		for pz: PackedVector2Array in Geometry2D.intersect_polygons(banda, pts):
			ci.draw_colored_polygon(pz, Color(1, 1, 1, 0.06))
	ci.draw_rect(r, Color(col[2], 0.55), false, 2.0 * k)
	ci.draw_rect(r.grow(-7.0 * k), Color(col[2], 0.2), false, 1.0 * k)
	var f := T.font(900)
	var fs := T.font(T.PESO_FORTE)
	var t1 := "CURVE"
	var d1 := int(11 * k)
	ci.draw_string(fs, Vector2(r.position.x + (r.size.x - fs.get_string_size(t1, HORIZONTAL_ALIGNMENT_LEFT, -1, d1).x) / 2.0, r.position.y + 28 * k), t1, HORIZONTAL_ALIGNMENT_LEFT, -1, d1, Color(col[2], 0.8))
	var nome := Lingua.t(str(Pk.TIPI.get(tipo_p, {}).get("nome", ""))).to_upper()
	var d2 := int(30 * k)
	while d2 > 10 and f.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, d2).x > r.size.x * 0.86:
		d2 -= 1
	ci.draw_string(f, Vector2(r.position.x + (r.size.x - f.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, d2).x) / 2.0, r.get_center().y + d2 * 0.35), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, d2, col[2])
	var n := (Pk.TIPI.get(tipo_p, {}).get("giocatori", []) as Array).size()
	var t3 := Lingua.t("%d GIOCATORI") % n
	var d3 := int(11 * k)
	ci.draw_string(fs, Vector2(r.position.x + (r.size.x - fs.get_string_size(t3, HORIZONTAL_ALIGNMENT_LEFT, -1, d3).x) / 2.0, r.end.y - 18 * k), t3, HORIZONTAL_ALIGNMENT_LEFT, -1, d3, Color(col[2], 0.8))
	if lucido >= -0.3 and lucido <= 1.3:
		var cx := r.position.x + lerpf(-0.3, 1.3, lucido) * r.size.x
		var b := PackedVector2Array([Vector2(cx, r.position.y), Vector2(cx + 26 * k, r.position.y), Vector2(cx - 30 * k, r.end.y), Vector2(cx - 56 * k, r.end.y)])
		for pz2: PackedVector2Array in Geometry2D.intersect_polygons(b, pts):
			ci.draw_colored_polygon(pz2, Color(1, 1, 1, 0.3))
