# Lingue del gioco (Luis 2026-12-03, "fallo multilingua non solo inglese e italiano"): ogni testo che
# scripts/lingua/estrai.gd trova nel codice ha la sua traduzione in ogni lingue/<codice>.po, coi segnaposto uguali
# (%s/%d nello stesso ordine, {nome} uguali); la lingua del telefono sceglie quella giusta (sconosciuta = inglese);
# le traduzioni sono registrate in project.godot; crediti col separatore delle migliaia della lingua.
extends "test_base.gd"

const Estrai := preload("res://scripts/lingua/estrai.gd")

static var _re_perc: RegEx
static var _re_graffe: RegEx


func _segnaposto(s: String) -> Array:
	if _re_perc == null:
		_re_perc = RegEx.create_from_string("%[-+0-9.]*[sdfxXc%]")
		_re_graffe = RegEx.create_from_string("[{][a-z_0-9]*[}]")
	var perc: Array = _re_perc.search_all(s).map(func(m: RegExMatch) -> String: return m.get_string())
	var graffe: Array = _re_graffe.search_all(s).map(func(m: RegExMatch) -> String: return m.get_string())
	graffe.sort()
	return [perc, graffe]


func test_ogni_testo_tradotto_in_ogni_lingua() -> bool:
	var testi: Dictionary = Estrai.raccogli()
	check(testi.size() > 1000, "trovati %d testi" % testi.size())
	for c: String in Lingua.codici():
		if c == "it":
			continue
		var tr: Translation = load("res://lingue/%s.po" % c)
		if not check(tr != null, "lingue/%s.po si carica" % c):
			continue
		var mancano: Array = []
		var sbagliati: Array = []
		for k: String in testi:
			var t := String(tr.get_message(k))
			if t == "":
				mancano.append(k)
			elif _segnaposto(t) != _segnaposto(k):
				sbagliati.append(k)
		check(mancano.is_empty(), "%s: %d testi senza traduzione, es. %s" % [c, mancano.size(), str(mancano.slice(0, 5))])
		check(sbagliati.is_empty(), "%s: segnaposto diversi in %s" % [c, str(sbagliati.slice(0, 5))])
	return done()


func test_traduzioni_registrate_nel_progetto() -> bool:
	var reg: PackedStringArray = ProjectSettings.get_setting("internationalization/locale/translations", PackedStringArray())
	for c: String in Lingua.codici():
		if c != "it":
			check(reg.has("res://lingue/%s.po" % c), "%s registrata in project.godot" % c)
	return done()


func test_lingua_del_telefono() -> bool:
	eq(Lingua.dal_telefono("it_IT"), "it", "italiano")
	eq(Lingua.dal_telefono("en_US"), "en", "inglese")
	eq(Lingua.dal_telefono("pt_PT"), "pt_BR", "portoghese")
	eq(Lingua.dal_telefono("zh_Hans_CN"), "zh_CN", "cinese")
	eq(Lingua.dal_telefono("ja_JP"), "ja", "giapponese")
	eq(Lingua.dal_telefono("ru_RU"), "en", "lingua che non abbiamo = inglese")
	var prima := Lingua.forzata
	Lingua.forzata = ""
	eq(Lingua.codice("de"), "de", "scelta nelle Impostazioni")
	Lingua.forzata = prima
	return done()


func test_traduzione_e_crediti_nella_lingua() -> bool:
	var prima := TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	check(Lingua.t("Impostazioni") != "Impostazioni", "in inglese Impostazioni è tradotto: %s" % Lingua.t("Impostazioni"))
	eq(MenuDati.fmt_money(1250).begins_with("1,250"), true, "1,250 in inglese: %s" % MenuDati.fmt_money(1250))
	TranslationServer.set_locale("it")
	eq(MenuDati.fmt_money(1250), "1.250 crediti", "italiano")
	TranslationServer.set_locale(prima)
	return done()
