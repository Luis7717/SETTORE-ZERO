# Foto dell'apertura di un pacchetto (scripts/menu/apertura_pacchetto.gd) a istanti fissi, per controllarla a
# schermo. Serve la finestra (no --headless):
#   $G --path godot -s res://tools/foto_pacchetto.gd -- --cartella=CARTELLA [--ovr=88] [--tipo=campioni]
# Il pacchetto ha 2 giocatori veri (Pacchetti.apri su una carriera di prova) con valutazione --ovr per il primo e
# 60 per il secondo; foto ogni --ogni secondi (predefinito 0,5) fino alla carta girata, poi il secondo giocatore.
extends SceneTree

const CarrieraScript := preload("res://scripts/carriera/carriera.gd")
const Pk := preload("res://scripts/carriera/pacchetti.gd")
const Apertura := preload("res://scripts/menu/apertura_pacchetto.gd")

var opz := {}


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			opz[a.substr(2, a.find("=") - 2)] = a.substr(a.find("=") + 1)
	create_timer(90.0).timeout.connect(func() -> void: print("foto_pacchetto: tempo scaduto"); quit(1))
	_via.call_deferred()


func _via() -> void:
	print("foto_pacchetto: via")
	root.size = Vector2i(390, 844)
	var cartella := str(opz.get("cartella", "user://foto_pacchetto"))
	DirAccess.make_dir_recursive_absolute(cartella)
	var c := CarrieraScript.new()
	c.percorso = "user://foto_pacchetto.json"
	c.create("Foto", 3, 9)
	c.s.money = 99999
	var lista := Pk.apri(c, str(opz.get("tipo", "campioni")))
	var ovr := [int(opz.get("ovr", "88")), 60]
	var fondo := Control.new()
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.theme = load("res://assets/tema/tema.tres")
	root.add_child(fondo)
	var a: Control = Apertura.nuova(lista.slice(0, 2), ovr, str(opz.get("tipo", "campioni")), ["#c8102e", "#ffffff"], 0xc8102e, false)
	fondo.add_child(a)
	var ogni := float(opz.get("ogni", "0.5"))
	var n := 0
	await _aspetta(0.6)
	await _foto(cartella, n, "pacchetto"); n += 1
	a.tocco()
	for giocatore in 2:
		var giri := 0
		while giri < 40:
			await _aspetta(ogni)
			await _foto(cartella, n, "g%d" % giocatore); n += 1
			giri += 1
			if a._atterrata and a._t > float(a._piano.atterra) + 0.8:
				break
		a.tocco()
	c.reset()
	quit()


func _aspetta(s: float) -> void:
	await create_timer(s).timeout


func _foto(cartella: String, n: int, nome: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("%s/%02d_%s.png" % [cartella, n, nome])
