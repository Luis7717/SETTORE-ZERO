# Velo di un passo della guida dei menu (guida.gd): tutto lo schermo sfocato, spento e più scuro tranne il bersaglio
# (shaders/velo_guida.gdshader), cerchiato da un rettangolo giallo ad angoli smussati che respira, e la scritta della
# guida in un riquadro in alto (in basso se il bersaglio sta in alto, Luis 2026-12-04). Si può fare solo la cosa
# spiegata (Luis: "non si può cliccare altrove"): col passo "da toccare" conta solo il tocco dentro il rettangolo
# giallo (finito = "toccato"), col passo da leggere solo "Avanti" (finito = "avanti"); "Salta la guida" = finito
# "salta". Un tocco altrove fa solo saltellare il riquadro della scritta. Il bersaglio si ritrova a ogni fotogramma
# (trova): segue scorrimento e ridisegni.
extends Control

signal finito(come: String)

const T := preload("res://scripts/menu/tema_menu.gd")
const U := preload("res://scripts/menu/ui.gd")

# load e non preload: una costante dello script terrebbe vivo lo shader fino alla chiusura del motore (sul Mac
# della build "DummyShader leaked at exit", 0.1.15)
const SHADER_PERCORSO := "res://shaders/velo_guida.gdshader"
const GIALLO := Color("#ffd93d")
const MARGINE := 6.0           # px tra il bersaglio e il rettangolo giallo
const RAGGIO := 14             # angoli smussati
const SPESSORE := 3.0          # bordo giallo (respira fino a +RESPIRO)
const RESPIRO := 1.5
const RESPIRO_T := 1.1         # s: un respiro
const LARGO_MAX := 520.0
const LATO := 16.0
const DISTANZA := 12.0         # px tra il riquadro della scritta e il bordo dell'area sicura
const ENTRATA := 0.2           # s: dissolvenza all'apertura
const SALTELLO := 0.06         # quanto si ingrandisce il riquadro della scritta al tocco sbagliato

var trova := Callable()        # () -> Control: il bersaglio (null = nessuno: scritta e basta)
var testo := ""
var tocca := false             # vero = bisogna toccare il bersaglio
var sicura := Rect2()          # area sicura (schermata.sicura); vuota = tutto lo schermo
var buco := Rect2()            # rettangolo giallo di adesso (vuoto = niente bersaglio)
var in_basso := false          # dove sta la scritta adesso
var _t := 0.0
var _riquadro: PanelContainer
var _sfocatura: ColorRect
var _bordo: Control
var _saltello: Tween
var _chiuso := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)   # (solo le ancore lascerebbe il velo largo 0: niente tocchi)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 50
	_sfocatura = ColorRect.new()
	_sfocatura.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sfocatura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load(SHADER_PERCORSO)
	mat.set_shader_parameter("raggio", float(RAGGIO))
	_sfocatura.material = mat
	add_child(_sfocatura)
	_bordo = Control.new()
	_bordo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bordo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bordo.draw.connect(_disegna_bordo)
	add_child(_bordo)
	_riquadro = PanelContainer.new()
	var st := T.stile(Color("#0e1830"), 16, GIALLO, 2, Vector4(16, 14, 16, 12))
	st.shadow_color = Color(0, 0, 0, 0.45)
	st.shadow_size = 12
	_riquadro.add_theme_stylebox_override("panel", st)
	_riquadro.mouse_filter = Control.MOUSE_FILTER_STOP
	var v := U.vbox(10)
	var l := U.paragrafo(Lingua.t(testo), 15.5, T.TXT, T.PESO_FORTE)
	v.add_child(l)
	var riga := U.hbox(8)
	var salta := U.bottone("Salta la guida", "BtnFantasma", func() -> void: _chiudi("salta"), 36)
	salta.name = "Salta"
	salta.add_theme_font_size_override("font_size", 13)
	salta.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	salta.custom_minimum_size.x = 130
	riga.add_child(salta)
	riga.add_child(U.riempi())
	if not tocca:
		var avanti := U.bottone("Avanti  ›", "", func() -> void: _chiudi("avanti"), 40)
		avanti.name = "Avanti"
		avanti.custom_minimum_size.x = 120
		riga.add_child(avanti)
	v.add_child(riga)
	_riquadro.add_child(v)
	add_child(_riquadro)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, ENTRATA)
	_aggiorna()


