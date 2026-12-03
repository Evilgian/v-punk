# Changelog — V-Punk: Rogue Protocol

## v3.1 — Selettore Capitoli 3D Stile Archero, Impugnatura Arma Naturale & Nemici Animati

### 1. Selettore Mondi 3D Stile *Archero* & Home Pulita
- **Addio Griglia Compatta & Sticker Piatto del Boss**: rimosso il modello 2D piatto del Boss sovrapposto allo sfondo nella Home; ora la card mostra il **diorama 3D pulito del mondo** con lento effetto Ken Burns (zoom + parallasse) e particelle atmosferiche fluttuanti.
- **Nuovo Selettore Capitoli 3D Modale (`🗺️ SCEGLI CAPITOLO ▾` o tocco sulla scheda)**: apre una vista full-screen stile *Archero* con **grandi card 3D visuali** per tutti i 12 Capitoli, ciascuna con sfondo diorama 3D, badge **`✓ COMPLETATO`** / **`▶ IN CORSO`** / **`🔒 BLOCCATO`** / **`★ PREMI PRONTI`** e barra di avanzamento zone.

### 2. Impugnatura Arma Eroe Ergonomica & Naturale
- **Mai più arma puntata dritta in verticale a 90°**: in idle l'eroe tiene l'arma in posa tattica naturale inclinata in avanti (`-9°`), e in combattimento l'angolo visivo dell'arma resta in un cono ergonomico (`±33°`) ancorato al fianco/mani (mentre i proiettili continuano a seguire la traiettoria esatta verso il bersaglio!).

### 3. Nemici più Vivi e Dinamici in Arena
- **Passo Energico & Polvere a Terra**: i nemici terrestri ora eseguono un vero passo/rimbalzo alternato con squash all'atterraggio e piccole scintille/polvere al contatto col terreno.
- **Droni Dinamici**: hover fluido a figura-8 con banking in curva e getti propulsori HDR pulsanti.

---

## v3.0 — Restyling UI Dark-Glass Moderno, Selezione Mondi Chiara & Animazioni Naturali

### 1. Restyling Completo della UI Cyberpunk (Modern Dark-Glass Sci-Fi)
- **Nuovo Pack 9-Slice ad Alta Definizione (`ui_panel_cyber_3d`, `ui_btn_*`, `ui_card_*`)**: eliminati i vecchi pulsanti piatti giallo/rosso stile retro in favore di pannelli in vetro scuro satinato con gradienti morbidi, riflessi speculari superiori, bordi neon sottili e pulsanti primari ambra-oro 3D con vera profondità visiva su tutte le schermate (Home, Inventario, Mercato, Sinapsi, Contratti, HUD, Pausa, Level-Up).
- **Tema Coerente (`CyberTheme`)**: arrotondamento moderno (`corner_radius = 9-14px`), ombre morbide e contrasto pulito su pillole risorse, tab secondari e contenitori.

### 2. Selezione del Mondo & Stato Completamento Cristallini
- **Riepilogo Campagna Immediato (`✓ COMPLETATI: X / 12`)** in cima alla Mappa Settori.
- **Griglia 12 Settori Ridisegnata (`42px`)**: i mondi completati mantengono sempre il **verde smeraldo con spunta `✓`** anche quando selezionati (bordo bianco luminoso di selezione), i settori bloccati mostrano chiaramente `🔒`, e quelli con premi pronti mostrano `★`.
- **Badge di Stato Grande sulla Card Settore**: indica subito se il settore visualizzato è **`✓ SETTORE COMPLETATO AL 100%`**, **`▶ SETTORE ATTIVO (ZONA X/Y)`** o **`🔒 BLOCCATO`**.

### 3. Movimenti & Animazioni Naturali (Eroe e Nemici)
- **Ciclo di Corsa Eroe Fluido (`[1, 0, 3, 0]`)**: rimosso lo scatto innaturale del frame frontale `f2`, velocità passo legata al movimento reale e aggiunta **accelerazione/decelerazione morbida** (`move_toward`) mantenendo reattività istantanea.
- **Zero Sfarfallio Destra/Sinistra (Isteresi Direzionale)**: sia l'eroe sia tutti i nemici e boss ora usano una deadzone di orientamento (`_resolve_facing_left`), eliminando i continui flip orizzontali quando ci si muove in verticale.
- **Nemici Solidi e Organici**: rimossa la deformazione elastica "gelatina" (`gait_shear`) dagli aracnidi/nemici e aggiunta interpolazione fluida della velocità (`lerp`) per curve naturali.

---

## v2.9 — Overhaul Grafico 3D Stilizzato, Luci Dinamiche, Gameplay & Ottimizzazione Mobile

