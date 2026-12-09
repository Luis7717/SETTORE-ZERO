# Coro dello stadio sintetizzato da zero (niente registrazioni: è nostro, CC0 come il resto del progetto).
# Una melodia originale di 4 battute cantata a "oh" da tante voci un po' stonate e fuori tempo (come una curva vera),
# battimani nella pausa dell'ultima battuta, un fondo di brusio e un riverbero da stadio. Il pezzo si ripete senza
# salti: si calcolano due giri uguali e si tiene il secondo (riverbero e code del primo giro sono già dentro).
# Usato da tools/genera_cori.gd (scrive assets/audio/cori.wav e cori_2..cori_6.wav) e da tests/test_tribune.gd.
# Tipi di coro (Luis 2026-12-09, "aumenta i tipi di cori e sfondi sonori alle partite così che siano differenti da
# una all'altra"): TIPI, tutti con melodia originale; cambiano tempo, tonica, vocale, battimani, tamburo e grida.
extends RefCounted

const HZ := 22050
const BPM := 112.0
const BATTUTE := 4
# melodia: [semitoni da MI3, battiti]; null = pausa. Quattro battute da 4/4
const MELODIA := [
	[0, 1.0], [4, 1.0], [7, 2.0],
	[5, 1.0], [4, 1.0], [2, 2.0],
	[0, 1.0], [4, 1.0], [7, 1.0], [12, 1.0],
	[7, 2.0], [null, 2.0],
]
const MI3 := 164.81             # Hz
const BATTIMANI := [14.0, 14.5, 15.0]   # battiti (dall'inizio del giro) dei battimani nella pausa
const VOCI := 48
const OTTAVA_SU := 0.22         # voci un'ottava sopra (ragazzi, donne)
const STONATO := 30.0           # cents, al massimo
const RITARDO := 0.08           # s, al massimo, di ritardo di una voce (mai in anticipo: il giro si chiude pulito)
const ATTACCO := 0.07           # s
const RILASCIO := 0.14          # s
const MANI := 34                # persone che battono le mani
# formanti della vocale "o" (Hz, guadagno, Q)
const FORMANTI := [[480.0, 1.0, 5.0], [820.0, 0.55, 6.0], [2500.0, 0.18, 8.0]]
const FORMANTI_A := [[800.0, 1.0, 5.0], [1200.0, 0.6, 6.0], [2600.0, 0.2, 8.0]]
const FORMANTI_E := [[500.0, 1.0, 5.0], [1800.0, 0.5, 7.0], [2600.0, 0.2, 8.0]]
const BRUSIO := 0.05
const PICCO := 0.9
const LA2 := 110.0              # Hz
# tipi: bpm, battute, tonica (Hz), melodia [semitoni, battiti] (null = pausa), vocale, battimani (battiti dall'inizio),
# tamburo (battiti), grida "hey!" (battiti), staccato (parte della nota cantata), voci
const TIPI := [
	{"nome": "classico", "bpm": BPM, "battute": BATTUTE, "tonica": MI3, "melodia": MELODIA, "vocale": "o",
		"battimani": BATTIMANI, "tamburo": [], "grida": [], "staccato": 0.92},
	{"nome": "ole", "bpm": 96.0, "battute": 4, "tonica": LA2 * 1.5, "vocale": "e", "staccato": 0.95,
		"melodia": [[7, 2.0], [5, 1.0], [4, 1.0], [2, 2.0], [0, 2.0], [7, 2.0], [5, 1.0], [4, 1.0], [2, 4.0]],
		"battimani": [1.0, 3.0, 5.0, 7.0, 9.0, 11.0, 13.0, 15.0], "tamburo": [], "grida": []},
	{"nome": "battimani", "bpm": 120.0, "battute": 2, "tonica": MI3, "vocale": "e", "staccato": 0.5,
		"melodia": [[null, 6.0], [5, 0.5], [7, 0.5], [null, 1.0]],
		"battimani": [0.0, 1.0, 2.0, 2.5, 3.0, 4.0, 5.0], "tamburo": [0.0, 2.0, 4.0], "grida": [6.0, 7.0]},
	{"nome": "tamburi", "bpm": 128.0, "battute": 4, "tonica": LA2 * 1.26, "vocale": "a", "staccato": 0.8,
		"melodia": [[0, 1.0], [0, 0.5], [3, 0.5], [5, 1.0], [3, 1.0], [0, 1.0], [0, 0.5], [3, 0.5], [7, 2.0],
			[5, 1.0], [5, 0.5], [3, 0.5], [0, 1.0], [-2, 1.0], [0, 4.0]],
		"battimani": [], "tamburo": [0.0, 1.0, 1.5, 2.0, 3.0, 4.0, 5.0, 5.5, 6.0, 7.0, 8.0, 9.0, 9.5, 10.0, 11.0, 12.0,
			13.0, 13.5, 14.0, 15.0], "grida": [15.0]},
	{"nome": "inno", "bpm": 76.0, "battute": 4, "tonica": LA2 * 1.68, "vocale": "o", "staccato": 0.97,
		"melodia": [[0, 2.0], [3, 2.0], [7, 3.0], [5, 1.0], [3, 2.0], [2, 2.0], [0, 4.0]],
		"battimani": [], "tamburo": [0.0, 4.0, 8.0, 12.0], "grida": []},
	{"nome": "saltello", "bpm": 138.0, "battute": 4, "tonica": MI3 * 1.12, "vocale": "a", "staccato": 0.55,
		"melodia": [[0, 0.5], [0, 0.5], [4, 0.5], [4, 0.5], [7, 1.0], [4, 1.0], [5, 0.5], [5, 0.5], [2, 0.5], [2, 0.5],
			[4, 2.0], [0, 0.5], [0, 0.5], [4, 0.5], [4, 0.5], [7, 1.0], [9, 1.0], [7, 1.0], [4, 1.0], [0, 2.0]],
		"battimani": [0.0, 1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0, 11.0, 12.0, 13.0, 14.0, 15.0],
		"tamburo": [], "grida": []},
]


