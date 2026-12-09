# Suoni della partita (porting di src/audio.js): file veri di assets/audio/ agganciati agli eventi del motore.
# Un file che manca non blocca nulla: quel suono si salta (il palo, che non ha un file, è un tono generato qui).
# Pubblico di sottofondo in loop, più forte quando il pallone si avvicina a una porta e subito dopo un gol.
# Ogni tanto un coro (il pubblico sale per qualche secondo); nel derby (`derby = true`, partita contro la rivale in
# carriera) il pubblico è più forte e i cori sono più frequenti e più alti.
# Cori cantati (2026-11-22, `cori.wav`, sintetizzato da tools/genera_cori.gd): un secondo sottofondo in loop, piano
# durante il gioco, più forte vicino alle porte, durante i cori, dopo un'occasione (parata, palo) e dopo un gol.
# Va sul bus principale come gli altri suoni: con l'audio spento nelle impostazioni è muto anche lui.
# Partite diverse (Luis 2026-12-09, "aumenta i tipi di cori e sfondi sonori alle partite così che siano differenti
# da una all'altra"): sei cori (CORI_FILE, generati da tools/genera_cori.gd); scegli(seme) prende per la partita un
# gruppo di CORI_PER_PARTITA (uno in più nel derby), uno stadio più o meno pieno (PIENO), un timbro del pubblico
# (FOLLA_PITCH) e cori più o meno frequenti (OGNI_K). A ogni coro il canto passa al prossimo del gruppo con una
# dissolvenza di CORI_CAMBIO secondi (due lettori).
extends Node

const CARTELLA := "res://assets/audio/"
const CROWD_SAMPLE_GAIN := 3.5   # il file del pubblico è piano: lo si alza (come nel web)
const KICK_SAMPLE_GAIN := 3.0    # la registrazione del calcio è molto piano
const FOLLA_BASE := 0.16         # livello del pubblico durante la partita (web: sfx.crowd(0.16))
const FOLLA_PORTA := 0.14        # in più col pallone vicino a una porta (cresce dagli ultimi 25 m)
const FOLLA_GOL := 0.5           # livello subito dopo un gol ...
const FOLLA_GOL_TIENI := 2.0     # ... tenuto per tanti secondi, poi torna giù
const FOLLA_TAU := 0.4           # costante di tempo del cambio di livello (s), come setTargetAtTime del web
const FOLLA_TAU_GOL := 1.0
const DERBY_FOLLA := 1.3        # derby: pubblico più forte di così
const CORO := 0.08               # coro: livello in più al culmine ...
const CORO_DERBY := 0.14         # ... nel derby
const CORO_DURATA := 3.5         # s
const CORO_OGNI := Vector2(28.0, 45.0)        # s tra un coro e l'altro (a caso nell'intervallo)
const CORO_OGNI_DERBY := Vector2(9.0, 15.0)
const CORI_BASE := 0.05          # cori durante il gioco (il file è già al massimo: niente guadagno)
const CORI_PORTA := 0.08         # in più col pallone vicino a una porta
const CORI_CORO := 3.0           # i cori seguono il "coro" del pubblico: × il suo livello in più
const CORI_OCCASIONE := 0.2      # dopo una parata o un palo ...
const CORI_OCCASIONE_DURA := 3.0 # ... per tanti secondi (scende piano)
const CORI_GOL := 0.4            # dopo un gol tutto lo stadio canta ...
const CORI_GOL_DURA := 8.0       # ... per tanti secondi
const CORI_TAU := 0.8            # s: i cori salgono e scendono piano
const CORI_FILE := ["cori.wav", "cori_2.wav", "cori_3.wav", "cori_4.wav", "cori_5.wav", "cori_6.wav"]
const CORI_PER_PARTITA := 3
const CORI_CAMBIO := 2.5         # s di dissolvenza da un coro al prossimo
const PIENO := Vector2(0.75, 1.25)       # stadio mezzo vuoto .. pieno: × il livello del pubblico e dei cori
const FOLLA_PITCH := Vector2(0.9, 1.1)   # timbro del pubblico (più cupo o più chiaro)
const OGNI_K := Vector2(0.7, 1.35)       # × il tempo tra un coro e l'altro
const VOCI := 6                  # suoni brevi che possono suonare insieme
const DB_MAX := 12.0

