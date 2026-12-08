# Pacchetti (Luis 2026-12-01: "metti il mercato da parte... coi crediti si aprono i pacchetti coi giocatori"; logica
# in scripts/carriera/pacchetti.gd). Al posto del Mercato nell'hub.
# - Negozio: crediti e rosa (quanti giocatori: nessun massimo), un riquadro per pacchetto (disegno, nome, cosa c'è dentro, "Apri · N crediti").
#   Il benvenuto (gratis) c'è finché non si apre. Apri = animazione (apertura_pacchetto.gd) sopra la schermata.
# - Dopo l'apertura (o riaprendo la schermata con un pacchetto non finito): le carte uscite, ognuna con Tieni
#   (entra in rosa) e Scarta (+crediti, secondo il livello; un secondo tocco conferma). "Tieni tutti" / "Scarta
#   tutti". Rosa piena = Tieni spento. Doppione di uno che ho già (stesso giocatore del catalogo): Potenzia (+1, +3,
#   +5 alla valutazione con 1, 3, 6 doppioni) o, al massimo, solo Scarta. Ogni 10° pacchetto di un tipo un giocatore
#   assicurato (scritta sotto il riquadro: "assicurato fra N"); il pacchetto Weekend solo sabato e domenica.
# - Probabilità (Luis 2026-12-03, "metti le probabilità dei pacchetti"): tasto "Probabilità" in ogni riquadro, apre
#   sotto la rarità di ogni carta (Pacchetti.probabilita), la probabilità di almeno un argento/oro/fuoriclasse e il
#   giocatore assicurato.
# - Compra crediti (Luis 2026-12-03, "metti anche l'acquisto di crediti con soldi veri, bilanciati"): tasto sotto i
#   crediti, apre le confezioni di Acquisti.PRODOTTI; il primo tocco sul prezzo chiede conferma, il secondo compra.
#   Per ora PROVA (nessun pagamento, scritto a schermo): il negozio vero si collega per l'uscita.
# arg (prove): {"apri": tipo} apre subito quel pacchetto senza animazione; {"probabilita": tipo} apre le probabilità
# di quel pacchetto; {"crediti": true} apre le confezioni di crediti.
extends MenuSchermata

const Pk := preload("res://scripts/carriera/pacchetti.gd")
const Apertura := preload("res://scripts/menu/apertura_pacchetto.gd")
const Acq := preload("res://scripts/carriera/acquisti.gd")
const StatG := preload("res://scripts/menu/statistiche_giocatore.gd")

const CARTA_W := 160.0
const PACCHETTO_W := 92.0

var apertura: Control = null      # velo dell'animazione mentre è aperto
var _conferma := -1               # indice della carta con lo scarto da confermare (-1 = nessuna)
var _k1 := 1
var _col: Array = []
var _prob := {}                   # tipo → true: probabilità aperte sotto quel pacchetto
var _crediti := false             # confezioni di crediti aperte
var _compra := ""                 # confezione col pagamento da confermare ("" = nessuna)
var _stat_velo: Control = null    # statistiche dettagliate di una carta uscita


func prepara() -> void:
	titolo = "Pacchetti"
	var s := stato()
	if not s.is_empty():
		var k := D.kit(s.get("kit", 1))
		_k1 = int(k[1])
		_col = [D.hex(int(k[1])), D.hex(int(k[2]))]
	if arg is Dictionary and arg.get("probabilita") is String:
		_prob[str(arg.probabilita)] = true
	if arg is Dictionary and bool(arg.get("crediti", false)):
		_crediti = true
	if arg is Dictionary and arg.get("apri") is String and not s.is_empty():
		Pk.apri(carriera(), str(arg.apri))
		arg = null


var _primo_riquadro := false   # guida dei menu: segni solo sul primo pacchetto


## guida dei menu: non con un pacchetto aperto da finire
func nome_guida() -> String:
	return "" if stato().is_empty() or not Pk.in_attesa(stato()).is_empty() else super()


## col benvenuto ancora da aprire la guida lo fa aprire e spiega le carte uscite (guida.gd PASSI_BENVENUTO)
func passi_guida(nome: String) -> Array:
	var s := stato()
	if not s.is_empty() and Pk.in_vendita(s).has("benvenuto"):
		return GuidaMenu.passi(s, nome, GuidaMenu.PASSI_BENVENUTO)
	return super(nome)


## durante l'animazione dell'apertura la guida aspetta
func guida_occupata() -> bool:
	return apertura != null and is_instance_valid(apertura)