func _process(delta: float) -> void:
	_t += delta
	_aggiorna()
	_bordo.queue_redraw()


## bersaglio di adesso (visibile), o null
func bersaglio() -> Control:
	var b: Variant = trova.call() if trova.is_valid() else null
	if b is Control and is_instance_valid(b) and (b as Control).is_visible_in_tree():
		return b
	return null


func _area() -> Rect2:
	return sicura if sicura.size.x > 0.0 else get_viewport_rect()


func _aggiorna() -> void:
	var b := bersaglio()
	buco = Rect2()
	if b != null:
		buco = b.get_global_rect().grow(MARGINE).intersection(get_viewport_rect().grow(-2.0))
	var a := _area()
	var w := minf(a.size.x - 2.0 * LATO, LARGO_MAX)
	_riquadro.size = Vector2(w, 0)
	_riquadro.reset_size()
	_riquadro.size.x = w
	var h := _riquadro.get_combined_minimum_size().y
	var x := a.position.x + (a.size.x - w) / 2.0
	var sopra := Rect2(x, a.position.y + DISTANZA, w, h)
	var sotto := Rect2(x, a.end.y - DISTANZA - h, w, h)
	in_basso = scegli_in_basso(buco, sopra, sotto, a)
	_riquadro.position = (sotto if in_basso else sopra).position
	_riquadro.pivot_offset = _riquadro.size / 2.0
	var mat := _sfocatura.material as ShaderMaterial
	mat.set_shader_parameter("dim", get_viewport_rect().size)
	mat.set_shader_parameter("ha_buco", 1.0 if buco.size.x > 0.0 else 0.0)
	mat.set_shader_parameter("buco", Vector4(buco.position.x, buco.position.y, buco.size.x, buco.size.y))


## la scritta va in alto, in basso se il bersaglio sta in alto (o se in alto lo coprirebbe di più)
static func scegli_in_basso(b: Rect2, sopra: Rect2, sotto: Rect2, area: Rect2) -> bool:
	if b.size.x <= 0.0:
		return false
	var cop_sopra := b.intersection(sopra).get_area() if b.intersects(sopra) else 0.0
	var cop_sotto := b.intersection(sotto).get_area() if b.intersects(sotto) else 0.0
	if cop_sopra > 0.0 or cop_sotto > 0.0:
		return cop_sotto < cop_sopra
	return b.get_center().y < area.position.y + area.size.y * 0.45


func _disegna_bordo() -> void:
	if buco.size.x <= 0.0:
		return
	var f := 0.5 + 0.5 * sin(_t * TAU / RESPIRO_T)
	var st := StyleBoxFlat.new()
	st.draw_center = false
	st.set_corner_radius_all(RAGGIO)
	st.set_border_width_all(int(round(SPESSORE + RESPIRO * f)))
	st.border_color = Color(GIALLO, lerpf(0.75, 1.0, f))
	st.anti_aliasing = true
	_bordo.draw_style_box(st, buco)


func _gui_input(ev: InputEvent) -> void:
	var su: bool = (ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and not ev.pressed) \
		or (ev is InputEventScreenTouch and not ev.pressed)
	if not su:
		return
	accept_event()
	var pos: Vector2 = ev.position
	if tocca and buco.size.x > 0.0 and buco.has_point(pos):
		_chiudi("toccato")
	else:
		_saltella()   # solo la cosa spiegata: il riquadro della scritta richiama l'attenzione


func _saltella() -> void:
	if _saltello != null and _saltello.is_valid():
		_saltello.kill()
	_riquadro.scale = Vector2.ONE
	_saltello = create_tween()
	_saltello.tween_property(_riquadro, "scale", Vector2.ONE * (1.0 + SALTELLO), 0.08).set_ease(Tween.EASE_OUT)
	_saltello.tween_property(_riquadro, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _chiudi(come: String) -> void:
	if _chiuso:
		return
	_chiuso = true
	finito.emit(come)
	queue_free()
