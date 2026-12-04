# Nazionalità dei calciatori (scripts/carriera/nazioni.gd, Luis 2026-12-04: "invece che dire Europa dell'est nelle
# buste dagli una nazionalità. Anche in rosa"): ogni cognome delle liste ha una nazione vera (mai la vecchia zona),
# sempre la stessa per lo stesso giocatore; chi non è nelle liste (nomi del web, campione) è italiano; ogni nazione
# ha la sua bandierina e la traduzione.
extends "test_base.gd"

const Nazioni := preload("res://scripts/carriera/nazioni.gd")
const NC := preload("res://scripts/carriera/nomi_calciatori.gd")
const Car := preload("res://scripts/carriera/carriera.gd")
const Pacchetti := preload("res://scripts/carriera/pacchetti.gd")
const Bandiera := preload("res://scripts/menu/bandiera.gd")
const JS := preload("res://scripts/carriera/js.gd")
const Salv := preload("res://scripts/carriera/salvataggio.gd")

## le zone di prima (indizio dei pacchetti fino al 2026-12-04): non devono più comparire
const ZONE_VECCHIE := ["Portogallo e Brasile", "Sudamerica", "Francia e Belgio", "Europa centrale", "Isole britanniche",
	"Nord Europa", "Europa dell'Est", "Mediterraneo e Medio Oriente", "Africa", "Asia, Oceania e America"]


func _init() -> void:
	Car.nomi_web = false


func test_ogni_cognome_ha_una_nazione_vera() -> bool:
	var contate := {}
	for paese: Array in NC.PAESI:
		for cognome: String in paese[1]:
			var n := Nazioni.dal_nome("A. " + cognome)
			check(Nazioni.NAZIONI.has(n), "%s: nazione %s nell'elenco" % [cognome, n])
			check(not ZONE_VECCHIE.has(n), "%s: mai la vecchia zona (%s)" % [cognome, n])
			contate[n] = true
	note("%d nazioni usate dai cognomi su %d" % [contate.size(), Nazioni.NAZIONI.size()])
	for n: String in Nazioni.NAZIONI:
		check(contate.has(n), "%s: almeno un cognome" % n)
	return done()


func test_nazioni_tipiche_dei_cognomi() -> bool:
	for caso: Array in [["L. Ferrante", "Italia"], ["J. Kowalski", "Polonia"], ["C. Okafor", "Nigeria"],
			["S. Murphy", "Irlanda"], ["M. Jovanović", "Serbia"], ["K. Peeters", "Belgio"], ["E. Yilmaz", "Turchia"],
			["T. Tanaka", "Giappone"], ["J. Kim", "Corea del Sud"], ["A. Restrepo", "Colombia"], ["O. Virtanen", "Finlandia"],
			["S. Lindqvist", "Svezia"], ["D. de Jong", "Olanda"], ["M. Diop", "Senegal"], ["P. García", "Spagna"],
			["L. Schmidt", "Germania"], ["H. Smith", "Inghilterra"], ["A. Moreau", "Francia"]]:
		eq(Nazioni.dal_nome(caso[0]), caso[1], caso[0])
	var silva := Nazioni.dal_nome("J. Silva")
	check(silva == "Portogallo" or silva == "Brasile", "Silva: Portogallo o Brasile (%s)" % silva)
	return done()


func test_stessa_nazione_per_lo_stesso_giocatore() -> bool:
	var r := JS.rng32(2026)
	for i in 200:
		var nome: String = Car.randomName(r)
		var p := {"id": i, "name": nome}
		var a := Nazioni.di(p)
		eq(Nazioni.di(p.duplicate()), a, "%s: sempre %s" % [nome, a])
		eq(Pacchetti.nazione(p), a, "%s: la stessa nei pacchetti" % nome)
	return done()


# giocatori dei salvataggi vecchi coi nomi del web e campione col nome scritto da chi gioca: Italia (Kovac croato)
func test_nomi_fuori_dalle_liste() -> bool:
	for nome: String in Car.COGNOMI:
		var n := Nazioni.dal_nome("A. " + nome)
		check(Nazioni.NAZIONI.has(n), "%s del web: %s" % [nome, n])
	eq(Nazioni.dal_nome("A. Stella"), "Italia", "cognome del web fuori dalle liste: Italia")
	eq(Nazioni.dal_nome("A. Kovac"), "Croazia", "Kovac del web: croato")
	eq(Nazioni.dal_nome("Luis il Campione"), Nazioni.RISERVA, "nome scritto da chi gioca")
	eq(Nazioni.di({}), Nazioni.RISERVA, "senza nome")
	eq(Nazioni.di(null), Nazioni.RISERVA, "senza giocatore")
	return done()


