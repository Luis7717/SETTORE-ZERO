# Pacchetti (Luis 2026-12-01: "metti il mercato da parte... coi crediti si aprono i pacchetti coi giocatori"; logica
# in scripts/carriera/pacchetti.gd). Al posto del Mercato nell'hub.
# - Negozio: crediti e rosa (N/24), un riquadro per pacchetto (disegno, nome, cosa c'è dentro, "Apri · N crediti").
#   Il benvenuto (gratis) c'è finché non si apre. Apri = animazione (apertura_pacchetto.gd) sopra la schermata.
# - Dopo l'apertura (o riaprendo la schermata con un pacchetto non finito): le carte uscite, ognuna con Tieni
#   (entra in rosa) e Scarta (+crediti, secondo il livello; un secondo tocco conferma). "Tieni tutti" / "Scarta
#   tutti". Rosa piena = Tieni spento. Doppione di uno che ho già (stesso giocatore del catalogo): Potenzia (+1, +3,
#   +5 alla valutazione con 1, 3, 6 doppioni) o, al massimo, solo Scarta. Ogni 10° pacchetto di un tipo un giocatore
#   assicurato (scritta sotto il riquadro: "assicurato fra N"); il pacchetto Weekend solo sabato e domenica.
# arg (prove): {"apri": tipo} apre subito quel pacchetto senza animazione.
extends MenuSchermata

const Pk := preload("res://scripts/carriera/pacchetti.gd")
const Apertura := preload("res://scripts/menu/apertura_pacchetto.gd")

const CARTA_W := 160.0
const PACCHETTO_W := 92.0

var apertura: Control = null      # velo dell'animazione mentre è aperto
var _conferma := -1               # indice della carta con lo scarto da confermare (-1 = nessuna)
var _k1 := 1
var _col: Array = []


func prepara() -> void:
	titolo = "Pacchetti"
	var s := stato()
	if not s.is_empty():
		var k := D.kit(s.get("kit", 1))
		_k1 = int(k[1])
		_col = [D.hex(int(k[1])), D.hex(int(k[2]))]
	if arg is Dictionary and arg.get("apri") is String and not s.is_empty():
		Pk.apri(carriera(), str(arg.apri))
		arg = null


func costruisci() -> void:
	var s := stato()
	if s.is_empty():
		return
	if not Pk.in_attesa(s).is_empty():
		_costruisci_scelta(s)
		return
	_conferma = -1
	var info := U.bb("[color=#4aeb9f][b]%s[/b][/color] · rosa [b]%d/%d[/b]" % [D.fmt_money(float(s.money)), s.squad.size(), carriera().SQUAD_MAX], 14, T.DIM)
	corpo.add_child(info)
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
		v.add_child(U.testo("Assicurato da %d+ al prossimo!" % da if m == 1 else "Assicurato da %d+ fra %d pacchetti" % [da, m], 11.5, T.GOLD if m == 1 else T.DIM, T.PESO_MEDIO))
	var motivo := Pk.motivo(carriera(), tipo)
	var prezzo := "Gratis" if int(info.prezzo) == 0 else D.fmt_money(float(info.prezzo))
	var b := U.bottone("Apri · %s" % prezzo, "" if motivo == "" else "BtnFantasma", _apri.bind(tipo), 44)
	b.disabled = motivo != ""
	v.add_child(b)
	if motivo != "" and motivo != "Finisci prima il pacchetto aperto":
		v.add_child(U.testo(motivo, 11.5, T.BAD, T.PESO_MEDIO))
	riga.add_child(v)
	carta.add_child(riga)
	return carta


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
	var piena: bool = s.squad.size() >= c.SQUAD_MAX
	var tipo := Pk.tipo_in_attesa(s)
	corpo.add_child(U.bb("Pacchetto [b]%s[/b] · rosa [b]%d/%d[/b]%s" % [str(Pk.TIPI.get(tipo, {}).get("nome", "")), s.squad.size(), c.SQUAD_MAX,
		" · [color=#ff7079]piena: scarta qualcuno[/color]" if piena else ""], 14, T.DIM))
	var tutti := U.hbox(8)
	var tt := U.bottone("Tieni tutti", "", _tieni_tutti, 42)
	tt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var nuovi := lista.filter(func(q: Dictionary) -> bool: return Pk.stato_carta(c, q) == "nuovo").size()
	tt.disabled = nuovi == 0 or s.squad.size() + nuovi > c.SQUAD_MAX
	var tot := 0
	for p: Dictionary in lista:
		tot += Pk.scarto(c, p)
	var st := U.bottone("Conferma: scarta tutti +%d" % tot if _conferma == 999 else "Scarta tutti +%d" % tot, "BtnFantasma", _scarta_tutti, 42)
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
	v.add_child(carta)
	v.add_child(U.testo("%s · %d anni" % [D.ruolo_testo(p), int(p.age)], 11.5, T.DIM, T.PESO_MEDIO, HORIZONTAL_ALIGNMENT_CENTER))
	if p.get("assicurato", false):
		v.add_child(U.testo("★ ASSICURATO", 11.5, T.GOLD, T.PESO_NERO, HORIZONTAL_ALIGNMENT_CENTER))
	var st := Pk.stato_carta(c, p)
	if st == "nuovo":
		var tieni := U.bottone("Tieni", "", _tieni.bind(i), 40)
		tieni.disabled = piena
		v.add_child(tieni)
	else:
		var g: Dictionary = Pk.gemello(c, p)
		var d := int(g.get("doppi", 0))
		if st == "potenzia":
			var manca := Pk.doppi_al_prossimo(d)
			var dopo := Pk.bonus_doppi(d + 1) - Pk.bonus_doppi(d)
			v.add_child(U.testo("Doppione: %s" % ("+%d valutazione" % dopo if manca == 1 else "ancora %d per salire" % manca), 11.5, Color("#4aeb9f"), T.PESO_MEDIO, HORIZONTAL_ALIGNMENT_CENTER))
			v.add_child(U.bottone("Potenzia", "", _potenzia.bind(i), 40))
		else:
			v.add_child(U.testo("Doppione al massimo (+5)", 11.5, T.DIM, T.PESO_MEDIO, HORIZONTAL_ALIGNMENT_CENTER))
	var cr := Pk.scarto(c, p)
	v.add_child(U.bottone("Conferma +%d" % cr if _conferma == i else "Scarta +%d" % cr, "BtnFantasma", _scarta.bind(i), 40))
	v.custom_minimum_size.x = CARTA_W
	return v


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
	toast("%s potenziato: %d → %d" % [str(g.name), prima, dopo] if dopo > prima else "%s: doppione segnato" % str(g.name))


func _scarta(i: int) -> void:
	if _conferma != i:
		_conferma = i
		ridisegna()
		return
	_conferma = -1
	var cr := Pk.scarta_nuovo(carriera(), i)
	toast("Scartato: +%d crediti" % cr)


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
	toast("Scartati: +%d crediti" % tot)
