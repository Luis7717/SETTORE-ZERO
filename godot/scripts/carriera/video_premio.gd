# Video a premio per i crediti (Luis 2026-12-03, "non voglio il banner fisso, voglio solo le pubblicità per fare
# crediti", "un limite ai video visibili ogni giorno per crediti, magari 2"): al massimo MAX_GIORNO video al giorno
# (data del telefono, come obiettivi e bonus d'accesso), CREDITI l'uno. Il tasto è nell'hub sotto la carta della
# partita (sopra Obiettivi); il video per ora è una PROVA a schermo (hub.gd), nessuna pubblicità vera: la rete
# (es. AdMob, video "rewarded") si collega solo per l'uscita sull'App Store e chiamerà guardato() a video finito.
# Salvataggio: chiave nuova s.videoPremio {giorno: "AAAA-MM-GG", visti: n} (assente = nessun video visto).
class_name VideoPremio
extends RefCounted

const MAX_GIORNO := 2      # video a premio al giorno
const CREDITI := 100       # crediti per video
const DURATA_PROVA := 5.0  # s: durata del video finto di prova


static func _stato(s: Dictionary) -> Dictionary:
	if not (s.get("videoPremio") is Dictionary):
		s["videoPremio"] = {"giorno": "", "visti": 0}
	return s.videoPremio


static func _oggi(oggi: String) -> String:
	return oggi if oggi != "" else Time.get_date_string_from_system()


## video ancora disponibili oggi (oggi = "AAAA-MM-GG"; vuoto = data del telefono)
static func rimasti(s: Dictionary, oggi: String = "") -> int:
	var v: Dictionary = _stato(s)
	if str(v.get("giorno", "")) != _oggi(oggi):
		return MAX_GIORNO
	return maxi(0, MAX_GIORNO - int(v.get("visti", 0)))


## video finito: dà i crediti e salva. Ritorna i crediti dati (0 se oggi i video erano già finiti)
static func guardato(c: RefCounted, oggi: String = "") -> int:
	var s: Dictionary = c.s
	if rimasti(s, oggi) <= 0:
		return 0
	var v: Dictionary = _stato(s)
	var d := _oggi(oggi)
	if str(v.get("giorno", "")) != d:
		v["giorno"] = d
		v["visti"] = 0
	v["visti"] = int(v.visti) + 1
	s.money = int(s.money) + CREDITI
	c.save()
	return CREDITI