func test_bandiere_e_traduzioni_di_ogni_nazione() -> bool:
	for n: String in Nazioni.NAZIONI:
		check(Bandiera.esiste(n), "%s: bandiera disegnata" % n)
	for n: Variant in Nazioni.DEL_COGNOME.values():
		check(Nazioni.NAZIONI.has(n), "DEL_COGNOME: %s nell'elenco" % n)
	for l: Array in Nazioni.DEL_PAESE:
		for n: String in l:
			check(Nazioni.NAZIONI.has(n), "DEL_PAESE: %s nell'elenco" % n)
	eq(Nazioni.DEL_PAESE.size(), NC.PAESI.size(), "una riga per paese delle liste dei nomi")
	# la bandiera si disegna senza errori su un'immagine (forme dentro il rettangolo)
	var st := Bandiera.stella(Vector2(10, 10), 5.0)
	eq(st.size(), 10, "stella: 10 punti")
	var ml := Bandiera.mezzaluna(Vector2(10, 10), 5.0)
	check(ml.size() > 20, "mezzaluna: arco esterno e interno")
	for v: Vector2 in ml:
		check(v.distance_to(Vector2(10, 10)) <= 5.01, "mezzaluna dentro il cerchio")
	return done()


# nessun campo nuovo nel salvataggio: la nazione viene dal nome (salvataggio vecchio = stessa nazione)
func test_niente_campi_nuovi_nel_giocatore() -> bool:
	DirAccess.make_dir_recursive_absolute("user://prove_carriera/")
	var c := Car.new()
	c.percorso = "user://prove_carriera/nazioni.json"
	Salv.cancella(c.percorso)
	c.create("Prova Nazioni", 1, 41)
	var prima := {}
	for p: Dictionary in c.s.squad:
		prima[p.id] = Nazioni.di(p)
		check(not p.has("nazione") and not p.has("naz"), "%s: niente campo nazione" % p.name)
	var c2 := Car.new()
	c2.percorso = c.percorso
	check(c2.load(), "si ricarica")
	for p: Dictionary in c2.s.squad:
		eq(Nazioni.di(p), prima[p.id], "%s: stessa nazione dopo il caricamento" % p.name)
	c.reset()
	return done()


func test_nazione_del_telefono_e_campo_del_campione() -> bool:
	eq(Nazioni.dal_locale("it_IT"), "Italia", "it_IT")
	eq(Nazioni.dal_locale("pt_BR"), "Brasile", "pt_BR")
	eq(Nazioni.dal_locale("en-US"), "Stati Uniti", "en-US")
	eq(Nazioni.dal_locale("en_GB"), "Inghilterra", "en_GB")
	eq(Nazioni.dal_locale("ja"), "Giappone", "solo la lingua")
	eq(Nazioni.dal_locale("zh_CN"), Nazioni.RISERVA, "paese che non c'è: riserva")
	check(Nazioni.NAZIONI.has(Nazioni.dal_telefono()), "telefono: sempre una nazione")
	eq(Nazioni.di({"name": "L. Ferrante", "naz": "Senegal"}), "Senegal", "il campo vale prima del nome")
	eq(Nazioni.di({"name": "L. Ferrante", "naz": "Atlantide"}), Nazioni.dal_nome("L. Ferrante"), "campo non valido: dal nome")
	return done()


func test_ricomincia_tiene_la_nazione_del_campione() -> bool:
	var c := Carriera.new()
	c.percorso = "user://test_nazioni_campione.json"
	c.create("Prova", 1, 77)
	var ch := c.addChampion({"name": "Mario Rossi", "ruolo": "ATT", "look": {}, "num": 10})
	check(c.setNazione(ch.id, "Argentina"), "messa")
	check(not c.setNazione(ch.id, "Atlantide"), "nazione che non c'è: no")
	c.ricomincia()
	var nuovo: Variant = null
	for p: Dictionary in c.s.squad:
		if p.get("champ", false):
			nuovo = p
	eq(Nazioni.di(nuovo), "Argentina", "dopo Ricomincia da capo resta")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(c.percorso))
	return done()
