# Musiche dei menu (Luis 2026-11-28, "aggiungi altre canzoni", "non volevo sostituire quella che c'era già"): una lista
# di brani CC0 (crediti in CREDITI.md). All'avvio parte sempre quella di prima (BRANI[0]), poi gli altri a mazzo
# (mazzo(): tutti in ordine sparso prima di ripeterne uno, mai lo stesso due volte di fila). La partita resta senza
# musica (app.gd); tornando al menu parte il brano dopo.
extends RefCounted

const BRANI: Array[String] = [
	"res://assets/audio/music.mp3",            # Race song loop (neko_4444), quella di prima
	"res://assets/audio/music_uplifting.mp3",  # Free Uplifting Music (Seth_Makes_Sounds)
	"res://assets/audio/music_commercial.mp3", # Free Commercial Song (Seth_Makes_Sounds)
	"res://assets/audio/music_summer.mp3",     # Summer [Guitar Hip-Hop Beat] (Seth_Makes_Sounds)
	"res://assets/audio/music_pop.mp3",        # Bubblegum Pop Song (Seth_Makes_Sounds)
	"res://assets/audio/music_dance.mp3",      # fun dancetrack (evanjones4)
	"res://assets/audio/music_rock.mp3",       # rock music loop (Prime45)
	# 2026-11-28, Luis: "ne metterei una ventina"
	"res://assets/audio/music_chiprock.mp3",   # Chiptuned ROck Music (Bertsz)
	"res://assets/audio/music_8bit.mp3",       # Rivalry - 8 bit music loop (michorvath)
	"res://assets/audio/music_happy.mp3",      # Fun Little Happy Song (Seth_Makes_Sounds)
	"res://assets/audio/music_edm.mp3",        # Cinematic Pop EDM Song Thing (Seth_Makes_Sounds)
	"res://assets/audio/music_electropop.mp3", # Open Your Mind (Seth_Makes_Sounds)
	"res://assets/audio/music_funk.mp3",       # Retro Party Dance 80s 70s Funk (szegvari)
	"res://assets/audio/music_latin.mp3",      # Cuban Ensemble Happy Band Dance (szegvari)
	"res://assets/audio/music_electro.mp3",    # Dance Electro (mr bleh, utente cancellato)
	"res://assets/audio/music_hardrock.mp3",   # YEAH! (shortiefoeva2)
	"res://assets/audio/music_orchestral.mp3", # Uplifting Dramatic Soundtrack (MusicByMisterbates)
	"res://assets/audio/music_epic.mp3",       # Epic Orchestra (edtijo)
	"res://assets/audio/music_groove.mp3",     # NovaTrax - Wave Length (NovaTrax)
	"res://assets/audio/music_boogie.mp3",     # Boogie Woogie (Prime45)
]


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
