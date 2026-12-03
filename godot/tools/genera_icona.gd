# Genera l'icona 1024×1024 dell'app CURVE dal disegno vettoriale tools/icona.svg (Luis 2026-12-03, "rendi l'icona
# più accattivante": la scia del tiro a giro forma una C fino al pallone all'incrocio).
# Uso: Godot --headless --path godot --script res://tools/genera_icona.gd [-- --file=PERCORSO.png]
# Va rifatta solo se cambia tools/icona.svg.
extends SceneTree

const SORGENTE := "res://tools/icona.svg"
const DESTINAZIONE := "res://assets/icons/icon_1024.png"
const LATO := 1024

func _init() -> void:
	var dest := DESTINAZIONE
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--file="):
			dest = a.trim_prefix("--file=")
	var f := FileAccess.open(SORGENTE, FileAccess.READ)
	if f == null:
		push_error("icona: non riesco a leggere %s" % SORGENTE)
		quit(1)
		return
	var img := Image.new()
	var err := img.load_svg_from_string(f.get_as_text(), 1.0)
	if err != OK or img.get_width() != LATO:
		push_error("icona: disegno non valido (errore %d, lato %d)" % [err, img.get_width()])
		quit(1)
		return
	img.convert(Image.FORMAT_RGB8) # iOS non vuole trasparenza nell'icona
	err = img.save_png(dest)
	if err != OK:
		push_error("icona: non riesco a scrivere %s (errore %d)" % [dest, err])
		quit(1)
		return
	print("icona scritta: ", dest, " ", img.get_size())
	quit(0)
