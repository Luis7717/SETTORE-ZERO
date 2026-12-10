# Telecamera della partita (porting della parte telecamera di View.update in src/render.js): dietro l'azione, vicino
# alla porta avversaria scende e si avvicina, senza palla più alta e larga, nel duello più bassa; visuali calcolate
# (camfit.gd) per il rallenty largo, il calcio d'angolo e la parata; visuale girata dalla persona (user_yaw).
# Lavora nello spazio "orientato" (la squadra umana attacca verso +y): Godot = (x, h, −y). Tutto col tempo vero,
# tranne il duello (come nel web).
extends Camera3D

const Coord := preload("res://scripts/coord.gd")
const CF := preload("camfit.gd")
const CU := preload("camuser.gd")

const HL := Coord.HL
const POSE_K := 5.0            # visuali calcolate: quanto in fretta inseguono l'inquadratura giusta (1/s)
const POSE_K_DRAG := 14.0      # ... mentre il dito gira la visuale
const WIDE_IN := 4.0           # rallenty largo: velocità di entrata e uscita (1/s)
const WIDE_FERMA_K := 0.95     # visuale larga già entrata almeno così: mentre si disegna non si muove più
const CAM_BACK := 16.0         # distanza dietro il pallone (m), schermo verticale
const CAM_H := 10.5            # altezza (m)
const NEAR_X0 := 4.0           # vicino alla porta: da |x| > 4 m la telecamera si avvicina meno...
const NEAR_XW := 8.0           # ... da 12 m per niente
const DEF_BACK := 6.0          # senza palla: più indietro,
const DEF_UP := 6.0            # più alta,
const DEF_LOOK := 12.0         # e guarda verso la propria porta (m)
const CAM_SNAP := 12.0         # oltre questo salto del pallone (m) la telecamera va subito lì
const SCENA_FUORI_X := 5.0     # scena della ripresa: la telecamera segue il pallone al più fin qui fuori dalla linea
const SCENA_FUORI_Y := 5.5     # laterale e da quella di porta (m, i cartelloni: oltre il pallone è tra il pubblico)
const DUEL_LOW := 0.3          # quanto si abbassa nel duello (0 = niente, 1 = a terra)
const DUEL_BACK := 0.12        # nel duello si allontana di questa frazione della distanza normale
const FOLLOW_K := 4.5          # 1/s: quanto in fretta insegue il pallone
const ZOOM_K := 7.0            # 1/s: zoom (più larga senza palla e mentre si disegna)
const MIN_Y := -HL - 15.5      # la telecamera non va oltre questo punto dietro la propria porta
const CORNER_IN := 2.5         # 1/s: entrata nella visuale dell'angolo (senza stacco: si vede il battitore arrivare)
const THROW_IN := 2.5          # 1/s: entrata nella visuale della nostra rimessa laterale, quando il battitore è sulla linea
const THROW_OUT := 1.5         # 1/s: uscita dopo il lancio
const DRIB_IN := 3.0           # 1/s: entrata nella visuale del dribbling (girata di ~45°, dribbling_regia.gd) ...
const DRIB_OUT := 1.6          # ... e ritorno alla visuale normale, senza scatti
const DRIB_POSE_K := 4.0       # 1/s: quanto in fretta la visuale del dribbling insegue portatore e difensore
const POSA_MIN_M := 0.01       # posa valida: punto guardato ad almeno tanti metri in orizzontale dalla telecamera
const FOV_VALIDO := Vector2(1.0, 170.0)   # ... e campo visivo (gradi) dentro questo intervallo
const SCHERMO_FUORI := Vector2(390, 844)  # schermo supposto fuori dall'albero (test)

var base_fov := 70.0
var cx := 0.0
var cy := -20.0
var _near := 0.0
var _zoom := 0.0
var _duel_k := 0.0
var _def_w := 0.0
var _wide_k := 0.0
var _wide_p: Variant = null     # {pos, look, fov} inseguita
var _goal_keep := false         # visuale larga: tiene la porta avversaria a schermo (scelta con isteresi, ferma mentre si disegna)
var _corn_k := 0.0
var _corner_p: Variant = null
var _throw_k := 0.0
var _throw_p: Variant = null
var _gk_k := 0.0
var _drib_k := 0.0
var _drib_p: Variant = null
var _save_p: Variant = null


