# Sfocatura dell'allenamento guidato (Luis 2026-12-04: "anche in questi tutorial metterei il focus su quello che
# bisogna fare sfocando leggermente il resto"): come il velo della guida dei menu (shaders/velo_guida.gdshader) ma più
# leggera, il campo intorno appena sfocato, meno colorato e più scuro, tranne un rettangolo ad angoli smussati intorno
# a chi fa la prova, al compagno, all'avversario o alla porta (allenamento.punti_foco()) e alla linea guida. Non
# prende tocchi (i gesti passano). Sta nello strato dei nomi, sopra di loro (z_index): riquadro della lezione, linea
# guida e tasti (strati 5 e 6) restano nitidi. Il rettangolo insegue i punti piano (SEGUI) e il velo si spegne da solo
# quando non c'è niente da guardare (scheda, "Bravo!", "Riprova").
extends ColorRect

# load e non preload: una costante dello script terrebbe vivo lo shader fino alla chiusura del motore (sul Mac
# della build "DummyShader leaked at exit", 0.1.15)
const SHADER_PERCORSO := "res://shaders/velo_guida.gdshader"
const SFOCA := 0.9          # più leggera dei menu (1,1)
const GRIGIO := 0.3
const LUCE := 0.72
const RAGGIO := 26.0
const MARGINE := 34.0       # px intorno ai punti
const MIN_LATO := 140.0     # il rettangolo non è mai più piccolo di così
const SEGUI := 9.0          # 1/s: quanto in fretta il rettangolo insegue i punti
const ACCENDI := 3.0        # 1/s: dissolvenza del velo

var vista = null            # vista.gd (world_to_screen)
var allenamento = null      # allenamento.gd (punti_foco, guida)
var guida: Control = null   # guida_allenamento.gd (punti della linea sullo schermo)
var buco := Rect2()         # rettangolo nitido di adesso
var forza := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 10
	var mat := ShaderMaterial.new()
	mat.shader = load(SHADER_PERCORSO)
	mat.set_shader_parameter("sfoca", SFOCA)
	mat.set_shader_parameter("grigio", GRIGIO)
	mat.set_shader_parameter("luce", LUCE)
	mat.set_shader_parameter("raggio", RAGGIO)
	material = mat
	_applica()


func _process(dt: float) -> void:
	var meta := rettangolo()
	var accesa := meta.size.x > 0.0
	if accesa:
		buco = meta if buco.size.x <= 0.0 or forza <= 0.01 else _verso(buco, meta, 1.0 - exp(-SEGUI * dt))
	forza = move_toward(forza, 1.0 if accesa else 0.0, ACCENDI * dt)
	visible = forza > 0.0
	_applica()


static func _verso(a: Rect2, b: Rect2, k: float) -> Rect2:
	return Rect2(a.position.lerp(b.position, k), a.size.lerp(b.size, k))


## rettangolo dello schermo da tenere nitido (vuoto = niente sfocatura)
func rettangolo() -> Rect2:
	if vista == null or allenamento == null:
		return Rect2()
	var pts: PackedVector2Array = []
	for w: Vector3 in allenamento.punti_foco():
		var s: Vector3 = vista.world_to_screen(w.x, w.y, w.z)
		if s.z >= 0.5:
			pts.append(Vector2(s.x, s.y))
	if pts.is_empty():
		return Rect2()
	if guida != null:
		pts.append_array(guida.punti_schermo())
	return contorno(pts, get_viewport_rect())


## rettangolo che contiene i punti, con MARGINE e almeno MIN_LATO per lato, dentro lo schermo
static func contorno(pts: PackedVector2Array, schermo: Rect2) -> Rect2:
	var r := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		r = r.expand(p)
	r = r.grow(MARGINE)
	var c := r.get_center()
	r.size = r.size.max(Vector2(MIN_LATO, MIN_LATO))
	r.position = c - r.size / 2.0
	return r.intersection(schermo)


func _applica() -> void:
	var mat := material as ShaderMaterial
	mat.set_shader_parameter("dim", get_viewport_rect().size)
	mat.set_shader_parameter("forza", forza)
	mat.set_shader_parameter("ha_buco", 1.0 if buco.size.x > 0.0 else 0.0)
	mat.set_shader_parameter("buco", Vector4(buco.position.x, buco.position.y, buco.size.x, buco.size.y))
