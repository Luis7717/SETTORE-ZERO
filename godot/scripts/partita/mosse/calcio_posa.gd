# Postura dei calci (Luis 2026-12-04, "migliora le animazioni di tiro"): conti puri, senza scheletro, usati da
# figura_mocap.gd (quale clip, quale stile) e da figura.gd (ritocchi sopra la clip mocap). Il motore non cambia: la
# vista guarda il calcio che il motore ha già fatto (tipo, velocità, effetto, altezza del pallone) e sceglie la posa.
#
# Stili (stile_calcio):
#   collo     tiro dritto di collo pieno (anche il tiro dritto alto): ginocchio sopra il pallone, busto avanti nel
#             tiro teso e un po' indietro in quello che sale, braccio opposto largo, accompagnamento alto
#   giro      tiro a giro d'interno: clip a metà tra collo e piatto (piede girato ~60° invece di 44° o 90°), corpo
#             aperto (bacino e busto girati verso il piede che calcia), busto indietro e lontano dal pallone,
#             accompagnamento che attraversa il corpo, braccio opposto largo
#   rasoterra tiro di precisione di piatto: busto sopra il pallone
#   piatto    passaggio di piatto (e tiro col corpo girato): clip piatto così com'è
#   lancio    lancio e cross: collo, busto indietro, accompagnamento un po' attraverso il corpo
#   volo      al volo / mezza girata (pallone tra VOLO_DA e HEAD_H): gamba alzata di lato fino al pallone (anca
#             aperta), busto inclinato dall'altra parte, si gira sul piede d'appoggio
#   rigore    clip del rigore (con la rincorsa)
# Fonti (numeri ripresi qui sotto): Lees et al. 2010 "The biomechanics of kicking in soccer: a review"; Kellis & Katis
# 2007 (J Sports Sci Med 6:154); Alcock et al. 2012 "Curve and instep kick kinematics in elite female footballers";
# Langhout 2015 (fasi del collo pieno); Scurr & Hall 2009 (rigore); manuale US Youth Soccer 2017 (volo, cross, pallonetto).
extends RefCounted

const HEAD_H := 1.3            # pallone sopra = colpo di testa (come figura.gd)
const VOLO_DA := 0.42          # m: pallone (sotto) più alto di così al calcio = al volo (motore: VOLLEY_LO 0,5)
const TIRO_GIRATO := deg_to_rad(90.0)
const PIATTO_VH := 0.3         # tiro che non sale (m/s verso l'alto) = rasoterra di piatto (Luis 2026-12-01)
const GIRO_CURL := 0.5         # effetto (m/s²) sopra = tiro a giro
# miscela della clip del tiro a giro: quanto piatto sopra il collo (0 = collo, 1 = piatto). Collo pieno 44° di piede
# girato, curva 60°, piatto ~90° (Alcock 2012): (60 − 44) / (90 − 44) ≈ 0,35
const GIRO_PIATTO := 0.35

# tempi (s di clip rispetto al contatto, u = t − contatto): i ritocchi entrano durante la carica (lo slancio indietro
# della gamba dura ~0,11 s e la carica del ginocchio ~0,07, Langhout 2015) e restano nell'accompagnamento (~0,15 s)
const RIT_DA := -0.28          # da qui entrano ...
const RIT_PIENO := -0.08       # ... e sono pieni dalla carica del ginocchio ...
const RIT_TIENI := 0.22        # ... fino a fine accompagnamento ...
const RIT_A := 0.55            # ... poi escono

# tiro a giro (Alcock 2012, destro: bacino girato 26° contro 8° del collo, busto 28° contro 14°, busto indietro 11°
# contro 6°; il piede attraversa la linea del tiro a 28° contro 9°)
const GIRO_APERTO := deg_to_rad(16.0)      # giro in più del corpo verso il piede che calcia
const GIRO_INDIETRO := deg_to_rad(6.0)     # busto più indietro
const GIRO_LONTANO := deg_to_rad(9.0)      # busto inclinato verso il piede d'appoggio (lontano dal pallone)
const GIRO_ATTRAVERSO := deg_to_rad(24.0)  # accompagnamento: la coscia passa davanti al corpo verso l'altro lato
# braccio opposto (Lees 2010: spalla aperta 42-48° al contatto, poi tirato davanti): rad in più sulla clip
const BRACCIO_COLLO := deg_to_rad(16.0)
const BRACCIO_GIRO := deg_to_rad(26.0)
# collo pieno (Lees 2010: busto da 0 a 17° indietro al contatto; il tiro teso col ginocchio sopra il pallone)
const COLLO_AVANTI := deg_to_rad(7.0)      # tiro teso (pallone che sale piano): busto un po' avanti
const COLLO_INDIETRO := deg_to_rad(9.0)    # tiro che sale tanto: busto indietro
const SALITA_TESA := 0.12                  # rad di salita del pallone: sotto = teso
const SALITA_ALTA := 0.35                  # sopra = sale tanto
const RASO_AVANTI := deg_to_rad(8.0)       # rasoterra di piatto: busto sopra il pallone
const LANCIO_INDIETRO := deg_to_rad(10.0)  # lancio e cross: busto indietro sotto il pallone
const LANCIO_ATTRAVERSO := deg_to_rad(12.0)
# al volo (manuale US Youth Soccer: busto inclinato sopra la gamba d'appoggio, quasi orizzontale nella girata; gamba
# alzata dall'anca; Iitake & Nunome 2025: al volo all'altezza dell'anca)
const VOLO_BUSTO := deg_to_rad(24.0)       # busto inclinato lontano dal pallone (al massimo)
const VOLO_ANCA_MAX := deg_to_rad(80.0)    # apertura dell'anca al massimo
const VOLO_DA_U := -0.24                   # la gamba sale da qui ...
const VOLO_A_U := 0.3                      # ... e scende entro qui
const ANCA_H := 0.95           # m del modello: altezza dell'anca in corsa
const GAMBA_L := 0.88          # m del modello: dall'anca alla punta del piede (gamba quasi tesa al volo)
const PIEDE_CLIP_H := 0.13     # m del modello: punta del piede nella clip al contatto (pallone a terra)