func _ready() -> void:
	keep_aspect = Camera3D.KEEP_HEIGHT
	near = 0.5
	far = 600.0
	fov = base_fov


## nuova partita: la telecamera parte sul pallone
func reset(x: float, y: float) -> void:
	cx = x
	cy = y
	_near = 0.0
	_scarta_inseguite()


## grandezza dello schermo (fuori dall'albero, nei test: quella dell'iPhone in verticale)
func _schermo() -> Vector2:
	return get_viewport().get_visible_rect().size if is_inside_tree() else SCHERMO_FUORI


func _aspect() -> float:
	var r := _schermo()
	return r.x / maxf(1.0, r.y)


## a ogni fotogramma dopo il passo del motore. dt = tempo di gioco, rdt = tempo vero (s); zoom_t = zoom voluto dal
## gioco (setZoom del web), < 0 = calcolato qui con le stesse regole di src/main.js
## drib = visuale del dribbling della persona {p, o, yaw} (dribbling_regia.gd → camera()), {} = nessuna
func aggiorna(m: Object, me: int, dt: float, rdt: float, drawing: bool, cam_drag: bool, user_yaw: float, zoom_t: float = -1.0, drib: Dictionary = {}) -> void:
	var b: Object = m.ball
	var size := _schermo()
	var port := size.x < size.y
	base_fov = 70.0 if port else 42.0   # le visuali calcolate lo allargano solo quando serve
	var restart_on: bool = m.phase == "restart" and m.restart != null
	var mine_ball: bool = b.owner != null and b.owner.team == me
	var my_restart: bool = restart_on and m.restart.team == me
	if zoom_t < 0.0:
		zoom_t = 1.0 if (drawing or my_restart or not mine_ball) else (0.5 if m.phase == "restart" else 0.4)
	_zoom += (zoom_t - _zoom) * minf(1.0, rdt * ZOOM_K)
	var duel: bool = m.duelFor(me)
	_duel_k += ((1.0 if duel else 0.0) - _duel_k) * minf(1.0, dt * 5.0)
	var dir := -1.0 if me == 1 else 1.0
	var fx: float = b.x
	var fy: float = b.y
	if restart_on and m.restart.scena == "": # scena della ripresa (sim/riprese.gd): si segue il pallone, senza stacchi
		fx = m.restart.x
		fy = m.restart.y
	var scena: bool = restart_on and m.restart.scena != ""
	if scena: # il pallone uscito sul fondo vola fino al pubblico: la telecamera si ferma ai cartelloni (SCENA_FUORI_*)
		fx = clampf(fx, -Coord.HW - SCENA_FUORI_X, Coord.HW + SCENA_FUORI_X)
		fy = clampf(fy, -HL - SCENA_FUORI_Y, HL + SCENA_FUORI_Y)
	# sicurezza ("tutto nero" al 49', Luis 2026-11-24): un pallone NaN entrava in cx/cy inseguiti e ci restava per sempre
	if not (is_finite(fx) and is_finite(fy)):
		fx = cx
		fy = cy
	if not (is_finite(cx) and is_finite(cy) and is_finite(_near) and is_finite(_zoom) and is_finite(_duel_k) and is_finite(_def_w)):
		_ripristina(fx, fy)
	if not is_finite(user_yaw):
		user_yaw = 0.0
	var k := minf(1.0, rdt * FOLLOW_K)
	if Vector2(fx - cx, fy - cy).length() > CAM_SNAP and not scena: # nella scena niente stacchi (pallone nuovo)
		cx = fx
		cy = fy
		_near = 0.0
	else:
		cx += (fx - cx) * k
		cy += (fy - cy) * k
	# vicino alla porta avversaria scende e si avvicina, ma solo col pallone verso il centro
	var mine: bool = mine_ball and m.phase != "goal"
	var wide := clampf(1.0 - (absf(cx) - NEAR_X0) / NEAR_XW, 0.0, 1.0)
	var near_t := clampf((cy * dir - 14.0) / 18.0, 0.0, 1.0) * wide if mine else 0.0
	_near += (near_t - _near) * minf(1.0, rdt * 3.0)
	var a := _near
	var z := _zoom * (1.0 - 0.75 * a)
	var back := ((CAM_BACK if port else 26.0) + z * 6.0) * (1.0 - 0.3 * a)
	var hgt := ((CAM_H if port else 13.0) + z * 5.0) * (1.0 - 0.4 * a)
	var ahead := 9.0 + z * 4.0 + a * 9.0
	# senza palla: più alta e più indietro, guarda verso la propria porta dove stanno i difensori
	var def_t := 1.0 if (not mine and m.phase == "play") else 0.0
	_def_w += (def_t - _def_w) * minf(1.0, rdt * 2.5)
	var dw := _def_w
	var cam_y := cy * dir - back - DEF_BACK * dw
	var hh := hgt + DEF_UP * dw
	var look_y := cy * dir + ahead - DEF_LOOK * dw
	if cam_y < MIN_Y:
		hh += minf(6.0, (MIN_Y - cam_y) * 0.35)
		cam_y = MIN_Y
	# duello: più bassa e più avanti
	var du := _duel_k
	hh *= 1.0 - DUEL_LOW * du
	cam_y += back * (0.3 - DUEL_BACK) * du
	look_y += 8.0 * du
	var px := cx * dir * (0.82 - 0.3 * a)
	var py := cam_y
	var lx := cx * dir * (0.9 - 0.45 * a)
	var ly := look_y
	# la visuale gira intorno al portatore dell'angolo scelto dalla persona
	if absf(user_yaw) > 1e-3:
		var ox := cx * dir
		var oy := cy * dir
		var cs := cos(user_yaw)
		var sn := sin(user_yaw)
		var p2 := Vector2(ox + (px - ox) * cs + (py - oy) * sn, oy - (px - ox) * sn + (py - oy) * cs)
		var l2 := Vector2(ox + (lx - ox) * cs + (ly - oy) * sn, oy - (lx - ox) * sn + (ly - oy) * cs)
		px = p2.x
		py = p2.y
		lx = l2.x
		ly = l2.y
	var pose := {"pos": Vector3(px, hh, py), "look": Vector3(lx, 0, ly), "fov": base_fov}
	var normale := pose
	var pk := minf(1.0, rdt * POSE_K)
	var pk_drag := minf(1.0, rdt * POSE_K_DRAG) if cam_drag else pk
	var wk := _wide_step(m, me, mine, duel, rdt, pk_drag, drawing, user_yaw)
	if wk > 1e-3:
		pose = _mix(pose, _wide_p, wk)
	var dk := _drib_step(drib, dir, rdt)
	if dk > 1e-3:
		pose = _mix(pose, _drib_p, dk)
	var ck := _corner_step(m, dir, rdt, pk_drag, user_yaw)
	if ck > 1e-3:
		pose = _mix(pose, _corner_p, ck)
	var tk := _throw_step(m, me, dir, rdt, pk_drag, user_yaw)
	if tk > 1e-3:
		pose = _mix(pose, _throw_p, tk)
	var gk := _save_step(m, me, dir, rdt, pk)
	if gk > 1e-3:
		pose = _mix(pose, _save_p, gk)
	if not posa_valida(pose): # visuale calcolata andata storta: si buttano gli stati inseguiti, resta la normale
		_scarta_inseguite()
		pose = normale if posa_valida(normale) else _posa_sicura(dir)
	var pos: Vector3 = pose.pos
	var look: Vector3 = pose.look
	look_at_from_position(Vector3(pos.x, pos.y, -pos.z), Vector3(look.x, look.y, -look.z), Vector3.UP)
	if absf(fov - float(pose.fov)) > 0.01:
		fov = pose.fov