## durata di un giro (s) del tipo (predefinito: il classico)
static func durata(tipo: Dictionary = TIPI[0]) -> float:
	return float(tipo.battute) * 4.0 * 60.0 / float(tipo.bpm)


## campioni (float, -1..1) di un giro del coro; meno voci = calcolo più corto (per le prove)
static func sintetizza(voci: int = VOCI, seme: int = 2211, tipo: Dictionary = TIPI[0]) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seme
	var n := int(round(durata(tipo) * HZ))
	var tot := n * 2
	var canto := PackedFloat32Array()
	canto.resize(tot)
	for v in voci:
		_voce(canto, rng, n, tipo)
	if not (tipo.grida as Array).is_empty(): # senza grida niente numeri casuali in più (il classico resta quello di prima)
		_grida(canto, rng, n, tipo, voci)
	var vocale: Array = FORMANTI if tipo.vocale == "o" else (FORMANTI_A if tipo.vocale == "a" else FORMANTI_E)
	var forma := _formanti(canto, vocale)
	var mani := PackedFloat32Array()
	mani.resize(tot)
	_battimani(mani, rng, n, tipo)
	_tamburo(mani, rng, n, tipo)
	var mix := PackedFloat32Array()
	mix.resize(tot)
	var br := 0.0
	var br2 := 0.0
	for i in tot:
		# brusio: rumore filtrato due volte (più cupo), che sale e scende piano
		br += (rng.randf_range(-1.0, 1.0) - br) * 0.12
		br2 += (br - br2) * 0.12
		var onda := 0.8 + 0.2 * sin(TAU * float(i % n) / n * 3.0)
		mix[i] = forma[i] / sqrt(float(voci)) * 0.5 + mani[i] * 0.35 + br2 * BRUSIO * 4.0 * onda
	var eco := _riverbero(mix)
	var giro := eco.slice(n, tot)
	var picco := 0.0
	for x in giro:
		picco = maxf(picco, absf(x))
	if picco > 0.0:
		for i in giro.size():
			giro[i] = giro[i] * PICCO / picco
	return giro


