# Crediti dei file in godot/assets/

Copie dei file di `assets/` del gioco web (fonti e lavorazioni descritte in `assets/CREDITI.md`), più l'icona.
Licenze: tutto **CC0 1.0** (pubblico dominio; attribuzione non obbligatoria, la diamo lo stesso), tranne le animazioni
mocap (pack gratuito di Anderson Rohr: uso libero anche commerciale, attribuzione non obbligatoria).

**Controllo del 2026-12-03** (Luis: "controlla le licenze", in vista dell'App Store): elencati tutti i file di
`godot/assets/` e riaperte le pagine d'origine. Freesound: tutte e 23 le pagine qui sotto dicono ancora CC0 1.0.
Quaternius (Universal Base Characters e Universal Animation Library): "Creative Commons Zero v1.0 Universal", uso anche
commerciale. Kenney: "CC0 License". Mocap di Anderson Rohr: la pagina Gumroad ora lo scrive (vedi sotto). Nessun file
con licenza che chieda attribuzione obbligatoria, quote o divieti commerciali.

## Modelli 3D

| File | Origine | Autore | Licenza | Note |
|------|---------|--------|---------|------|
| models/athlete.glb (in uso) | Quaternius "Universal Base Characters" [Standard] (`Superhero_Male_FullBody`), https://quaternius.itch.io/universal-base-characters · Quaternius "Universal Animation Library" [Standard] (clip `idle`, `run`, `sprint`, `jump`), https://quaternius.itch.io/universal-animation-library | Quaternius (https://quaternius.com) | CC0 1.0 | Preparato per il web da `tools/make-athlete.mjs` (vedi `assets/CREDITI.md`). In Godot la divisa la colora `shaders/divisa.gdshader` |
| models/player.glb (riserva, non usato nella fase 1) | Kenney "Animated Characters 1" / "Animated Characters: Protagonists", https://kenney.nl/assets/animated-characters-protagonists | Kenney (www.kenney.nl) | CC0 1.0 | — |
| models/player_skin.png | texture incorporata in `player.glb`, estratta da Godot all'importazione | Kenney | CC0 1.0 | generata dall'importazione: si ricrea da sola |

## Animazioni mocap

| File | Origine | Autore | Licenza | Note |
|------|---------|--------|---------|------|
| mocap/mocap.res | "Free mocap pack 05: Soccer", https://andersonrohr.gumroad.com/l/mocap_pack5 (versione UE5, file FBX 01-21) | Anderson Rohr (https://andersonrohr.gumroad.com) | pack gratuito, uso secondo la pagina Gumroad confermata da Luis (vedi sotto) | Reindirizzate sul nostro scheletro da `tools/converti_mocap.gd`: solo le clip usate, tagliate, bacino senza spostamento orizzontale, compresse |

Licenza: nel pack non c'è un testo di licenza (il PDF `Importing_into_UE5.pdf` spiega solo come importare in Unreal;
nei file nessun LICENSE o README). La pagina Gumroad del pack, riletta il 2026-12-03, dice: "This pack can be used for
free in both personal and commercial projects. Attribution is not required, but feel free to tag me". Quindi uso
libero anche nel gioco a pagamento. Citiamo comunque l'autore, qui e nel README.

## Suoni (partita; musiche `music*.mp3` nei menu dal 2026-11-21)

Tutti da Freesound, **CC0 1.0**, ritagliati per il web (dettagli e tempi in `assets/CREDITI.md`):

| File | Origine | Autore |
|------|---------|--------|
| audio/crowd.mp3, audio/goal.mp3 | https://freesound.org/people/itmightgetloud/sounds/829456/ | itmightgetloud |
| audio/ooh.mp3 | https://freesound.org/people/Sandermotions/sounds/494362/ | Sandermotions |
| audio/whistle.mp3 | https://freesound.org/people/Rosa-Orenes256/sounds/538422/ | Rosa-Orenes256 |
| audio/whistle_long.mp3 | https://freesound.org/people/SpliceSound/sounds/218318/ | SpliceSound |
| audio/kick.mp3 | https://freesound.org/people/bittermelonheart/sounds/555042/ | bittermelonheart |
| audio/music_commercial.mp3 | https://freesound.org/people/Seth_Makes_Sounds/sounds/660452/ | Seth_Makes_Sounds |
| audio/music_happy.mp3 | https://freesound.org/people/Seth_Makes_Sounds/sounds/722428/ | Seth_Makes_Sounds |
| audio/music_orchestral.mp3 | https://freesound.org/people/MusicByMisterbates/sounds/608811/ | MusicByMisterbates |
| audio/music_lofipiano.mp3 | https://freesound.org/people/ZHR%C3%98/sounds/688675/ | ZHRØ |
| audio/music_easygoing.mp3 | https://freesound.org/people/Seth_Makes_Sounds/sounds/691837/ | Seth_Makes_Sounds |
| audio/music_synth.mp3 | https://freesound.org/people/Seth_Makes_Sounds/sounds/676858/ | Seth_Makes_Sounds |
| audio/music_lofibeat.mp3 | https://freesound.org/people/Seth_Makes_Sounds/sounds/687006/ | Seth_Makes_Sounds |
| audio/music_schmoop.mp3 | https://freesound.org/people/Seth_Makes_Sounds/sounds/722425/ | Seth_Makes_Sounds |
| audio/music_lofi70.mp3 | https://freesound.org/people/Seth_Makes_Sounds/sounds/664145/ | Seth_Makes_Sounds |
| audio/music_fuzzy.mp3 | https://freesound.org/people/Seth_Makes_Sounds/sounds/680134/ | Seth_Makes_Sounds |
| audio/music_chillgame.mp3 | https://freesound.org/people/Seth_Makes_Sounds/sounds/706018/ | Seth_Makes_Sounds |
| audio/music_calmlofi.mp3 | https://freesound.org/people/FortHell0/sounds/746329/ | FortHell0 |
| audio/music_chitarra.mp3 | https://freesound.org/people/TheWandermiles/sounds/449812/ | TheWandermiles |
| audio/music_lincoln.mp3 | https://freesound.org/people/TheWandermiles/sounds/582263/ | TheWandermiles |
| audio/music_ambient.mp3 | https://freesound.org/people/SondreDrakensson/sounds/506495/ | SondreDrakensson |
| audio/music_faro.mp3 | https://freesound.org/people/jcmbo369/sounds/819108/ | jcmbo369 |
| audio/music_sera.mp3 | https://freesound.org/people/mochadaddy/sounds/712772/ | mochadaddy |
| audio/music_notte.mp3 | https://freesound.org/people/GaryRea/sounds/730752/ | GaryRea |