## stile del calcio dal motore: tipo del calcio (ground/loft/shot), angolo tra lo sguardo e il pallone calciato (rad),
## velocità verso l'alto e orizzontale del pallone, effetto (m/s²), altezza del pallone prima del calcio, ripresa
static func stile_calcio(tk: String, a: float, vh: float, v: float, curl: float, h_prima: float, ripresa: String) -> String:
	if ripresa == "throw":
		return "rimessa"
	if ripresa == "penalty":
		return "rigore"
	if h_prima >= VOLO_DA and h_prima < HEAD_H and ripresa == "":
		return "volo"
	if tk == "ground" or (tk == "shot" and absf(a) > TIRO_GIRATO):
		return "piatto"
	if tk == "loft":
		return "lancio"
	if tk == "shot":
		if curl > GIRO_CURL:
			return "giro"
		if vh < PIATTO_VH:
			return "rasoterra"
		return "collo"
	return "collo"


## clip mocap (senza il piede) e miscela col piatto (0..1) per lo stile
static func clip_di(stile: String) -> Array:
	match stile:
		"piatto", "rasoterra":
			return ["piatto", 0.0]
		"giro":
			return ["collo", GIRO_PIATTO]
		"rimessa":
			return ["rimessa", 0.0]
		"rigore":
			return ["rigore1", 0.0]
	return ["collo", 0.0]


## peso dei ritocchi a u = t − contatto (0..1, dolce, continuo)
static func busta(u: float) -> float:
	if u <= RIT_DA or u >= RIT_A:
		return 0.0
	if u < RIT_PIENO:
		return smoothstep(RIT_DA, RIT_PIENO, u)
	if u <= RIT_TIENI:
		return 1.0
	return 1.0 - smoothstep(RIT_TIENI, RIT_A, u)


## ritocchi sopra la clip (rad; segni per un destro, il mancino li specchia chi li applica):
##   giro    giro in più del corpo (> 0 = verso destra, il lato del piede che calcia)
##   avanti  busto in avanti (< 0 = indietro)
##   lato    busto inclinato verso sinistra (lontano dal pallone per un destro)
##   coscia  coscia che calcia verso l'altro lato (attraversa il corpo)
##   braccio braccio opposto più largo
##   anca    apertura dell'anca della gamba che calcia (al volo)
## u = t − contatto (s di clip); salita = angolo del pallone sopra l'orizzonte (rad); hv = altezza del contatto al volo
## (m del modello, centro del pallone)
static func ritocchi(stile: String, u: float, salita: float, hv: float) -> Dictionary:
	var r := {"giro": 0.0, "avanti": 0.0, "lato": 0.0, "coscia": 0.0, "braccio": 0.0, "anca": 0.0}
	var w := busta(u)
	if w <= 0.0 and stile != "volo":
		return r
	var dopo := smoothstep(0.0, 0.12, u) * w   # solo nell'accompagnamento
	match stile:
		"collo":
			var k := smoothstep(SALITA_TESA, SALITA_ALTA, salita)
			r.avanti = lerpf(COLLO_AVANTI, -COLLO_INDIETRO, k) * w
			r.braccio = BRACCIO_COLLO * w
		"giro":
			r.giro = GIRO_APERTO * w
			r.avanti = -GIRO_INDIETRO * w
			r.lato = GIRO_LONTANO * w
			r.coscia = GIRO_ATTRAVERSO * dopo
			r.braccio = BRACCIO_GIRO * w
		"rasoterra":
			r.avanti = RASO_AVANTI * w
			r.braccio = BRACCIO_COLLO * 0.6 * w
		"lancio":
			r.avanti = -LANCIO_INDIETRO * w
			r.coscia = LANCIO_ATTRAVERSO * dopo
			r.braccio = BRACCIO_COLLO * w
		"volo":
			var wv := volo_peso(u)
			var anca := volo_anca(hv)
			r.anca = anca * wv
			r.lato = minf(VOLO_BUSTO, anca * 0.4) * wv
			r.braccio = BRACCIO_GIRO * wv
	return r


## al volo: la gamba sale prima del contatto e scende nell'accompagnamento
static func volo_peso(u: float) -> float:
	if u <= VOLO_DA_U or u >= VOLO_A_U:
		return 0.0
	if u < 0.0:
		return smoothstep(VOLO_DA_U, 0.0, u)
	return 1.0 - smoothstep(0.08, VOLO_A_U, u)


## apertura dell'anca che porta la punta del piede all'altezza hv (m del modello) con la gamba quasi tesa: angolo
## della gamba dalla verticale che serve meno quello che ha già nella clip al contatto (piede a PIEDE_CLIP_H)
static func volo_anca(hv: float) -> float:
	var serve := acos(clampf((ANCA_H - hv) / GAMBA_L, -1.0, 1.0))
	var ha := acos(clampf((ANCA_H - PIEDE_CLIP_H) / GAMBA_L, -1.0, 1.0))
	return clampf(serve - ha, 0.0, VOLO_ANCA_MAX)