# una voce: dente di sega senza alias (polyBLEP), stonata e fuori tempo di poco, con un filo di vibrato; due giri
static func _voce(out: PackedFloat32Array, rng: RandomNumberGenerator, n: int, tipo: Dictionary) -> void:
	var cents := rng.randf_range(-STONATO, STONATO)
	var ottava := 2.0 if rng.randf() < OTTAVA_SU else 1.0
	var anticipo := rng.randf_range(0.0, RITARDO)
	var vol := rng.randf_range(0.6, 1.0)
	var vib_hz := rng.randf_range(4.5, 6.0)
	var vib := rng.randf_range(0.002, 0.008)
	var fase := rng.randf()
	var battito := 60.0 / float(tipo.bpm)
	for giro in 2:
		var t0 := giro * durata(tipo)
		var b := 0.0
		for nota: Array in tipo.melodia:
			var lunga: float = nota[1] * battito
			if nota[0] != null:
				var f0: float = float(tipo.tonica) * pow(2.0, (float(nota[0]) + cents / 100.0) / 12.0) * ottava
				var ini := int((t0 + b * battito + anticipo) * HZ)
				var fin := int((t0 + b * battito + lunga * float(tipo.staccato) + anticipo) * HZ)
				var dur := float(fin - ini) / HZ
				for i in range(maxi(0, ini), mini(out.size(), fin + int(RILASCIO * HZ))):
					var t := float(i - ini) / HZ
					var env := minf(1.0, t / ATTACCO)
					if t > dur:
						env *= maxf(0.0, 1.0 - (t - dur) / RILASCIO)
					var f := f0 * (1.0 + vib * sin(TAU * vib_hz * t))
					var dt := f / HZ
					fase += dt
					if fase >= 1.0:
						fase -= 1.0
					var s := 2.0 * fase - 1.0
					s -= _blep(fase, dt)
					out[i] += s * env * vol
			b += nota[1]


static func _blep(t: float, dt: float) -> float:
	if t < dt:
		var x := t / dt
		return x + x - x * x - 1.0
	if t > 1.0 - dt:
		var x := (t - 1.0) / dt
		return x * x + x + x + 1.0
	return 0.0


# filtro a formanti (passabanda in parallelo, biquad RBJ a guadagno di picco costante)
static func _formanti(x: PackedFloat32Array, vocale: Array = FORMANTI) -> PackedFloat32Array:
	var y := PackedFloat32Array()
	y.resize(x.size())
	for fm: Array in vocale:
		var w0 := TAU * float(fm[0]) / HZ
		var alfa := sin(w0) / (2.0 * float(fm[2]))
		var a0 := 1.0 + alfa
		var b0 := alfa / a0
		var a1 := -2.0 * cos(w0) / a0
		var a2 := (1.0 - alfa) / a0
		var g: float = fm[1]
		var x1 := 0.0
		var x2 := 0.0
		var y1 := 0.0
		var y2 := 0.0
		for i in x.size():
			var xi := x[i]
			var yi := b0 * xi - b0 * x2 - a1 * y1 - a2 * y2
			x2 = x1
			x1 = xi
			y2 = y1
			y1 = yi
			y[i] += yi * g
	return y


# battimani: ogni persona un colpo di rumore corto, un po' fuori tempo; due giri
static func _battimani(out: PackedFloat32Array, rng: RandomNumberGenerator, n: int, tipo: Dictionary) -> void:
	var battito := 60.0 / float(tipo.bpm)
	var colpo := int(0.03 * HZ)
	for p in MANI:
		var anticipo := rng.randf_range(-0.025, 0.025)
		var vol := rng.randf_range(0.4, 1.0) / sqrt(float(MANI))
		var tono := rng.randf_range(0.25, 0.6)   # quanto è "chiaro" il colpo (filtro)
		for giro in 2:
			for bt: float in tipo.battimani:
				var ini := int((giro * durata(tipo) + bt * battito + anticipo) * HZ)
				var lp := 0.0
				for k in colpo:
					var i := ini + k
					if i < 0 or i >= out.size():
						continue
					var r := rng.randf_range(-1.0, 1.0)
					var hp := r - lp           # passa-alto semplice: colpo secco
					lp += (r - lp) * tono
					out[i] += hp * exp(-float(k) / (0.006 * HZ)) * vol * 3.0