func dopo_passo_guida(k: String) -> void:
	if k == "stat_gruppo":
		_chiudi_statistiche()


func costruisci() -> void:
	var s := stato()
	if s.is_empty():
		return
	if not Pk.in_attesa(s).is_empty():
		_costruisci_scelta(s)
		return
	_conferma = -1
	var testo_info: String
	if carriera().rosaInfinita: # carte infinite (Luis 2026-12-04): la rosa non ha un massimo
		testo_info = Lingua.t("[color=#4aeb9f][b]%s[/b][/color] · rosa [b]%d[/b]") % [D.fmt_money(float(s.money)), s.squad.size()]
	else:
		testo_info = Lingua.t("[color=#4aeb9f][b]%s[/b][/color] · rosa [b]%d/%d[/b]") % [D.fmt_money(float(s.money)), s.squad.size(), carriera().SQUAD_MAX]
	var info := U.bb(testo_info, 14, T.DIM)
	corpo.add_child(info)
	var nc := _negozio_crediti()
	nc.set_meta("guida", "crediti")
	corpo.add_child(nc)
	_primo_riquadro = true
	for tipo: String in Pk.in_vendita(s):
		corpo.add_child(_riquadro(tipo))
	corpo.add_child(U.paragrafo("Il mercato per ora è chiuso: i giocatori nuovi arrivano dai pacchetti. Quelli che non servono si scartano per crediti, di più per i più forti.", 12.5, T.DIM, T.PESO_MEDIO))