## posa {pos, look, fov} disegnabile: tutto finito, punto guardato non sopra né sotto la telecamera (look_at con la
## direzione parallela a UP non gira), campo visivo sensato. Una posa NaN darebbe lo schermo tutto nero.
static func posa_valida(pose: Dictionary) -> bool:
	var pos: Vector3 = pose.pos
	var look: Vector3 = pose.look
	var f: float = pose.fov
	if not (pos.is_finite() and look.is_finite() and is_finite(f)):
		return false
	return Vector2(look.x - pos.x, look.z - pos.z).length() >= POSA_MIN_M and f >= FOV_VALIDO.x and f <= FOV_VALIDO.y


## via le visuali calcolate inseguite: ripartono da zero (la prima volta ci vanno subito)
func _scarta_inseguite() -> void:
	_wide_k = 0.0
	_wide_p = null
	_corn_k = 0.0
	_corner_p = null
	_throw_k = 0.0
	_throw_p = null
	_gk_k = 0.0
	_save_p = null
	_drib_k = 0.0
	_drib_p = null


## stati inseguiti non finiti: si riparte dal punto (x, y) (o dal centro del campo) come a inizio partita
func _ripristina(x: float, y: float) -> void:
	if not (is_finite(x) and is_finite(y)):
		x = 0.0
		y = 0.0
	reset(x, y)
	_zoom = 0.0
	_duel_k = 0.0
	_def_w = 0.0


