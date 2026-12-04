# Guida dei menu (Luis 2026-12-04, "la prima volta che si fanno le cose metti un tutorial... nel menu principale
# metti ogni voce, falla testare del tipo premi Rosa... uno entra e gli fai il secondo tutorial... per ogni cosa da
# cliccare cerchiala in giallo e fai apparire la scritta in alto, se le cose cerchiate sono in alto in basso").
# Dopo il tutorial della partita, nella casa della carriera la guida indica una voce alla volta (HUB): si tocca
# quella cerchiata e si entra; la prima volta in ogni schermata parte la sua guida (PASSI), che finisce col tasto ‹.
# Qui solo i dati e lo stato (nel salvataggio, chiave nuova s.guida); il disegno è velo_guida.gd, l'aggancio alle
# schermate in schermata.gd (_avvia_guida). I bersagli sono nodi col meta "guida" = chiave (schermata.trova_guida).
# Non è la guida del tutorial in partita (scripts/partita/guida_allenamento.gd).
extends RefCounted

## spenta solo nelle prove dei menu (tests/prova_menu.gd), sennò il velo coprirebbe i tocchi finti
static var abilitata := true

## voci della casa, in ordine: [chiave del bersaglio, testo, tocca]. tocca = si deve toccare la voce (si entra);
## falso = basta "Avanti". Le voci che non ci sono (Mercato al posto di Pacchetti) si saltano.
const HUB := [
	["rosa", "Premi «Rosa»: qui scegli titolari, modulo e tattica della tua squadra.", true],
	["pacchetti", "Premi «Pacchetti»: coi crediti apri pacchetti con giocatori nuovi. Il primo è gratis!", true],
	["obiettivi", "Premi «Obiettivi»: sfide di ogni giorno e traguardi che danno crediti.", true],
	["classifica", "Premi «Classifica»: la tua posizione e chi sale o scende di divisione.", true],
	["calendario", "Premi «Calendario»: le partite giocate e quelle che arrivano.", true],
	["amichevole", "Premi «Amichevole»: una partita di prova che non conta per il campionato.", true],
	["allenamento_libero", "Premi «Allenamento libero»: tiri, punizioni e rigori per battere il tuo record.", true],
	["uno_contro_uno", "Premi «1 contro 1»: sfida un amico sulla stessa rete Wi-Fi.", true],
	["impostazioni", "Premi «Impostazioni»: durata delle partite, difficoltà, lingua e altro.", true],
	["come_si_gioca", "«Come si gioca» ti rispiega i comandi della partita quando vuoi.", false],
	["video", "Qui guardi un video breve per avere crediti in più, due volte al giorno.", false],
	["gioca", "Tutto pronto! Premi GIOCA per la prima partita di campionato.", true],
]