func _riquadro(tipo: String) -> Control:
	var info: Dictionary = Pk.TIPI[tipo]
	var carta := U.pannello("Carta")
	var riga := U.hbox(14)
	var dis := Control.new()
	dis.custom_minimum_size = Vector2(PACCHETTO_W, PACCHETTO_W * 240.0 / 170.0)
	dis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dis.draw.connect(func() -> void: Apertura.disegna_pacchetto(dis, Rect2(Vector2.ZERO, dis.size), tipo))
	riga.add_child(dis)
	var v := U.vbox(6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(U.testo(str(info.nome), 19, T.TXT, T.PESO_NERO))
	v.add_child(U.paragrafo(str(info.testo), 13, T.DIM, T.PESO_MEDIO))
	if not (info.get("assicurato", []) as Array).is_empty():
		var m := Pk.mancano(stato(), tipo)
		var da := int(info.assicurato[0][0])
		v.add_child(U.testo(Lingua.t("Assicurato da %d+ al prossimo!") % da if m == 1 else Lingua.t("Assicurato da %d+ fra %d pacchetti") % [da, m], 11.5, T.GOLD if m == 1 else T.DIM, T.PESO_MEDIO))
	var motivo := Pk.motivo(carriera(), tipo)
	var prezzo := "Gratis" if int(info.prezzo) == 0 else D.fmt_money(float(info.prezzo))
	var b := U.bottone(Lingua.t("Apri · %s") % prezzo, "" if motivo == "" else "BtnFantasma", _apri.bind(tipo), 44)
	b.set_meta("guida", "apri" if _primo_riquadro else "")
	b.disabled = motivo != ""
	v.add_child(b)
	if motivo != "" and motivo != "Finisci prima il pacchetto aperto":
		v.add_child(U.testo(motivo, 11.5, T.BAD, T.PESO_MEDIO))
	var aperto := bool(_prob.get(tipo, false))
	var pb := U.bottone("Probabilità ▴" if aperto else "Probabilità ▾", "BtnFantasma", _apri_prob.bind(tipo), 34)
	pb.set_meta("guida", "probabilita" if _primo_riquadro else "")
	carta.set_meta("guida", "pacchetto" if _primo_riquadro else "")
	_primo_riquadro = false
	v.add_child(pb)
	riga.add_child(v)
	if not aperto:
		carta.add_child(riga)
		return carta
	var col := U.vbox(10)
	col.add_child(riga)
	col.add_child(_probabilita(tipo))
	carta.add_child(col)
	return carta


func _apri_prob(tipo: String) -> void:
	_prob[tipo] = not bool(_prob.get(tipo, false))
	ridisegna()


## percentuale leggibile: sotto il 10% con un decimale (0,4%), sopra intera; virgola o punto secondo la lingua
static func _pct(x: float) -> String:
	var t := ("%.1f%%" % (x * 100.0)) if x < 0.1 else ("%d%%" % roundi(x * 100.0))
	return t if Lingua.migliaia() == "," else t.replace(".", ",")


const COLORI_RARITA := {"bronzo": "#d79a5a", "argento": "#c9d3e0", "oro": "#ffd23f", "fuoriclasse": "#c77dff"}


## riga "Bronzo 96% · Argento 4%" di una carta (solo le rarità possibili)
static func _riga_rarita(pr: Dictionary) -> String:
	var pezzi: Array = []
	for k: String in ["bronzo", "argento", "oro", "fuoriclasse"]:
		if float(pr.get(k, 0.0)) > 0.0:
			pezzi.append("[color=%s][b]%s[/b][/color] %s" % [COLORI_RARITA[k], U.esc(Lingua.t(str(Pk.NOMI_RARITA[k]))), _pct(float(pr[k]))])
	return " · ".join(pezzi)


## riquadro delle probabilità del pacchetto: rarità di ogni carta (quelle uguali insieme), almeno una carta di ogni
## rarità, giocatore assicurato
func _probabilita(tipo: String) -> Control:
	var pr := Pk.probabilita(tipo)
	var v := U.vbox(6)
	v.add_child(U.testo("PROBABILITÀ", 11.5, T.DIM, T.PESO_NERO))
	var carte: Array = pr.carte
	var i := 0
	while i < carte.size():
		var j := i
		while j + 1 < carte.size() and carte[j + 1] == carte[i]:
			j += 1
		var chi := Lingua.t("Ogni carta") if i == 0 and j == carte.size() - 1 else (Lingua.t("Carta %d") % (i + 1) if i == j else Lingua.t("Carte %d-%d") % [i + 1, j + 1])
		var testa := Lingua.t("%s (valutazione %d-%d):") % [chi, int(carte[i].min), int(carte[i].max)]
		v.add_child(U.bb("[b]%s[/b] %s" % [U.esc(testa), _riga_rarita(carte[i])], 12.5, T.TXT))
		i = j + 1
	var almeno: Array = []
	for k: String in ["argento", "oro", "fuoriclasse"]:
		var x := float(pr.almeno[k])
		if x > 0.0:
			almeno.append(Lingua.t("almeno un %s: %s") % [Lingua.t(str(Pk.NOMI_RARITA[k])).to_lower(), _pct(x)])
	if not almeno.is_empty():
		v.add_child(U.paragrafo(Lingua.t("In un pacchetto: %s") % ", ".join(almeno), 12, T.DIM, T.PESO_MEDIO))
	var ass: Array = pr.assicurato
	if not ass.is_empty():
		v.add_child(U.paragrafo(Lingua.t("Ogni %d pacchetti di questo tipo uno ha un giocatore assicurato da %d a %d.") % [Pk.OGNI, int(ass[0][0]), int(ass[0][1])], 12, T.DIM, T.PESO_MEDIO))
	return v


# ---------------------------------------------------------------- crediti con soldi veri (Acquisti)
func _negozio_crediti() -> Control:
	var carta := U.pannello("Carta")
	var v := U.vbox(8)
	v.add_child(U.bottone("Compra crediti ▴" if _crediti else "Compra crediti ▾", "" if not _crediti else "BtnFantasma", _apri_crediti, 42))
	if _crediti:
		if Acq.PROVA:
			v.add_child(U.paragrafo("Versione di prova: nessun pagamento, i crediti arrivano subito. Nel gioco sull'App Store qui si pagherà davvero.", 12, T.GOLD, T.PESO_MEDIO))
		for p: Dictionary in Acq.PRODOTTI:
			v.add_child(_confezione(p))
	carta.add_child(v)
	return carta


func _confezione(p: Dictionary) -> Control:
	var riga := U.hbox(10)
	var testi := U.vbox(2)
	testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testi.add_child(U.testo(D.fmt_money(float(p.crediti)), 16, T.TXT, T.PESO_NERO))
	if int(p.bonus) > 0:
		testi.add_child(U.testo(Lingua.t("+%d%% di crediti in più") % int(p.bonus), 11.5, Color("#4aeb9f"), T.PESO_MEDIO))
	riga.add_child(testi)
	var prezzo := Acq.prezzo_prova(p)
	var conferma := _compra == str(p.id)
	var b := U.bottone(Lingua.t("Conferma %s") % prezzo if conferma else prezzo, "" if conferma else "BtnFantasma", _compra_tocco.bind(str(p.id)), 40)
	b.custom_minimum_size.x = 132
	riga.add_child(b)
	return riga


func _apri_crediti() -> void:
	_crediti = not _crediti
	_compra = ""
	ridisegna()


## primo tocco: chiede conferma; secondo: compra (in prova accredita subito)
func _compra_tocco(id: String) -> void:
	if _compra != id:
		_compra = id
		ridisegna()
		return
	_compra = ""
	var cr := Acq.accredita(carriera(), id)
	if cr > 0:
		toast(Lingua.t("+%s: grazie!") % D.fmt_money(float(cr)))
	ridisegna()


## compra e apre il pacchetto con l'animazione; finita l'animazione si sceglie Tieni / Scarta
func _apri(tipo: String) -> void:
	var c := carriera()
	var lista := Pk.apri(c, tipo)
	if lista.is_empty():
		toast(Pk.motivo(c, tipo))
		return
	var ovr: Array = lista.map(func(p: Dictionary) -> int: return int(c.overall(p)))
	apertura = Apertura.nuova(lista, ovr, tipo, _col, _k1, bool(stato().get("settings", {}).get("vibra", true)))
	add_child(apertura)
	apertura.finita.connect(func() -> void:
		apertura = null
		ridisegna())
	ridisegna()


# ---------------------------------------------------------------- Tieni / Scarta
func _costruisci_scelta(s: Dictionary) -> void:
	var c := carriera()
	var lista := Pk.in_attesa(s)
	var piena: bool = c.rosaPiena()
	var tipo := Pk.tipo_in_attesa(s)
	var nome_tipo := str(Pk.TIPI.get(tipo, {}).get("nome", ""))
	if c.rosaInfinita: # carte infinite: chi si tiene va in panchina se c'è posto, sennò in tribuna
		corpo.add_child(U.bb(Lingua.t("Pacchetto [b]%s[/b] · rosa [b]%d[/b]") % [nome_tipo, s.squad.size()], 14, T.DIM))
	else:
		corpo.add_child(U.bb(Lingua.t("Pacchetto [b]%s[/b] · rosa [b]%d/%d[/b]%s") % [nome_tipo, s.squad.size(), c.SQUAD_MAX,
			" · [color=#ff7079]piena: scarta qualcuno[/color]" if piena else ""], 14, T.DIM))
	var tutti := U.hbox(8)
	var tt := U.bottone("Tieni tutti", "", _tieni_tutti, 42)
	tt.set_meta("guida", "tieni_tutti")
	tt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var nuovi := lista.filter(func(q: Dictionary) -> bool: return Pk.stato_carta(c, q) == "nuovo").size()
	tt.disabled = nuovi == 0 or (not c.rosaInfinita and s.squad.size() + nuovi > c.SQUAD_MAX)
	var tot := 0
	for p: Dictionary in lista:
		tot += Pk.scarto(c, p)
	var st := U.bottone(Lingua.t("Conferma: scarta tutti +%d") % tot if _conferma == 999 else Lingua.t("Scarta tutti +%d") % tot, "BtnFantasma", _scarta_tutti, 42)
	st.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tutti.add_child(tt)
	tutti.add_child(st)
	corpo.add_child(tutti)
	var g := U.griglia(2, 10, 14)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for i in lista.size():
		g.add_child(_carta_scelta(lista[i], i, piena))
	corpo.add_child(g)


func _carta_scelta(p: Dictionary, i: int, piena: bool) -> Control:
	var c := carriera()
	var o := int(c.overall(p))
	var v := U.vbox(6)
	var carta := MenuCartaFut.nuova(p, o, Pk.rarita(o), _col, _k1, CARTA_W)
	carta.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var primo := i == 0   # guida dei menu: segni solo sulla prima carta
	carta.set_meta("guida", "carta" if primo else "")
	v.add_child(carta)
	v.add_child(U.testo(Lingua.t("%s · %d anni") % [D.ruolo_testo(p), int(p.age)], 11.5, T.DIM, T.PESO_MEDIO, HORIZONTAL_ALIGNMENT_CENTER))
	if p.get("assicurato", false):
		v.add_child(U.testo("★ ASSICURATO", 11.5, T.GOLD, T.PESO_NERO, HORIZONTAL_ALIGNMENT_CENTER))
	var st := Pk.stato_carta(c, p)
	if st == "nuovo":
		var tieni := U.bottone("Tieni", "", _tieni.bind(i), 40)
		tieni.set_meta("guida", "tieni" if primo else "")
		tieni.disabled = piena
		v.add_child(tieni)
	else:
		var g: Dictionary = Pk.gemello(c, p)
		var d := int(g.get("doppi", 0))
		if st == "potenzia":
			var manca := Pk.doppi_al_prossimo(d)
			var dopo := Pk.bonus_doppi(d + 1) - Pk.bonus_doppi(d)
			v.add_child(U.testo(Lingua.t("Doppione: %s") % (Lingua.t("+%d valutazione") % dopo if manca == 1 else Lingua.t("ancora %d per salire") % manca), 11.5, Color("#4aeb9f"), T.PESO_MEDIO, HORIZONTAL_ALIGNMENT_CENTER))
			v.add_child(U.bottone("Potenzia", "", _potenzia.bind(i), 40))
		else:
			v.add_child(U.testo("Doppione al massimo (+5)", 11.5, T.DIM, T.PESO_MEDIO, HORIZONTAL_ALIGNMENT_CENTER))
	var cr := Pk.scarto(c, p)
	var sc := U.bottone(Lingua.t("Conferma +%d") % cr if _conferma == i else Lingua.t("Scarta +%d") % cr, "BtnFantasma", _scarta.bind(i), 40)
	sc.set_meta("guida", "scarta" if primo else "")
	v.add_child(sc)
	# statistiche dettagliate della carta (Luis 2026-12-08: la guida col benvenuto spiega anche le statistiche)
	var stb := U.bottone("Statistiche", "BtnFantasma", _apri_statistiche.bind(i), 36)
	stb.set_meta("guida", "statistiche" if primo else "")
	v.add_child(stb)
	v.custom_minimum_size.x = CARTA_W
	return v


func _apri_statistiche(i: int) -> void:
	_chiudi_statistiche()
	var lista := Pk.in_attesa(stato())
	if i < 0 or i >= lista.size():
		return
	var p: Dictionary = lista[i]
	_stat_velo = StatG.vista(p, int(carriera().overall(p)), _col, _k1, sicura, _chiudi_statistiche)
	var griglie := _stat_velo.find_children("*", "GridContainer", true, false)
	if not griglie.is_empty() and (griglie[0] as Node).get_child_count() > 0:
		(griglie[0] as Node).get_child(0).set_meta("guida", "stat_gruppo")
	add_child(_stat_velo)


func _chiudi_statistiche() -> void:
	if _stat_velo != null and is_instance_valid(_stat_velo):
		_stat_velo.queue_free()
	_stat_velo = null


func _tieni(i: int) -> void:
	_conferma = -1
	var err := Pk.tieni(carriera(), i)
	if err != "":
		toast(err)
		return
	ridisegna()


func _potenzia(i: int) -> void:
	_conferma = -1
	var p: Dictionary = Pk.in_attesa(stato())[i]
	var g: Dictionary = Pk.gemello(carriera(), p)
	var prima := int(carriera().overall(g))
	var err := Pk.potenzia(carriera(), i)
	if err != "":
		toast(err)
		return
	var dopo := int(carriera().overall(g))
	toast(Lingua.t("%s potenziato: %d → %d") % [str(g.name), prima, dopo] if dopo > prima else Lingua.t("%s: doppione segnato") % str(g.name))


func _scarta(i: int) -> void:
	if _conferma != i:
		_conferma = i
		ridisegna()
		return
	_conferma = -1
	var cr := Pk.scarta_nuovo(carriera(), i)
	toast(Lingua.t("Scartato: +%d crediti") % cr)


func _tieni_tutti() -> void:
	_conferma = -1
	# tiene i nuovi, potenzia i doppioni che possono salire; quelli al massimo restano da scartare
	var k := 0
	while k < Pk.in_attesa(stato()).size():
		var p: Dictionary = Pk.in_attesa(stato())[k]
		var st := Pk.stato_carta(carriera(), p)
		var err := ""
		if st == "nuovo":
			err = Pk.tieni(carriera(), k)
		elif st == "potenzia":
			err = Pk.potenzia(carriera(), k)
		else:
			k += 1
			continue
		if err != "":
			toast(err)
			ridisegna()
			return
	if Pk.in_attesa(stato()).is_empty():
		toast("Tutti presi")
	else:
		ridisegna()


func _scarta_tutti() -> void:
	if _conferma != 999:
		_conferma = 999
		ridisegna()
		return
	_conferma = -1
	var tot := 0
	while not Pk.in_attesa(stato()).is_empty():
		tot += Pk.scarta_nuovo(carriera(), 0)
	toast(Lingua.t("Scartati: +%d crediti") % tot)