## ultima risorsa: dietro il punto seguito, alla distanza e altezza normali
func _posa_sicura(dir: float) -> Dictionary:
	if not (is_finite(cx) and is_finite(cy)):
		_ripristina(0.0, 0.0)
	return {"pos": Vector3(cx * dir, CAM_H, cy * dir - CAM_BACK), "look": Vector3(cx * dir, 0.0, cy * dir + 9.0), "fov": base_fov}


# rallenty in attacco (duello, fuga, area di tiro, disegno col pallone, colpo di testa): visuale larga coi compagni davanti e di fianco
func _wide_step(m: Object, me: int, mine: bool, duel: bool, rdt: float, pk: float, drawing: bool, user_yaw: float) -> float:
	var c: Object = m.ball.owner
	# area di tiro: anche nel duello (prima "not duel": col difensore che entrava e usciva dai 7 m la porta entrava e
	# usciva dall'inquadratura e lo zoom andava avanti e indietro, Luis 2026-12-10)
	var zone: bool = m.inZone(me)
	var flee: bool = m.fleeFor(me)
	var on: bool = mine and c != null and m.phase == "play" and (duel or zone or flee or drawing)
	# colpo di testa controllato: visuale vicina come nel tiro, solo chi colpisce e la porta (Luis 2026-11-23: i
	# compagni lontani, come chi ha crossato, allargherebbero troppo l'inquadratura)
	var testa: bool = m.headFor(me)
	if testa:
		c = m.headWin.p
		zone = true
		on = true
	_wide_k += ((1.0 if on else 0.0) - _wide_k) * minf(1.0, rdt * WIDE_IN)
	if _wide_k < 1e-3 and not on:
		_wide_k = 0.0
		_wide_p = null
		return 0.0
	if on:
		var dir := -1.0 if me == 1 else 1.0
		var mates: Array = []
		for p: Object in m.players:
			if not testa and p.team == me and not p.off and p != c and p.pos != "P":
				mates.append(Vector2(p.x * dir, p.y * dir))
		# mentre il dito disegna l'inquadratura resta ferma: la linea si legge con la telecamera vera e, se questa si
		# muove sotto il dito, il calcio va dove non si voleva (Luis 2026-12-10, "ha disegnato una linea a caso")
		if drawing and not testa and _wide_p != null and _wide_k > WIDE_FERMA_K:
			return _wide_k
		if not drawing:
			_goal_keep = CU.keep_goal_isteresi(_goal_keep, zone, user_yaw)
		var v := CF.head_view(Vector2(c.x * dir, c.y * dir), user_yaw, base_fov) if testa else CF.wide_view(Vector2(c.x * dir, c.y * dir), user_yaw, mates, _goal_keep, _aspect(), base_fov)
		_wide_p = _smooth(_wide_p, v, pk)
	return _wide_k if _wide_p != null else 0.0


# dribbling della persona: girata di ~45° intorno al portatore dal lato del dribbling, entra e poi torna piano
func _drib_step(drib: Dictionary, dir: float, rdt: float) -> float:
	var on := not drib.is_empty()
	_drib_k += ((1.0 if on else 0.0) - _drib_k) * minf(1.0, rdt * (DRIB_IN if on else DRIB_OUT))
	if _drib_k < 1e-3 and not on:
		_drib_k = 0.0
		_drib_p = null
		return 0.0
	if on:
		var p: Object = drib.p
		var o: Object = drib.o
		var v := CF.dribble_view(Vector2(p.x * dir, p.y * dir), Vector2(o.x * dir, o.y * dir), float(drib.yaw), _aspect(), base_fov)
		_drib_p = _smooth(_drib_p, v, minf(1.0, rdt * DRIB_POSE_K))
	return _drib_k if _drib_p != null else 0.0


