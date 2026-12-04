# Nazionalità dei calciatori (Luis 2026-12-04: "i giocatori invece che dire Europa dell'est nelle buste dagli una
# nazionalità. Anche in rosa dagli una nazionalità"). Il cognome viene da uno dei paesi di NomiCalciatori.PAESI
# (alcuni sono gruppi: "Portogallo e Brasile", "Balcani ed Europa dell'Est"...): qui si sceglie la nazione vera.
#   1. cognomi tipici di una nazione precisa (DEL_COGNOME: Kowalski = Polonia, Okafor = Nigeria, Murphy = Irlanda);
#   2. gli altri cognomi del paese: la nazione predefinita del paese (DEL_PAESE), o una tra due scelta dal cognome
#      (Silva = Portogallo o Brasile, sempre la stessa per lo stesso cognome);
#   3. cognome che non è nelle liste (giocatori dei salvataggi vecchi coi nomi del web, campione col nome scritto da
#      chi gioca): Italia (RISERVA). Le liste corte del web sono quasi tutte cognomi italiani; i pochi stranieri
#      ("Kovac" senza accento) sono in DEL_COGNOME.
# Niente campi nuovi nel salvataggio: la nazione si ricava sempre dal nome, quindi è la stessa per lo stesso giocatore
# in rosa, nei pacchetti, nelle statistiche. Le bandiere disegnate sono in scripts/menu/bandiera.gd.
extends RefCounted

const NomiCalciatori := preload("res://scripts/carriera/nomi_calciatori.gd")

## tutte le nazioni (il nome è anche la chiave della traduzione e della bandiera)
const NAZIONI := ["Italia", "Spagna", "Portogallo", "Brasile", "Argentina", "Uruguay", "Colombia", "Messico",
	"Francia", "Belgio", "Germania", "Austria", "Svizzera", "Olanda", "Inghilterra", "Scozia", "Irlanda", "Svezia",
	"Danimarca", "Norvegia", "Finlandia", "Serbia", "Croazia", "Slovenia", "Albania", "Polonia", "Repubblica Ceca",
	"Russia", "Romania", "Ucraina", "Georgia", "Bulgaria", "Ungheria", "Turchia", "Marocco", "Algeria", "Tunisia",
	"Egitto", "Libano", "Ghana", "Nigeria", "Mali", "Costa d'Avorio", "Guinea", "Senegal", "RD del Congo", "Camerun",
	"Sierra Leone", "Kenya", "Zambia", "Giappone", "Corea del Sud", "Stati Uniti", "Australia"]

## nazione chi non ha il cognome nelle liste
const RISERVA := "Italia"

## per ogni paese di NomiCalciatori.PAESI (stesso ordine): le nazioni dei cognomi che non sono in DEL_COGNOME
## (più di una = si sceglie col cognome, _scelta)
const DEL_PAESE := [["Italia"], ["Spagna"], ["Portogallo", "Brasile"], ["Argentina", "Uruguay"], ["Francia"],
	["Germania"], ["Olanda"], ["Inghilterra"], ["Svezia"], ["Serbia"], ["Turchia"], ["Senegal"], ["Giappone"]]

