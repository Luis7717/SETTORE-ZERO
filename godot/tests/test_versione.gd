# Numero della versione (Luis 2026-12-01: "ogni build con un numero successivo, così riesco a capire"): quello scritto
# nelle Impostazioni (project.godot) è lo stesso dell'IPA (short_version del preset iOS) e dell'APK (version/name del
# preset Android) in export_presets.cfg.
extends "test_base.gd"

const Imp := preload("res://scripts/menu/impostazioni.gd")


func test_versione_uguale_nel_gioco_e_nell_ipa() -> bool:
	var v := Imp.versione()
	check(v.split(".").size() == 3, "versione a tre numeri (%s)" % v)
	var cfg := ConfigFile.new()
	eq(cfg.load("res://export_presets.cfg"), OK, "export_presets.cfg letto")
	var ios := ""
	var apk := ""
	for sez: String in cfg.get_sections():
		if not sez.ends_with(".options"):
			continue
		var piatt := str(cfg.get_value(sez.trim_suffix(".options"), "platform", ""))
		if piatt == "iOS":
			ios = str(cfg.get_value(sez, "application/short_version", ""))
		elif piatt == "Android":
			apk = str(cfg.get_value(sez, "version/name", ""))
	eq(ios, v, "IPA e gioco con la stessa versione")
	eq(apk, v, "APK Android e gioco con la stessa versione")
	return done()
