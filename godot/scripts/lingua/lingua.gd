# Lingua del gioco (Luis 2026-12-03, "fallo multilingua non solo inglese e italiano"). I testi nel codice sono in
# italiano e fanno da chiave: le traduzioni stanno in lingue/<codice>.po (registrate in project.godot,
# internationalization/locale/translations) e le applica Godot: le Label e i Button traducono da soli il loro testo,
# i testi composti (con %s, {n}, +) passano da Lingua.t() sul modello prima di riempirlo.
# Scelta: Impostazioni → Lingua, chiave nuova del salvataggio settings.lingua ("" o assente = lingua del telefono;
# lingua del telefono che il gioco non ha = inglese). Prove: --lingua=CODICE da riga di comando.
class_name Lingua
extends RefCounted

## [codice di Godot, nome nella sua lingua]
const LINGUE := [["it", "Italiano"], ["en", "English"], ["es", "Español"], ["fr", "Français"], ["de", "Deutsch"],
	["pt_BR", "Português"], ["ja", "日本語"], ["ko", "한국어"], ["zh_CN", "简体中文"]]
const RISERVA := "en"   # lingua del telefono che non abbiamo

## lingua imposta da fuori (test: sempre "it"; riga di comando --lingua=); vuota = quella scelta
static var forzata := ""


static func codici() -> PackedStringArray:
	var out := PackedStringArray()
	for l: Array in LINGUE:
		out.append(l[0])
	return out


## codice della lingua del telefono tra quelle del gioco
static func dal_telefono(locale: String = "") -> String:
	var loc := locale if locale != "" else OS.get_locale()
	var lingua := loc.split("_")[0].split("-")[0].to_lower()
	match lingua:
		"pt": return "pt_BR"
		"zh": return "zh_CN"
	return lingua if codici().has(lingua) else RISERVA


## codice da usare per la scelta del salvataggio ("" = telefono)
static func codice(scelta: String) -> String:
	if forzata != "":
		return forzata
	return scelta if codici().has(scelta) else dal_telefono()


## mette la lingua in tutto il gioco
static func applica(scelta: String) -> void:
	var c := codice(scelta)
	if TranslationServer.get_locale() != c:
		TranslationServer.set_locale(c)


## testo tradotto nella lingua attuale (chiave = testo italiano; senza traduzione resta com'è)
static func t(testo: String) -> String:
	return String(TranslationServer.translate(testo))


## separatore delle migliaia nella lingua attuale (1.250 / 1,250 / 1 250)
static func migliaia() -> String:
	match TranslationServer.get_locale().split("_")[0]:
		"en", "ja", "ko", "zh":
			return ","
		"fr":
			return " "
	return "."


## nome della lingua (nella sua lingua) dal codice
static func nome(c: String) -> String:
	for l: Array in LINGUE:
		if l[0] == c:
			return l[1]
	return c