Le musiche dei menu (diciotto, a rotazione: `scripts/menu/musiche.gd`) sono l'anteprima MP3 di qualità alta di
Freesound (`cdn.freesound.org/previews/..._hq.mp3`), intere e senza ritocchi. Il 2026-12-01 (Luis: "troppo
squillanti") sono state tolte le più brillanti e movimentate e sostituite con brani morbidi da sottofondo (lofi, piano,
chitarra, ambient); licenza CC0 controllata sulla pagina di ognuna il 2026-11-28 (le vecchie) e il 2026-12-01 (le nuove).

`audio/cori.wav` (2026-11-22): coro dello stadio **sintetizzato da noi** (`tools/cori_sintesi.gd`, rifatto con
`tools/genera_cori.gd`): melodia originale, voci a dente di sega col filtro della vocale "o", battimani di rumore,
riverbero. Nessuna registrazione esterna: è del progetto, CC0 come il resto.

## Icona

`icons/icon_1024.png`: disegno originale del progetto, dal 2026-12-03 disegnato a 1024 in `tools/icona.svg` (porta,
pallone, scia del tiro a giro) e reso in PNG da `tools/genera_icona.gd`. Nessuna immagine esterna.

## Texture HD (fase 4)

| File | Origine | Licenza |
|------|---------|---------|
| textures/pallone.png, textures/pallone_n.png | disegno originale del progetto, generato da `tools/genera_texture.gd` (32 spicchi su un icosaedro troncato, cuciture in rilievo) | CC0 1.0 |
| textures/erba_fili.png | disegno originale del progetto, generato da `tools/genera_texture.gd` (fili d'erba casuali con seme fisso, rumore di Godot: normale e altezza) | CC0 1.0 |

| textures/capelli_tinta.png | disegno originale del progetto: tinta dei capelli dipinta dal codice del gioco web (`paintHairTex`), una cella per taglio, esportata da `tools/make-godot-tex.mjs` | CC0 1.0 |
| textures/viso_maschere.png | disegno originale del progetto: sopracciglia, occhi e labbra dipinti dal codice del gioco web, esportati da `tools/make-godot-tex.mjs` | CC0 1.0 |

Nessuna texture scaricata: pallone ed erba si rigenerano con `$G --headless --path godot -s res://tools/genera_texture.gd`.

## Caratteri

Nessun file di caratteri nel gioco: il tema (`assets/tema/tema.tres`, `scripts/menu/tema_menu.gd`) usa i caratteri del
telefono (SystemFont: San Francisco su iPhone, Roboto su Android), che il sistema mette a disposizione delle app;
anche giapponese, coreano e cinese usano quelli del telefono. Niente da includere né da licenziare.

## Fatto nel codice (niente file esterni)

2026-11-26: proporzioni del modello dei giocatori ritoccate a codice al caricamento (`scripts/partita/proporzioni.gd`:
spalle, braccia, mani, collo, viso), stoffa e capelli rifiniti negli shader. `athlete.glb` (Quaternius, CC0) non cambia;
nessun file nuovo.

Fase 4: pubblico 3D (figurine disegnate a codice in `scripts/stadio/pubblico.gd`), cartelloni a led con 16 sponsor
inventati (`scripts/stadio/cartelloni.gd`), maxischermi, tettoie, coriandoli, scia, capelli, barbe, numeri e cognomi
sulle maglie (font predefinito di Godot): tutto disegnato dal codice, niente copiato da altri giochi.

Erba, righe, porte, rete, bandierine, tribune, pubblico dipinto, cartelloni, torri faro, pallone, colori delle divise:
li genera il codice (`scripts/campo.gd`, `scripts/stadio.gd`, `scripts/prova_campo.gd`, `shaders/`), disegni originali.
