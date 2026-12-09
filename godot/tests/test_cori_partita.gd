# Cori e sottofondo diversi da partita a partita (Luis 2026-12-09: "aumenta i tipi di cori e sfondi sonori alle
# partite così che siano differenti da una all'altra"): sei tipi di coro (tools/cori_sintesi.gd TIPI, file
# assets/audio/cori*.wav) e la scelta della partita (AudioPartita.scelta: gruppo, stadio pieno, timbro, frequenza).
extends "test_base.gd"

const Sintesi := preload("res://tools/cori_sintesi.gd")
const AudioPartita := preload("res://scripts/partita/audio_partita.gd")


func test_sei_tipi_di_coro_con_i_loro_file() -> bool:
	eq(Sintesi.TIPI.size(), AudioPartita.CORI_FILE.size(), "un file per tipo")
	var nomi := {}
	for i in Sintesi.TIPI.size():
		var t: Dictionary = Sintesi.TIPI[i]
		nomi[t.nome] = true
		var f: String = "res://assets/audio/" + AudioPartita.CORI_FILE[i]
		check(ResourceLoader.exists(f), "%s c'è" % f)
		if ResourceLoader.exists(f):
			var w: AudioStream = load(f)
			near(w.get_length(), Sintesi.durata(t), 0.05, "%s lungo un giro" % f)
	eq(nomi.size(), Sintesi.TIPI.size(), "tipi tutti diversi")
	return done()


func test_ogni_tipo_si_sintetizza() -> bool:
	for t: Dictionary in Sintesi.TIPI:
		var x := Sintesi.sintetizza(3, 5, t)
		eq(x.size(), int(round(Sintesi.durata(t) * Sintesi.HZ)), "%s: lunghezza di un giro" % t.nome)
		var picco := 0.0
		for v in x:
			picco = maxf(picco, absf(v))
		near(picco, Sintesi.PICCO, 0.001, "%s: picco normalizzato" % t.nome)
	return done()


func test_partite_diverse_suoni_diversi() -> bool:
	var gruppi := {}
	var pitch := {}
	for sd in range(1, 21):
		var sc := AudioPartita.scelta(sd, 6, false)
		eq(sc.gruppo.size(), AudioPartita.CORI_PER_PARTITA, "seme %d: tre cori" % sd)
		check(sc.pieno >= AudioPartita.PIENO.x and sc.pieno <= AudioPartita.PIENO.y, "seme %d: stadio pieno nei limiti" % sd)
		gruppi[str(sc.gruppo)] = true
		pitch[snappedf(sc.pitch, 0.01)] = true
		eq(str(AudioPartita.scelta(sd, 6, false)), str(sc), "seme %d: stessa partita, stessi suoni" % sd)
	check(gruppi.size() >= 12, "su 20 partite almeno 12 gruppi di cori diversi (%d)" % gruppi.size())
	check(pitch.size() >= 12, "timbri del pubblico diversi (%d)" % pitch.size())
	var d := AudioPartita.scelta(4, 6, true)
	eq(d.gruppo.size(), AudioPartita.CORI_PER_PARTITA + 1, "derby: un coro in più")
	eq(d.pieno, AudioPartita.PIENO.y, "derby: stadio pieno")
	return done()