var acceso := true
var derby := false
var _flussi := {}                # id → AudioStream
var _voci: Array[AudioStreamPlayer] = []
var _folla: AudioStreamPlayer
var _folla_liv := 0.0
var _folla_meta := 0.0
var _gol_t := -10.0              # tempo dal gol: > 0 = folla tenuta alta, 0..−3 = sta tornando giù
var _coro_t := 0.0               # tempo che resta del coro in corso
var _prossimo_coro := 12.0       # s al prossimo coro
var _rng := RandomNumberGenerator.new()  # solo per i cori (suoni, non il motore)
var _cori: AudioStreamPlayer
var _cori_liv := 0.0
var _eccitazione := 0.0
var _occasione_t := 0.0          # s che restano dello slancio dopo un'occasione
var _cori_gol_t := 0.0           # s che restano dei cori dopo un gol
var _cori_flussi: Array = []     # i cori caricati (AudioStream), nell'ordine di CORI_FILE
var _gruppo: Array = []          # indici dei cori di questa partita, nell'ordine in cui si cantano
var _gruppo_i := 0
var _cori_b: AudioStreamPlayer   # secondo lettore per la dissolvenza
var _dissolvi := 1.0             # 0 = si sente _cori_b, 1 = _cori (va verso il lettore attivo)
var _attivo_a := true
var _pieno := 1.0
var _ogni_k := 1.0


func _ready() -> void:
	# senza schermo (prove, build su GitHub) niente suoni: non si sentono, e i suoni ancora in corso all'uscita
	# resterebbero in memoria col driver audio finto
	if DisplayServer.get_name() == "headless":
		acceso = false
	for id: String in ["crowd", "goal", "ooh", "whistle", "whistle_long", "kick"]:
		var percorso := CARTELLA + id + ".mp3"
		if ResourceLoader.exists(percorso):
			_flussi[id] = load(percorso)
	for f: String in CORI_FILE:
		if ResourceLoader.exists(CARTELLA + f):
			_cori_flussi.append(_in_loop(load(CARTELLA + f)))
	if not _cori_flussi.is_empty():
		_flussi["cori"] = _cori_flussi[0]
	_flussi["post"] = _tono_palo()
	for i in VOCI:
		var v := AudioStreamPlayer.new()
		add_child(v)
		_voci.append(v)
	_folla = AudioStreamPlayer.new()
	add_child(_folla)
	if _flussi.has("crowd"):
		var s: AudioStream = (_flussi["crowd"] as AudioStream).duplicate()
		if s is AudioStreamMP3:
			(s as AudioStreamMP3).loop = true
		_folla.stream = s
		_folla.volume_db = -80.0
		if acceso:
			_folla.play()
	_cori = AudioStreamPlayer.new()
	add_child(_cori)
	_cori_b = AudioStreamPlayer.new()
	add_child(_cori_b)
	_gruppo = range(_cori_flussi.size())
	if _flussi.has("cori"):
		_cori.stream = _flussi["cori"]
		_cori.volume_db = -80.0
		if acceso:
			_cori.play()


# copia del coro che si ripete anche se l'importazione perdesse il loop
static func _in_loop(c: AudioStream) -> AudioStream:
	var d: AudioStream = c.duplicate()
	if d is AudioStreamWAV:
		var w := d as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(round(w.get_length() * w.mix_rate)) - 1
	return d


## la partita: gruppo di cori, stadio più o meno pieno, timbro del pubblico, frequenza dei cori (col seme della
## partita: stessa partita, stessi suoni). Ritorna la scelta (per le prove)
func scegli(seme: int) -> Dictionary:
	var sc := scelta(seme, _cori_flussi.size(), derby)
	_gruppo = sc.gruppo
	_gruppo_i = 0
	_pieno = sc.pieno
	_ogni_k = sc.ogni_k
	_rng.seed = seme
	_prossimo_coro = _rng.randf_range(6.0, 16.0)
	if _folla != null:
		_folla.pitch_scale = sc.pitch
	if not _gruppo.is_empty() and _cori != null:
		_cori.stream = _cori_flussi[_gruppo[0]]
		_cori_b.stop()
		_attivo_a = true
		_dissolvi = 1.0
		if acceso:
			_cori.play()
	return sc


