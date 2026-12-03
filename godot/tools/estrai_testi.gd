# Raccoglie i testi del gioco da tradurre (Luis 2026-12-03, "fallo multilingua non solo inglese e italiano"):
# legge gli script di scripts/ e quelli di sim/ che scrivono testi a schermo, prende le stringhe che sembrano frasi o
# parole visibili (non chiavi, percorsi, colori, formati) e scrive lingue/testi.pot (chiave = testo italiano).
# Le traduzioni stanno in lingue/<codice>.po; tests/test_lingue.gd controlla che ogni testo sia tradotto in tutte.
# Uso: Godot --headless --path godot --script res://tools/estrai_testi.gd [-- --stampa]
extends SceneTree

const Estrai := preload("res://scripts/lingua/estrai.gd")


func _init() -> void:
	var testi: Dictionary = Estrai.raccogli()
	var stampa := OS.get_cmdline_user_args().has("--stampa")
	var righe: PackedStringArray = ['msgid ""', 'msgstr ""', '"Content-Type: text/plain; charset=UTF-8\\n"', ""]
	var chiavi: Array = testi.keys()
	chiavi.sort()
	for k: String in chiavi:
		righe.append("#: " + ", ".join(PackedStringArray(testi[k].slice(0, 3))))
		righe.append("msgid " + Estrai.po_stringa(k))
		righe.append('msgstr ""')
		righe.append("")
		if stampa:
			print(k)
	var f := FileAccess.open(Estrai.POT, FileAccess.WRITE)
	if f == null:
		push_error("estrai_testi: non riesco a scrivere %s" % Estrai.POT)
		quit(1)
		return
	f.store_string("\n".join(righe))
	f.close()
	print("testi: %d -> %s" % [chiavi.size(), Estrai.POT])
	quit(0)
