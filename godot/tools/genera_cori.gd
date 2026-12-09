# Genera i cori dello stadio sintetizzati (tools/cori_sintesi.gd), suonati in sottofondo dalla partita
# (scripts/partita/audio_partita.gd): assets/audio/cori.wav (il classico) e cori_2.wav..cori_6.wav (gli altri TIPI,
# Luis 2026-12-09). Uso: $G --headless --path godot -s res://tools/genera_cori.gd [-- --solo=N] (poi --import)
extends SceneTree

const Sintesi := preload("res://tools/cori_sintesi.gd")


static func file_di(i: int) -> String:
	return "res://assets/audio/cori.wav" if i == 0 else "res://assets/audio/cori_%d.wav" % (i + 1)


func _init() -> void:
	var solo := -1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--solo="):
			solo = int(a.substr(7))
	var errori := 0
	for i in Sintesi.TIPI.size():
		if solo >= 0 and i != solo:
			continue
		var t0 := Time.get_ticks_msec()
		var tipo: Dictionary = Sintesi.TIPI[i]
		var giro := Sintesi.sintetizza(Sintesi.VOCI, 2211 + i * 101 if i > 0 else 2211, tipo)
		var w := Sintesi.a_wav(giro)
		var err := w.save_to_wav(ProjectSettings.globalize_path(file_di(i)))
		errori += 1 if err != OK else 0
		print("%s (%s): %.2f s, errore %d, %.1f s di calcolo" % [file_di(i), tipo.nome, Sintesi.durata(tipo), err, (Time.get_ticks_msec() - t0) / 1000.0])
	quit(0 if errori == 0 else 1)