## scelta pura (senza suoni): {gruppo: indici dei cori, pieno, pitch, ogni_k}
static func scelta(seme: int, n_cori: int, derby_on: bool) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = seme * 7 + 3
	var tutti: Array = range(n_cori)
	for i in range(tutti.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var x: int = tutti[i]
		tutti[i] = tutti[j]
		tutti[j] = x
	var quanti := mini(n_cori, CORI_PER_PARTITA + (1 if derby_on else 0))
	return {"gruppo": tutti.slice(0, quanti), "pieno": r.randf_range(PIENO.x, PIENO.y) if not derby_on else PIENO.y,
		"pitch": r.randf_range(FOLLA_PITCH.x, FOLLA_PITCH.y), "ogni_k": r.randf_range(OGNI_K.x, OGNI_K.y)}


# coro nuovo: il canto passa al prossimo del gruppo, con la dissolvenza
func _prossimo_canto() -> void:
	if _gruppo.size() < 2 or _cori == null:
		return
	_gruppo_i = (_gruppo_i + 1) % _gruppo.size()
	var nuovo: AudioStreamPlayer = _cori_b if _attivo_a else _cori
	nuovo.stream = _cori_flussi[_gruppo[_gruppo_i]]
	nuovo.volume_db = -80.0
	if acceso:
		nuovo.play()
	_attivo_a = not _attivo_a


func _process(delta: float) -> void:
	if _gol_t > -10.0:
		_gol_t -= delta
	var tau := FOLLA_TAU_GOL if _gol_t > -3.0 and _gol_t <= 0.0 else FOLLA_TAU
	var coro := _coro(delta)
	var meta := FOLLA_GOL if _gol_t > 0.0 else _folla_meta + coro
	_folla_liv += (meta - _folla_liv) * (1.0 - exp(-delta / tau))
	if _folla.stream != null:
		_folla.volume_db = _db(_folla_liv * CROWD_SAMPLE_GAIN * _pieno if acceso else 0.0)
	_occasione_t = maxf(0.0, _occasione_t - delta)
	_cori_gol_t = maxf(0.0, _cori_gol_t - delta)
	var cori_meta := livello_cori(_folla_meta, _eccitazione, coro, _occasione_t, _cori_gol_t, derby)
	_cori_liv += (cori_meta - _cori_liv) * (1.0 - exp(-delta / CORI_TAU))
	_dissolvi = move_toward(_dissolvi, 1.0 if _attivo_a else 0.0, delta / CORI_CAMBIO)
	if _cori.stream != null:
		_cori.volume_db = _db(_cori_liv * _pieno * sqrt(_dissolvi) if acceso else 0.0)
	if _cori_b.stream != null:
		_cori_b.volume_db = _db(_cori_liv * _pieno * sqrt(1.0 - _dissolvi) if acceso else 0.0)
		if _dissolvi >= 1.0 and _cori_b.playing:
			_cori_b.stop()
	if _dissolvi <= 0.0 and _cori.playing:
		_cori.stop()


# a fine scena (o all'uscita) si fermano tutti i suoni: un suono che sta ancora suonando resterebbe in memoria
func _exit_tree() -> void:
	ferma()


func ferma() -> void:
	for v in _voci:
		v.stop()
		v.stream = null
	if _folla != null:
		_folla.stop()
		_folla.stream = null
	for c: AudioStreamPlayer in [_cori, _cori_b]:
		if c != null:
			c.stop()
			c.stream = null


## livello del pubblico (0 = zitto); eccitazione 0..1 = pallone vicino a una porta
func folla(livello: float, eccitazione: float = 0.0) -> void:
	_eccitazione = clampf(eccitazione, 0.0, 1.0)
	_folla_meta = 0.0 if livello <= 0.0 else (livello + FOLLA_PORTA * clampf(eccitazione, 0.0, 1.0)) * (DERBY_FOLLA if derby else 1.0)


# livello in più del coro (sale e scende come mezza onda); i cori partono solo col pubblico acceso
func _coro(delta: float) -> float:
	if _folla_meta <= 0.0:
		_coro_t = 0.0
		return 0.0
	_prossimo_coro -= delta
	if _prossimo_coro <= 0.0:
		var ogni := CORO_OGNI_DERBY if derby else CORO_OGNI
		_prossimo_coro = _rng.randf_range(ogni.x, ogni.y) * _ogni_k
		_coro_t = CORO_DURATA
		_prossimo_canto()
	if _coro_t <= 0.0:
		return 0.0
	_coro_t -= delta
	return (CORO_DERBY if derby else CORO) * sin(PI * clampf(1.0 - _coro_t / CORO_DURATA, 0.0, 1.0))


## livello dei cori (lineare, 0 = zitti). folla_meta = livello del pubblico (0 = partita ferma: zitti anche i cori),
## eccitazione 0..1 (pallone vicino a una porta), coro = livello in più del coro del pubblico, occasione_t / gol_t =
## secondi che restano dello slancio dopo un'occasione o un gol
static func livello_cori(folla_meta: float, eccitazione: float, coro: float, occasione_t: float, gol_t: float, derby_on: bool) -> float:
	if folla_meta <= 0.0:
		return 0.0
	var v := CORI_BASE + CORI_PORTA * clampf(eccitazione, 0.0, 1.0) + CORI_CORO * maxf(0.0, coro)
	v += CORI_OCCASIONE * clampf(occasione_t / CORI_OCCASIONE_DURA, 0.0, 1.0)
	if derby_on:
		v *= DERBY_FOLLA
	if gol_t > 0.0:
		v = maxf(v, CORI_GOL * clampf(gol_t / 2.0, 0.0, 1.0))
	return v


## un'occasione (parata, palo): i cori salgono per qualche secondo
func occasione() -> void:
	_occasione_t = CORI_OCCASIONE_DURA


## eccitazione del pubblico come lo stadio del web: dagli ultimi 25 m prima di una porta fino alla linea
static func eccitazione(ball_y: float) -> float:
	return clampf((absf(ball_y) - 25.0) / 25.0, 0.0, 1.0)


func play(id: String, vol: float = 1.0, rate: float = 1.0) -> bool:
	if not acceso or not _flussi.has(id):
		return false
	var v := _voce_libera()
	v.stream = _flussi[id]
	v.volume_db = _db(vol)
	v.pitch_scale = rate
	v.play()
	return true


func kick(v: float) -> void:
	var k := minf(1.0, (v if v > 0.0 else 15.0) / 30.0)
	play("kick", (0.4 + k * 0.6) * KICK_SAMPLE_GAIN, 0.9 + k * 0.2)


func whistle(lungo: bool = false) -> void:
	play("whistle_long" if lungo else "whistle", 0.7)


func post() -> void:
	play("post", 0.8)
	occasione()


func goal() -> void:
	play("goal", 1.0)
	_folla_liv = FOLLA_GOL
	_gol_t = FOLLA_GOL_TIENI
	_cori_gol_t = CORI_GOL_DURA


func ooh() -> void:
	play("ooh", 0.9)
	occasione()


func _voce_libera() -> AudioStreamPlayer:
	for v in _voci:
		if not v.playing:
			return v
	var v: AudioStreamPlayer = _voci.pop_front() # la più vecchia
	_voci.append(v)
	return v


static func _db(lineare: float) -> float:
	return -80.0 if lineare <= 0.0001 else minf(DB_MAX, linear_to_db(lineare))


# palo: tono a triangolo che scende da 820 a 760 Hz in 0,35 s (come Sfx.post del web senza file)
static func _tono_palo() -> AudioStreamWAV:
	var hz := 22050
	var durata := 0.35
	var n := int(hz * durata)
	var dati := PackedByteArray()
	dati.resize(n * 2)
	var fase := 0.0
	for i in n:
		var t := float(i) / hz
		var f := 820.0 * pow(760.0 / 820.0, t / durata)
		fase = fmod(fase + f / hz, 1.0)
		var tri := 4.0 * absf(fase - 0.5) - 1.0
		var inv := 0.3 * exp(-t * 14.0)
		dati.encode_s16(i * 2, int(clampf(tri * inv, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = hz
	w.stereo = false
	w.data = dati
	return w


## tono breve come Sfx.tone del web (onda a triangolo): volume che scende da `volume` a 0,001 in `durata` secondi
## (exponentialRampToValueAtTime). Serve al tocco dei menu (App.clic, come Sfx.click: 520 Hz, 0,05 s, 0,12).
static func tono_triangolo(hz: float, durata: float, volume: float) -> AudioStreamWAV:
	var mix := 22050
	var n := int(mix * durata)
	var dati := PackedByteArray()
	dati.resize(n * 2)
	var fase := 0.0
	for i in n:
		var t := float(i) / mix
		fase = fmod(fase + hz / mix, 1.0)
		var tri := 4.0 * absf(fase - 0.5) - 1.0
		var inv := volume * pow(0.001 / volume, t / durata)
		dati.encode_s16(i * 2, int(clampf(tri * inv, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = mix
	w.stereo = false
	w.data = dati
	return w
