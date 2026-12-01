# Musiche dei menu (Luis 2026-11-28, "aggiungi altre canzoni", "non volevo sostituire quella che c'era già"): una lista
# di brani CC0 (crediti in CREDITI.md). All'avvio parte sempre quella di prima (BRANI[0]), poi gli altri a mazzo
# (mazzo(): tutti in ordine sparso prima di ripeterne uno, mai lo stesso due volte di fila). La partita resta senza
# musica (app.gd); tornando al menu parte il brano dopo.
extends RefCounted

const BRANI: Array[String] = [
	"res://assets/audio/music.mp3",            # Race song loop (neko_4444), quella di prima
	"res://assets/audio/music_commercial.mp3", # Free Commercial Song (Seth_Makes_Sounds)
	"res://assets/audio/music_happy.mp3",      # Fun Little Happy Song (Seth_Makes_Sounds)
	"res://assets/audio/music_orchestral.mp3", # Uplifting Dramatic Soundtrack (MusicByMisterbates)
	# 2026-12-01, Luis: "alcune canzoni sono terribili, troppo squillanti, devono essere morbide, di sottofondo":
	# tolte le squillanti (misurate: brillantezza, acuti, movimento), al loro posto brani morbidi
	"res://assets/audio/music_lofipiano.mp3",  # Chill Lofi piano music (ZHRØ)
	"res://assets/audio/music_easygoing.mp3",  # Easy Going Music Loop (Seth_Makes_Sounds)
	"res://assets/audio/music_synth.mp3",      # Synth Background Music (Seth_Makes_Sounds)
	"res://assets/audio/music_lofibeat.mp3",   # Cinematic Lofi Beat (Seth_Makes_Sounds)
	"res://assets/audio/music_schmoop.mp3",    # Lofi Beat Loop Schmoop (Seth_Makes_Sounds)
	"res://assets/audio/music_lofi70.mp3",     # lofibeat_70bpm (Seth_Makes_Sounds)
	"res://assets/audio/music_fuzzy.mp3",      # Fuzzy Lofi Synth Song (Seth_Makes_Sounds)
	"res://assets/audio/music_chillgame.mp3",  # Chill Game Music [123bpm] (Seth_Makes_Sounds)
	"res://assets/audio/music_calmlofi.mp3",   # Calm Lofi Ambient (FortHell0)
	"res://assets/audio/music_chitarra.mp3",   # Acoustic Guitar and Keys - Plains Soundtrack (TheWandermiles)
	"res://assets/audio/music_lincoln.mp3",    # Lincoln Soundtrack (TheWandermiles)
	"res://assets/audio/music_relax.mp3",      # Slow World Relax (szegvari)
	"res://assets/audio/music_ambient.mp3",    # Overlook (uplifting ambient loop) (SondreDrakensson)
	"res://assets/audio/music_faro.mp3",       # TheEternalLighthouse, piano lento (jcmbo369)
	"res://assets/audio/music_sera.mp3",       # Evening Chores (mochadaddy)
	"res://assets/audio/music_notte.mp3",      # Quiet Night (GaryRea)
]


## volume di ogni brano in dB (2026-12-01): i file hanno volumi molto diversi (RMS da -7 a -29 dBFS); così suonano
## tutti intorno a -21 dBFS senza superare il picco. music.mp3 (la più forte e squillante, Luis la vuole tenere) -10 dB
const VOLUME_DB := {
	"music.mp3": -10.0,
	"music_commercial.mp3": 1.9,
	"music_happy.mp3": 0.3,
	"music_orchestral.mp3": -4.0,
	"music_lofipiano.mp3": 5.1,
	"music_easygoing.mp3": -1.9,
	"music_synth.mp3": -1.1,
	"music_lofibeat.mp3": -2.1,
	"music_schmoop.mp3": 0.3,
	"music_lofi70.mp3": 2.5,
	"music_fuzzy.mp3": 0.3,
	"music_chillgame.mp3": -1.3,
	"music_calmlofi.mp3": -4.6,
	"music_chitarra.mp3": 7.9,
	"music_lincoln.mp3": 2.9,
	"music_relax.mp3": 4.1,
	"music_ambient.mp3": 0.2,
	"music_faro.mp3": 0.2,
	"music_sera.mp3": 7.6,
	"music_notte.mp3": 4.2,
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
