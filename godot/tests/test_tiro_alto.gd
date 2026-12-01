# Tiro dritto alto (Luis 2026-12-01: "quando disegno i tiri la traiettoria si ferma all'ingresso della porta in basso e
# non permette di tirare in alto: non si possono tirare bombe all'incrocio, né prendere la traversa o tirare fuori in
# altezza"). Con "rifiniture" la linea dritta che finisce in porta sopra TIRO_ALTO_H è un tiro forte a quell'altezza;
# sotto resta rasoterra; senza "rifiniture" come prima (sempre rasoterra).
extends "test_base.gd"


## portatore della persona a 16 m dalla porta della CPU, un po' di lato
func scena(rif: bool) -> Array:
	var m := H.scene(7, [true, false])
	m.rifiniture = rif
	var k: R.Player = m.team(0)[9]
	H.wake(k, 3.0, C.HL - 16.0)
	k.fx = 0.0
	k.fy = 1.0
	H.give(m, k)
	return [m, k]


## altezza del pallone quando arriva sul piano della porta (lancio senza errore)
func altezza_in_porta(rif: bool, th: float) -> float:
	var a := scena(rif)
	var m: SimMatchScript = a[0]
	var l: Dictionary = m.launch(a[1], {"type": "shot", "tx": -2.5, "ty": C.HL, "th": th, "tratto": true, "human": true}, false)
	var vy: float = float(l.vy)
	var t: float = (C.HL - float(l.sy)) / vy
	return float(l.vh) * t - 0.5 * m.G * t * t


func test_linea_dritta_alta_e_un_tiro_alto() -> bool:
	var h := altezza_in_porta(true, 2.1)
	check(absf(h - 2.1) < 0.15, "all'incrocio: arriva a 2,1 m (%.2f)" % h)
	var a := scena(true)
	var l: Dictionary = a[0].launch(a[1], {"type": "shot", "tx": -2.5, "ty": C.HL, "th": 2.1, "tratto": true}, false)
	var ras: Dictionary = a[0].launch(a[1], {"type": "shot", "tx": -2.5, "ty": C.HL, "th": 0.2, "tratto": true}, false)
	check(float(l.v0) >= float(ras.v0) - 0.01, "è una bomba: veloce almeno come il rasoterra (%.1f contro %.1f)" % [l.v0, ras.v0])
	return done()


func test_sopra_la_traversa_va_alto() -> bool:
	var h := altezza_in_porta(true, C.GH + 1.0)
	check(h > C.GH, "linea sopra la traversa: il pallone passa sopra (%.2f m)" % h)
	return done()


func test_linea_bassa_resta_rasoterra() -> bool:
	var a := scena(true)
	var l: Dictionary = a[0].launch(a[1], {"type": "shot", "tx": -2.5, "ty": C.HL, "th": 0.3, "tratto": true}, false)
	check(float(l.vh) == 0.0, "linea alla base della porta: rasoterra")
	return done()


func test_senza_rifiniture_come_prima() -> bool:
	var a := scena(false)
	var l: Dictionary = a[0].launch(a[1], {"type": "shot", "tx": -2.5, "ty": C.HL, "th": 2.1, "tratto": true}, false)
	check(float(l.vh) == 0.0, "senza rifiniture la linea dritta resta rasoterra")
	return done()


func test_vero_tiro_alto_puo_prendere_la_traversa_o_uscire() -> bool:
	# col rumore di sempre: tiri mirati appena sotto la traversa, qualcuno finisce sulla traversa o sopra
	var sopra := 0
	for sd in range(1, 41):
		var m := H.scene(sd, [true, false])
		m.rifiniture = true
		var k: R.Player = m.team(0)[9]
		H.wake(k, 0.0, C.HL - 18.0)
		k.fx = 0.0
		k.fy = 1.0
		k.st.tir = 60.0
		H.give(m, k)
		m.kick(k, {"type": "shot", "tx": 1.5, "ty": C.HL, "th": C.GH - 0.1, "tratto": true, "human": true})
		var s: R.Shot = m.ball.shot
		if s != null and s.ch >= C.GH - 0.12:
			sopra += 1
		H.disposeAll()
	check(sopra >= 4, "mirando sotto la traversa ogni tanto si va alto o sulla traversa (%d su 40)" % sopra)
	return done()