## passi di ogni schermata: [chiave del bersaglio, testo]. Alla fine sempre il tasto ‹ (INDIETRO), da toccare.
## Un passo il cui bersaglio non c'è (es. Formazioni salvate nella Rosa della pausa) si salta.
const PASSI := {
	"rosa": [
		["formazione", "«Formazione»: scegli il modulo. Gli stessi giocatori cambiano posto."],
		["attacco", "«Attacco»: come gioca la squadra col pallone: contropiede, possesso, fasce o lanci lunghi."],
		["difesa", "«Difesa»: come difende: pressing, catenaccio, a uomo o fuorigioco."],
		["piazzati", "«Calci piazzati»: scegli chi batte rigori, punizioni e angoli."],
		["slot", "«Formazioni salvate»: salva fino a 5 formazioni con tattica e istruzioni, e ricaricale con un tocco."],
		["carta", "Tocca un giocatore per vedere le sue statistiche. Ai titolari dai le Istruzioni: come deve giocare nel suo posto."],
		["campo", "Per scambiare due giocatori trascina una carta sopra l'altra."],
		["panchina", "La panchina: i 12 convocati. Trascina un panchinaro su un titolare per farlo giocare. Scorri di lato per vederli tutti."],
		["vista", "Questo tasto cambia la vista: Titolari, Panchina e Tribuna, dove stanno tutte le altre carte del club. Trascina uno della tribuna sulla panchina per convocarlo."],
	],
	"pacchetti": [
		["pacchetto", "Ogni pacchetto ha giocatori nuovi: più costa, più sono forti. Ogni 10 dello stesso tipo, uno forte è assicurato."],
		["apri", "«Apri» lo compra coi crediti. Se trovi un giocatore che hai già, lui diventa più forte."],
		["probabilita", "«Probabilità» mostra quanto è facile trovare ogni tipo di carta."],
		["crediti", "Qui compri altri crediti (per ora è una prova: non si paga niente)."],
	],
	"obiettivi": [
		["oggi", "Ogni giorno tre obiettivi nuovi: completali giocando per avere crediti."],
		["traguardi", "I traguardi valgono per tutta la carriera: ogni gradino dà più crediti."],
	],
	"classifica": [
		["divisioni", "Qui scegli la divisione da guardare."],
		["tabella", "La tua squadra è evidenziata. Le prime salgono di divisione, le ultime scendono."],
		["legenda", "I colori: verde promozione, rosso retrocessione, giallo l'obiettivo della dirigenza."],
	],
	"calendario": [
		["adesso", "La prossima partita ha il bordo giallo. Sopra ci sono i risultati di quelle giocate."],
	],
	"amichevole": [
		["avversari", "Scegli l'avversario: le palline dicono quanto è forte. Non conta per il campionato."],
	],
	"allenamento_libero": [
		["prova", "Scegli una prova: tiri, punizioni o rigori. Fai più punti che puoi per battere il record."],
	],
	"uno_contro_uno": [
		["crea", "«Crea la sfida»: il tuo amico la trova sulla stessa rete Wi-Fi."],
		["entra", "«Entra in una sfida»: entri in quella creata dal tuo amico."],
	],
	"impostazioni": [
		["lingua", "La lingua del gioco."],
		["half", "Quanto dura ogni tempo della partita."],
		["diff", "Quanto sono forti gli avversari."],
		["gkManuale", "Il portiere: automatico, oppure manuale se vuoi parare tu."],
		["rivedi", "Qui rivedi questa guida quando vuoi."],
	],
}
const INDIETRO := ["indietro", "Fatto! Premi ‹ per tornare indietro."]


## stato della guida nel salvataggio (chiave nuova, campi mancanti = predefiniti): hub = voci fatte, viste =
## schermate con la guida finita, spenta = "Salta la guida"
static func stato(s: Dictionary) -> Dictionary:
	var g: Variant = s.get("guida")
	if not g is Dictionary:
		g = {}
		s["guida"] = g
	if not (g as Dictionary).get("viste") is Dictionary:
		g["viste"] = {}
	g["hub"] = int(g.get("hub", 0))
	g["spenta"] = bool(g.get("spenta", false))
	return g


static func attiva(s: Dictionary) -> bool:
	return abilitata and not s.is_empty() and not bool(stato(s).spenta)


## prossima voce della casa da indicare (indice in HUB) o -1 se la casa è finita
static func voce_hub(s: Dictionary) -> int:
	var i: int = stato(s).hub
	return i if i < HUB.size() else -1


static func avanza_hub(s: Dictionary) -> void:
	var g := stato(s)
	g.hub = mini(int(g.hub) + 1, HUB.size())


## passi della schermata (con ‹ in fondo) se la sua guida non è ancora stata vista, sennò []
static func passi(s: Dictionary, nome: String) -> Array:
	if not PASSI.has(nome) or bool(stato(s).viste.get(nome, false)):
		return []
	var out: Array = (PASSI[nome] as Array).duplicate()
	out.append(INDIETRO)
	return out


static func segna_vista(s: Dictionary, nome: String) -> void:
	stato(s).viste[nome] = true


## "Salta la guida": niente più guide (si rivedono dalle Impostazioni)
static func salta(s: Dictionary) -> void:
	stato(s).spenta = true


## Impostazioni → "Rivedi la guida": tutto da capo
static func ricomincia(s: Dictionary) -> void:
	s["guida"] = {"hub": 0, "viste": {}, "spenta": false}
