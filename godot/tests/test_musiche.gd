# Musiche dei menu (scripts/menu/musiche.gd, Luis 2026-11-28): più brani a rotazione, mai lo stesso due volte di fila.
extends "test_base.gd"

const Mu := preload("res://scripts/menu/musiche.gd")


func test_ci_sono_piu_brani_e_tutti_esistono() -> bool:
	check(Mu.BRANI.size() >= 5, "almeno 5 brani nella lista (sono %d)" % Mu.BRANI.size())
	for b in Mu.BRANI:
		check(ResourceLoader.exists(b), "il brano %s c'è tra i file del gioco" % b)
	eq(Mu.disponibili().size(), Mu.BRANI.size(), "tutti i brani disponibili")
	return done()


func test_mai_lo_stesso_brano_due_volte_di_fila() -> bool:
	var n := Mu.BRANI.size()
	var visti := {}
	for attuale in n:
		for k in 50:
			var p := Mu.prossimo(attuale, n, k / 50.0)
			check(p >= 0 and p < n, "indice valido")
			check(p != attuale, "dopo il brano %d non torna il %d" % [attuale, attuale])
			visti[p] = true
	eq(visti.size(), n, "prima o poi suonano tutti")
	eq(Mu.prossimo(-1, n, 0.0), 0, "primo brano con caso 0")
	eq(Mu.prossimo(-1, n, 0.9999), n - 1, "primo brano con caso quasi 1")
	eq(Mu.prossimo(0, 1, 0.5), 0, "con un brano solo si ripete quello")
	eq(Mu.prossimo(0, 0, 0.5), -1, "nessun brano")
	return done()


func test_mazzo_suona_tutti_prima_di_ripetere() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var n := Mu.BRANI.size()
	var ultimo := 0
	for giro in 30:
		var m := Mu.mazzo(n, ultimo, rng.randf)
		eq(m.size(), n, "un giro ha tutti i brani")
		var visti := {}
		for i in m:
			visti[i] = true
		eq(visti.size(), n, "ognuno una volta sola")
		check(m[0] != ultimo, "il giro non riparte col brano appena finito")
		ultimo = m[n - 1]
	check(Mu.BRANI[0].ends_with("/music.mp3"), "il primo della lista è quello di sempre (parte all'avvio)")
	return done()


## ogni brano ha il suo correttivo di volume (2026-12-01: volumi dei file da -7 a -29 dBFS) e il file c'è davvero
func test_ogni_brano_ha_il_volume_e_il_file() -> bool:
	for b: String in Mu.BRANI:
		check(Mu.VOLUME_DB.has(b.get_file()), "volume del brano %s" % b.get_file())
		check(FileAccess.file_exists(b) or ResourceLoader.exists(b), "file del brano %s" % b)
	eq(Mu.VOLUME_DB.size(), Mu.BRANI.size(), "niente volumi di brani tolti")
	check(Mu.volume_db("res://assets/audio/music.mp3") < -5.0, "quella di sempre (la più forte) più bassa")
	return done()
