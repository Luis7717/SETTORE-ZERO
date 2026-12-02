# Equilibrio dei crediti (Luis 2026-12-01: "equilibra il gioco"): carriere nuove a 20 squadre, una stagione con
# risultati a caso secondo la forza, quanti crediti entrano (partite, premi, obiettivo, bonus giornaliero) e quanti
# pacchetti si possono aprire. Stampa una riga per divisione.
#   $G --headless --path godot -s res://tools/bilancio_crediti.gd
extends SceneTree

const CarrieraScript := preload("res://scripts/carriera/carriera.gd")
const Pacchetti := preload("res://scripts/carriera/pacchetti.gd")
const Salv := preload("res://scripts/carriera/salvataggio.gd")


func _initialize() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 3
	for d in [2, 1, 0]:
		var tot_inc := 0
		var tot_sti := 0
		var fine := 0
		var c := CarrieraScript.new()
		c.percorso = "user://bilancio.json"
		Salv.cancella(c.percorso)
		c.create("Bilancio", 2, 40 + d)
		if d < 2: # porta la squadra nella divisione d
			var altra: String = c.s.divs[d][0]
			c.s.divs[2].erase("me")
			c.s.divs[2].append(altra)
			c.s.divs[d].erase(altra)
			c.s.divs[d].append("me")
			c.newSeason(false)
		var soldi0 := int(c.s.money)
		var g := c.giornate()
		for i in g:
			var my := r.randi_range(0, 3)
			var op := r.randi_range(0, 2)
			var res := c.finishMatch(my, op)
			res = c.dopoPartita(res, {"gol_a": my, "gol_b": op, "me": 0})
			tot_inc += int(res.get("income", 0))
			tot_sti += int(res.get("wages", 0))
			if res.has("season"):
				fine = int(res.season.prize) + int(res.season.bonus)
		var bonus := 0
		for k in 38: # un accesso al giorno per 38 giorni (una partita al giorno)
			bonus += Pacchetti.ACCESSO_BASE + mini(Pacchetti.ACCESSO_MAX - Pacchetti.ACCESSO_BASE, Pacchetti.ACCESSO_PER_GIORNO * k)
		var netto := int(c.s.money) - soldi0
		print("bilancio div %d: %d giornate, incassi %d, stipendi %d, premi fine %d, netto stagione %d (+%d bonus 38 giorni) = %.1f bronzi / %.1f argenti / %.1f ori a stagione" % [d,
			g, tot_inc, tot_sti, fine, netto, bonus, (netto + bonus) / 120.0, (netto + bonus) / 350.0, (netto + bonus) / 900.0])
		c.reset()
	quit(0)
