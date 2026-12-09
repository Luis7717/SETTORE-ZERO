# CPU che pressa il portatore della persona (Luis 2026-12-09, "i difensori restano indietro e non pressano il
# portatore, come mai?"): il pressatore si sceglie prima tra chi sta tra il portatore e la porta della CPU (chi è già
# alle sue spalle conta PRESS_DIETRO_PEN m in più) e, se è lontano più di PRESS_CORSA_M, gli va incontro di corsa.
# Senza "rifiniture" (confronti col JS) come prima: il più vicino.
extends "test_base.gd"


## portatore della persona a centrocampo che va verso la porta della CPU (+y); un avversario alle sue spalle a 3 m e
## uno davanti a 9 m, gli altri lontani. Ritorna [m, portatore, dietro, davanti]
func scena(rif: bool) -> Array:
	var m := H.scene(1, [true, false])
	m.rifiniture = rif
	var c: R.Player = m.team(0)[9]
	H.wake(c, 0.0, 0.0)
	H.give(m, c)
	c.vy = 5.0
	var dietro: R.Player = m.team(1)[6]
	var davanti: R.Player = m.team(1)[3]
	H.wake(dietro, 1.0, -3.0)
	H.wake(davanti, 2.0, 9.0)
	for o: R.Player in m.team(1):
		if o != dietro and o != davanti and o.pos != "P":
			H.wake(o, o.x, 30.0)
	m.computeChasers()
	return [m, c, dietro, davanti]


func test_pressa_chi_sta_tra_il_portatore_e_la_porta() -> bool:
	var a := scena(true)
	var m: SimMatchScript = a[0]
	eq(m.presser[1], a[3], "pressa quello davanti, non quello già saltato")
	m.step(DT)
	var d: R.Player = a[3]
	check(d.sprint, "lontano più di PRESS_CORSA_M: gli va incontro di corsa")
	check(d.ty < 9.0, "va verso il portatore")
	var b := scena(false)
	eq((b[0] as SimMatchScript).presser[1], b[2], "senza rifiniture: il più vicino come prima")
	return done()