# calcio d'angolo (di chiunque): alle spalle del battitore, verso l'area; dopo il calcio torna piano alla normale
func _corner_step(m: Object, dir: float, rdt: float, pk: float, user_yaw: float) -> float:
	var r: Object = m.restart
	var on: bool = m.phase == "restart" and r != null and r.type == "corner" and r.sulPosto()
	_corn_k += ((1.0 if on else 0.0) - _corn_k) * minf(1.0, rdt * (CORNER_IN if on else 1.5))
	if _corn_k < 1e-3 and not on:
		_corn_k = 0.0
		_corner_p = null
		return 0.0
	if on:
		_corner_p = _smooth(_corner_p, CF.corner_view(Vector2(r.x * dir, r.y * dir), user_yaw, _aspect(), base_fov), pk)
	return _corn_k if _corner_p != null else 0.0


## rimessa laterale della squadra della persona col battitore arrivato sulla linea (sim/riprese.gd: entra piano)
static func rimessa_nostra(m: Object, me: int) -> bool:
	var r: Object = m.restart
	return m.phase == "restart" and r != null and r.type == "throw" and r.team == me and r.sulPosto()


# rimessa laterale nostra: alle spalle del battitore, verso il campo; dopo il lancio torna piano alla normale
func _throw_step(m: Object, me: int, dir: float, rdt: float, pk: float, user_yaw: float) -> float:
	var on := rimessa_nostra(m, me)
	_throw_k += ((1.0 if on else 0.0) - _throw_k) * minf(1.0, rdt * (THROW_IN if on else THROW_OUT))
	if _throw_k < 1e-3 and not on:
		_throw_k = 0.0
		_throw_p = null
		return 0.0
	if on:
		var tk: Object = m.restart.taker # alle spalle del battitore (aspetta 1-2 passi oltre la linea, sim/riprese.gd)
		_throw_p = _smooth(_throw_p, CF.throw_view(Vector2(tk.x * dir, tk.y * dir), user_yaw, _aspect(), base_fov), pk)
	return _throw_k if _throw_p != null else 0.0


## la visuale della parata resta: mentre si può parare (diveWin, come il web) e poi finché il nostro portiere è in
## tuffo col tiro ancora in volo (2026-11-21: prima, alzato il dito, la telecamera se ne andava subito e il tuffo non
## si vedeva, "sembra che non si tuffi")
static func parata_in_vista(m: Object, me: int) -> bool:
	if m.autoGk[me]:
		return false
	if m.diveWin(me):
		return true
	var b: Object = m.ball
	var g: Object = m.gk(me)
	return m.phase == "play" and g.state == "dive" and b.shot != null and b.shot.team != me and b.owner == null


# parata: dietro la propria porta, porta intera + portiere + pallone sempre a schermo
func _save_step(m: Object, me: int, dir: float, rdt: float, pk: float) -> float:
	var on: bool = parata_in_vista(m, me)
	_gk_k += ((1.0 if on else 0.0) - _gk_k) * minf(1.0, rdt * 6.0)
	if _gk_k < 1e-3 and not on:
		_gk_k = 0.0
		_save_p = null
		return 0.0
	if on:
		var b: Object = m.ball
		var g: Object = m.gk(me)
		_save_p = _smooth(_save_p, CF.save_view(Vector3(b.x * dir, b.h, b.y * dir), Vector2(g.x * dir, g.y * dir), _aspect(), base_fov), pk)
	return _gk_k if _save_p != null else 0.0


# insegue l'inquadratura calcolata v; la prima volta ci va subito
static func _smooth(s: Variant, v: Dictionary, k: float) -> Dictionary:
	if s == null:
		return {"pos": v.pos, "look": v.look, "fov": v.fov}
	return {"pos": (s.pos as Vector3).lerp(v.pos, k), "look": (s.look as Vector3).lerp(v.look, k), "fov": lerpf(s.fov, v.fov, k)}


static func _mix(p: Dictionary, q: Dictionary, w: float) -> Dictionary:
	return {"pos": (p.pos as Vector3).lerp(q.pos, w), "look": (p.look as Vector3).lerp(q.look, w), "fov": lerpf(p.fov, q.fov, w)}
