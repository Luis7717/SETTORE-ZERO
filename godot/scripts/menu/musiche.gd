# Musiche dei menu (Luis 2026-11-28, "aggiungi altre canzoni"): una lista di brani CC0 (crediti in CREDITI.md), a
# mazzo fin dall'avvio (mazzo(): tutti in ordine sparso prima di ripeterne uno, mai lo stesso due volte di fila).
# La canzone di prima (music.mp3, Race song loop) è stata tolta (Luis 2026-12-02: "la canzone originale (la prima)
# toglila è troppo rumorosa"), e Slow World Relax (music_relax.mp3, Luis 2026-12-02: "sembra horror, tremolante e creepy");
# il 2026-12-03 Luis ha tenuto 11 brani (2 vecchi e 9 nuovi, più melodici). La partita resta senza
# musica (app.gd); tornando al menu parte il brano dopo.
extends RefCounted

const BRANI: Array[String] = [
	# 2026-12-03, Luis ha riascoltato tutto: delle vecchie restano solo 25 e 32 ("25 e 32 sì"), più 9 brani più
	# melodici scelti dalla pagina d'ascolto ("dall'1 al 9 sì")
	"res://assets/audio/music_commercial.mp3", # Free Commercial Song (Seth_Makes_Sounds)
	"res://assets/audio/music_lofibeat.mp3",   # Cinematic Lofi Beat (Seth_Makes_Sounds)
	"res://assets/audio/music_springtime.mp3", # Super Happy Springtime Song (Seth_Makes_Sounds)
	"res://assets/audio/music_bubblegum.mp3",  # Bubbglegum Pop Song (Seth_Makes_Sounds)
	"res://assets/audio/music_funhappy.mp3",   # Fun Happy Song (Seth_Makes_Sounds)
	"res://assets/audio/music_cute.mp3",       # Cute Happy Background Music (Seth_Makes_Sounds)
	"res://assets/audio/music_warmguitar.mp3", # Warm Guitar Song (Seth_Makes_Sounds)
	"res://assets/audio/music_catchy.mp3",     # Catchy Fun Guitar Beat (Seth_Makes_Sounds)
	"res://assets/audio/music_bluesky.mp3",    # Blue Sky (Sergmusic)
	"res://assets/audio/music_cubana.mp3",     # Cuban Ensemble Mood Style Happy Band Dance (szegvari)
	"res://assets/audio/music_swing.mp3",      # Electro Swing Vinyl Sound Music (Step to It) (SG80_MED1A)
]


## volume di ogni brano in dB (2026-12-01): i file hanno volumi molto diversi (RMS da -7 a -29 dBFS); così suonano
## tutti intorno a -21 dBFS senza superare il picco
const VOLUME_DB := {
	"music_commercial.mp3": 1.9,
	"music_lofibeat.mp3": -2.1,
	"music_springtime.mp3": -4.4,
	"music_bubblegum.mp3": -2.4,
	"music_funhappy.mp3": 0.2,
	"music_cute.mp3": -2.3,
	"music_warmguitar.mp3": 0.6,
	"music_catchy.mp3": 0.3,
	"music_bluesky.mp3": -5.4,
	"music_cubana.mp3": -6.3,
	"music_swing.mp3": -7.0,
}


## dB da aggiungere al volume della musica per il brano `percorso` (0 se non è in tabella)
static func volume_db(percorso: String) -> float:
	return float(VOLUME_DB.get(percorso.get_file(), 0.0))


## indice del brano dopo `attuale` su `n` brani, scelto con `caso` in [0, 1): mai lo stesso di prima (se ce n'è più
## di uno); `attuale` < 0 = primo brano, uno qualsiasi
static func prossimo(attuale: int, n: int, caso: float) -> int:
	if n <= 0:
		return -1
	if n == 1:
		return 0
	var c := clampf(caso, 0.0, 0.999999)
	if attuale < 0 or attuale >= n:
		return int(c * n)
	# si sceglie tra gli altri n-1 e si salta quello attuale
	var i := int(c * (n - 1))
	return i + 1 if i >= attuale else i


## mazzo dei brani 0..n-1 in ordine sparso (`caso` = Callable che dà un numero in [0, 1)), senza `ultimo` per primo:
## si suonano tutti prima di ripeterne uno (Luis 2026-11-28: "girano sempre le stesse 2")
static func mazzo(n: int, ultimo: int, caso: Callable) -> Array[int]:
	var m: Array[int] = []
	for i in n:
		m.append(i)
	for i in range(n - 1, 0, -1): # Fisher-Yates
		var j := int(clampf(float(caso.call()), 0.0, 0.999999) * (i + 1))
		var t := m[i]
		m[i] = m[j]
		m[j] = t
	if n > 1 and m[0] == ultimo:
		m[0] = m[n - 1]
		m[n - 1] = ultimo
	return m


## brani che ci sono davvero tra i file del gioco (uno che manca si salta, come in assets.js del web)
static func disponibili() -> Array[String]:
	var r: Array[String] = []
	for b in BRANI:
		if ResourceLoader.exists(b):
			r.append(b)
	return r