## cognomi di una nazione precisa (vale prima del paese, anche per i cognomi delle liste del web)
const DEL_COGNOME := {
	# Sudamerica
	"Restrepo": "Colombia", "Mosquera": "Colombia", "Valencia": "Colombia", "Escobar": "Colombia",
	"Hernández": "Messico", "Jiménez": "Messico", "Mendoza": "Messico", "Salazar": "Messico", "Cárdenas": "Messico",
	"Montes": "Messico", "Aguilar": "Messico",
	# Belgio
	"Peeters": "Belgio", "Janssens": "Belgio", "Maes": "Belgio", "Claes": "Belgio", "Wouters": "Belgio", "Dupuis": "Belgio",
	# Austria e Svizzera
	"Huber": "Austria", "Berger": "Austria", "Winkler": "Austria", "Fuchs": "Austria",
	"Keller": "Svizzera", "Brunner": "Svizzera", "Baumann": "Svizzera",
	# Irlanda e Scozia
	"Murphy": "Irlanda", "Kelly": "Irlanda", "Byrne": "Irlanda", "Walsh": "Irlanda", "O'Brien": "Irlanda",
	"Doyle": "Irlanda", "McCarthy": "Irlanda",
	"Campbell": "Scozia", "Stewart": "Scozia", "Fraser": "Scozia", "McKenzie": "Scozia",
	# Danimarca, Norvegia, Finlandia (gli altri della Scandinavia: Svezia)
	"Hansen": "Danimarca", "Nielsen": "Danimarca", "Jensen": "Danimarca", "Pedersen": "Danimarca",
	"Andersen": "Danimarca", "Christensen": "Danimarca", "Larsen": "Danimarca", "Sørensen": "Danimarca",
	"Rasmussen": "Danimarca", "Lund": "Danimarca",
	"Johansen": "Norvegia", "Olsen": "Norvegia", "Berg": "Norvegia", "Haugen": "Norvegia", "Dahl": "Norvegia",
	"Bakke": "Norvegia", "Strand": "Norvegia",
	"Virtanen": "Finlandia", "Korhonen": "Finlandia", "Nieminen": "Finlandia", "Mäkinen": "Finlandia",
	# Balcani ed Europa dell'Est (gli altri: Serbia)
	"Novak": "Slovenia",
	"Kovač": "Croazia", "Kovac": "Croazia", "Horvat": "Croazia", "Babić": "Croazia", "Knežević": "Croazia",
	"Vuković": "Croazia", "Kovačević": "Croazia", "Perić": "Croazia", "Jurić": "Croazia", "Marić": "Croazia",
	"Božić": "Croazia", "Tomić": "Croazia", "Radić": "Croazia", "Šimić": "Croazia", "Kralj": "Croazia",
	"Krasniqi": "Albania", "Berisha": "Albania", "Gashi": "Albania", "Hoxha": "Albania",
	"Kowalski": "Polonia", "Nowak": "Polonia", "Wiśniewski": "Polonia", "Wójcik": "Polonia", "Kamiński": "Polonia",
	"Lewicki": "Polonia", "Zieliński": "Polonia", "Szymański": "Polonia",
	"Dvořák": "Repubblica Ceca", "Svoboda": "Repubblica Ceca", "Novotný": "Repubblica Ceca", "Procházka": "Repubblica Ceca",
	"Kuznetsov": "Russia",
	"Petrov": "Bulgaria", "Ivanov": "Bulgaria", "Georgiev": "Bulgaria", "Dimitrov": "Bulgaria", "Kolev": "Bulgaria",
	"Popescu": "Romania", "Ionescu": "Romania", "Stan": "Romania",
	"Savchenko": "Ucraina", "Bondarenko": "Ucraina", "Kovalenko": "Ucraina", "Tkachenko": "Ucraina", "Melnyk": "Ucraina",
	"Beridze": "Georgia", "Kapanadze": "Georgia",
	"Szabó": "Ungheria", "Nagy": "Ungheria", "Tóth": "Ungheria", "Varga": "Ungheria", "Horváth": "Ungheria",
	# Nord Africa e Medio Oriente (gli altri: Turchia)
	"Benali": "Marocco", "El Amrani": "Marocco", "Bennani": "Marocco", "El Idrissi": "Marocco", "Ouali": "Marocco",
	"Zeroual": "Algeria", "Belkacem": "Algeria", "Brahmi": "Algeria", "Bensaïd": "Algeria", "Cherif": "Algeria",
	"Bouzid": "Algeria", "Saïdi": "Algeria",
	"Marzouk": "Tunisia", "Toumi": "Tunisia", "Hamdi": "Tunisia",
	"Mansour": "Egitto", "Khalil": "Egitto", "Nasser": "Egitto", "Said": "Egitto",
	"Haddad": "Libano",
	# Africa subsahariana (gli altri: Senegal)
	"Diallo": "Guinea", "Camara": "Guinea", "Sylla": "Guinea", "Bangoura": "Guinea", "Bah": "Guinea", "Barry": "Guinea",
	"Mensah": "Ghana", "Owusu": "Ghana", "Asante": "Ghana", "Boakye": "Ghana", "Appiah": "Ghana", "Amoah": "Ghana",
	"Agyeman": "Ghana", "Osei": "Ghana", "Adjei": "Ghana",
	"Okoye": "Nigeria", "Okafor": "Nigeria", "Eze": "Nigeria", "Nwosu": "Nigeria", "Okonkwo": "Nigeria",
	"Adeyemi": "Nigeria", "Balogun": "Nigeria", "Ogunleye": "Nigeria", "Onyeka": "Nigeria", "Nduka": "Nigeria",
	"Musa": "Nigeria",
	"Traoré": "Mali", "Coulibaly": "Mali", "Diarra": "Mali", "Keita": "Mali", "Sissoko": "Mali", "Doumbia": "Mali",
	"Diabaté": "Mali", "Sangaré": "Mali", "Touré": "Mali", "Konaté": "Mali",
	"Koné": "Costa d'Avorio", "Kouassi": "Costa d'Avorio", "Yao": "Costa d'Avorio", "Bamba": "Costa d'Avorio",
	"Fofana": "Costa d'Avorio",
	"Mbemba": "RD del Congo", "Kabongo": "RD del Congo", "Mukendi": "RD del Congo", "Tshibola": "RD del Congo",
	"Nkoulou": "Camerun", "Essomba": "Camerun", "Mbarga": "Camerun", "Ondoa": "Camerun", "Aboubakar": "Camerun",
	"Kamara": "Sierra Leone", "Conteh": "Sierra Leone",
	"Mwangi": "Kenya", "Otieno": "Kenya",
	"Banda": "Zambia",
	# Corea, Stati Uniti, Australia (gli altri: Giappone)
	"Kim": "Corea del Sud", "Lee": "Corea del Sud", "Park": "Corea del Sud", "Choi": "Corea del Sud",
	"Kang": "Corea del Sud", "Cho": "Corea del Sud", "Yoon": "Corea del Sud",
	"Miller": "Stati Uniti", "Anderson": "Stati Uniti", "Sullivan": "Stati Uniti",
	"Garrett": "Australia", "Bennett": "Australia", "Russell": "Australia",
}


## nazione del giocatore (dal nome): sempre una di NAZIONI
static func di(p: Variant) -> String:
	return dal_nome(str(p.get("name", ""))) if p is Dictionary else RISERVA


## nazione dal nome breve "L. Ferrante" (o dal nome intero del campione): sempre una di NAZIONI
static func dal_nome(nome: String) -> String:
	var cognome := NomiCalciatori.cognome(nome)
	if DEL_COGNOME.has(cognome):
		return DEL_COGNOME[cognome]
	var i := NomiCalciatori.paese(nome)
	if i < 0 or i >= DEL_PAESE.size():
		return RISERVA
	return _scelta(DEL_PAESE[i], cognome)


## una delle nazioni della lista, sempre la stessa per lo stesso cognome (niente numeri casuali)
static func _scelta(lista: Array, cognome: String) -> String:
	if lista.size() == 1:
		return lista[0]
	var h := 0
	for k in cognome.length():
		h = (h * 31 + cognome.unicode_at(k)) % 1000003
	return lista[h % lista.size()]