# tamburo della curva: colpo grave (seno che scende da 110 a 50 Hz) con un po' di pelle (rumore), due giri
static func _tamburo(out: PackedFloat32Array, rng: RandomNumberGenerator, n: int, tipo: Dictionary) -> void:
	var battito := 60.0 / float(tipo.bpm)
	var colpo := int(0.32 * HZ)
	for giro in 2:
		for bt: float in tipo.tamburo:
			var ini := int((giro * durata(tipo) + bt * battito + rng.randf_range(0.0, 0.01)) * HZ)
			var forte := 1.0 if fmod(bt, 2.0) == 0.0 else 0.7
			var fase := 0.0
			for k in colpo:
				var i := ini + k
				if i < 0 or i >= out.size():
					continue
				var t := float(k) / HZ
				fase += (50.0 + 60.0 * exp(-t * 18.0)) / HZ
				var pelle := rng.randf_range(-1.0, 1.0) * exp(-t * 60.0) * 0.25
				out[i] += (sin(TAU * fase) * exp(-t * 9.0) + pelle) * 0.9 * forte


# grida "hey!": ogni voce un rumore corto che passa poi dal filtro della vocale (dentro il canto), due giri
static func _grida(out: PackedFloat32Array, rng: RandomNumberGenerator, n: int, tipo: Dictionary, voci: int) -> void:
	var battito := 60.0 / float(tipo.bpm)
	var lunga := int(0.22 * HZ)
	for v in voci:
		var anticipo := rng.randf_range(0.0, 0.04)
		var vol := rng.randf_range(0.5, 1.0) * 2.5
		for giro in 2:
			for bt: float in tipo.grida:
				var ini := int((giro * durata(tipo) + bt * battito + anticipo) * HZ)
				for k in lunga:
					var i := ini + k
					if i < 0 or i >= out.size():
						continue
					var t := float(k) / HZ
					var env := minf(1.0, t / 0.015) * exp(-t * 12.0)
					out[i] += rng.randf_range(-1.0, 1.0) * env * vol


# riverbero alla Schroeder: 4 pettini in parallelo e 2 passatutto in serie (stadio: code lunghe, poco chiaro)
static func _riverbero(x: PackedFloat32Array) -> PackedFloat32Array:
	var pettini := [[1557, 0.8], [1617, 0.79], [1491, 0.81], [1422, 0.8]]
	var bagnato := PackedFloat32Array()
	bagnato.resize(x.size())
	for pc: Array in pettini:
		var d: int = pc[0]
		var g: float = pc[1]
		var buf := PackedFloat32Array()
		buf.resize(d)
		var j := 0
		var lp := 0.0
		for i in x.size():
			var o := buf[j]
			lp += (o - lp) * 0.45            # le pareti mangiano gli acuti
			buf[j] = x[i] + lp * g
			j = (j + 1) % d
			bagnato[i] += o * 0.25
	for ap: Array in [[225, 0.5], [556, 0.5]]:
		var d: int = ap[0]
		var g: float = ap[1]
		var buf := PackedFloat32Array()
		buf.resize(d)
		var j := 0
		for i in bagnato.size():
			var b := buf[j]
			var v := bagnato[i] + b * g
			buf[j] = v
			bagnato[i] = b - v * g
			j = (j + 1) % d
	var y := PackedFloat32Array()
	y.resize(x.size())
	for i in x.size():
		y[i] = x[i] * 0.7 + bagnato[i] * 0.55
	return y


## AudioStreamWAV 16 bit mono che si ripete da sé
static func a_wav(campioni: PackedFloat32Array) -> AudioStreamWAV:
	var dati := PackedByteArray()
	dati.resize(campioni.size() * 2)
	for i in campioni.size():
		dati.encode_s16(i * 2, int(clampf(campioni[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = HZ
	w.stereo = false
	w.data = dati
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = campioni.size()
	return w