### 1. Grafica 3D Stilizzata (Stile *Archero 2 / Brawl Stars*), Luci & Bloom HDR
- **4 Nuove Arene 3D Stilizzate (`arena_bg_street`, `arena_bg_bio`, `arena_bg_foundry`, `arena_bg_vault`)**: ridisegnate con pavimento scuro a bassissimo rumore visivo, pareti laterali metalliche con strisce neon e Portale Nord allineato per la massima leggibilità in combattimento.
- **Nuovi Prop 3D Frontali Ortogonali (`prop_barricade`, `prop_biopod`)**: sostituiti gli ostacoli isometrici con modelli 3D stilizzati allineati alla prospettiva frontale dell'arena e alle hitbox rettangolari.
- **Pulizia 26 Sprite Operativi (`skin_*_f0..f3`, `skin_preview_*`, `unit_hero`)**: rimossi gli artefatti isolati di scontorno e ammorbidito l'anti-aliasing dei bordi alpha.
- **Bloom HDR Reale (`GLOW_BLEND_MODE_SCREEN`) + `hdr_2d=true`**: proiettili, scie, esplosioni, portale e neon perimetrali emettono ora veri colori HDR con alone morbido multi-livello.
- **Illuminazione Dinamica 2D (`PointLight2D` + `CanvasModulate`)**: luce pulsante sul Portale Nord, 4 punti luce neon laterali, halo dinamico sul Player e flash luminosi istantanei allo sparo e alle esplosioni.
- **VFX Additivi, Hitstop & Transizione Stanze**: particelle con texture radiale morbida in blending additivo (zero quadratini pixelati), micro-hitstop sui critici, nuovo shader `cyber_entity.gdshader` e transizione cyber-scan all'ingresso nel portale.
- **Leggibilità Bullet-Hell**: proiettili nemici ridisegnati con contorno scuro netto, alone cremisi HDR e nucleo bianco brillante; aggiunto mirino olografico rotante sotto il nemico agganciato.

### 2. Gameplay, Game Feel & Contenuti Endgame
- **Auto-Aim con Line-of-Sight (Raycast)**: l'eroe dà priorità al nemico più vicino con linea di tiro libera evitando di sparare inutilmente contro le barricate.
- **Stutter-Stepping Reattivo (Stop-and-Shoot)**: sostituito il timer fisso con cooldown continuo che scende fino a `0.055s` durante il movimento, permettendo di sparare quasi istantaneamente appena ci si ferma.
- **Pattern Unici Boss & Droni per i Settori 9–12**: aggiunti pattern dedicati per *Ares Dreadnought* (Mondo 9), *Leviathan Cryo* (Mondo 10), *Celestial Valkyrie* (Mondo 11) e *Omega Protocol A.R.G.O.N.* (Mondo 12), oltre a raffiche evolute per i droni ranged.
- **7 Template Tattici di Stanze**: sostituite le posizioni fisse degli ostacoli con 7 layout vari (4 Bunker, Rombo, Corridoio, Diagonali, Fortino Nord, Duello Aperto).
- **Steering Ostacoli Nemici**: i nemici melee aggirano fluidamente le barricate senza restare incastrati.
- **Progressione Onesta**: rimosso lo scaling punitivo `overgear_hp_mult` sui mob normali così il potenziamento di armi e talenti si sente davvero (mantenendo la protezione anti-oneshot solo sui Boss).
- **Audio Differenziato per Arma**: synth dedicati per tutte le 8 armi + variazione casuale di pitch (`pitch_scale`) su spari, colpi ed esplosioni.

### 3. Ottimizzazioni Mobile/APK & Bugfix
- **Renderer `Mobile` + Pipeline Texture Nativa**: passaggio da `Forward Plus` a `Mobile` in `project.godot` e caricamento texture tramite `ResourceLoader` (compressione VRAM ETC2/ASTC + mipmap).
- **Pulizia Massiva Asset Inutilizzati**: rimossi **2.894 file** inutilizzati (~5.75 MB di asset Kenney/legacy non referenziati) per APK più leggero e build CI molto più veloce.
- **Ottimizzazione CPU/GC per Frame**: eliminati gli aggiornamenti ridondanti di label/stili ogni frame in `hud.gd` e `enemy_spawner.gd`.
- **Bugfix Critici**:
  - Risolto il bug del doppio `PerkSelector` sovrapposto in caso di doppio level-up simultaneo (ora gestito con coda `pending_level_ups`).
  - Risolto il bug dello slot `drone_shield` che leggeva sempre la rarità da `PET 2` anche se equipaggiato in `PET 1`.
