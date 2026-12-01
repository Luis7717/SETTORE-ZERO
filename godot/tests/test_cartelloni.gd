# Sponsor dei cartelloni (Luis 2026-12-01: "tra gli sponsor che appaiono più spesso metti Creabox"): un giro su due è
# Creabox, sempre a pieno (mai nel giro a mosaico), gli altri 15 passano tutti.
extends "test_base.gd"

const Cart := preload("res://scripts/stadio/cartelloni.gd")


func test_creabox_un_giro_su_due() -> bool:
	eq(String(Cart.MARCHI[Cart.CREABOX][0]), "CREABOX", "riga di Creabox")
	eq(Cart.MARCHI.size(), 16, "sempre 16 righe (texture 1024×1024)")
	var suoi := 0
	var altri := {}
	for k in 60:
		var r := Cart.riga_del_giro(k)
		check(r >= 0 and r < 16, "riga valida")
		if r == Cart.CREABOX:
			suoi += 1
			check(k % 4 != 3, "Creabox mai nel giro a mosaico")
		else:
			altri[r] = true
	eq(suoi, 30, "Creabox metà dei giri")
	eq(altri.size(), 15, "gli altri 15 sponsor passano tutti")
	return done()
