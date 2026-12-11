// =============================================================================
// Z80-Crt - contenitore piatto per display 5" (800x480) + Tang Nano 9K
//
// Quattro pezzi:
//   FRONTALE : cornice con la finestra del display. Il display ci si appoggia
//              a faccia in giu'. Si stampa con la faccia esterna sul piatto.
//   CORNICE  : cornicetta interna che si infila a pressione nella cornice,
//              dietro al display, e lo tiene fermo (anche a scatola aperta).
//              Si stampa piatta.
//   RETRO    : vaschetta che chiude da dietro. Contiene la Tang (a "panino"
//              dietro al display), i tastini per S1/S2, il corridoio per la
//              USB-C e le viti. Si stampa con il fondo sul piatto.
//   LEGGIO   : supporto separato che tiene la scatola in piedi, inclinata
//              all'indietro di "leggio_incl" gradi. La scatola ci si appoggia
//              e basta (niente viti): un bordino davanti la ferma. Tocca il
//              retro solo con due bracci alle estremita', lontano da solco
//              USB, tastini e LED, quindi va bene anche a scatola capovolta.
//
// Uso: imposta "parte" qui sotto, F6, esporta STL.
//
// Coordinate (guardando il display DA DAVANTI, in orizzontale):
//   X = lungo il lato lungo (121 mm), da sinistra a destra
//   Y = lungo il lato corto (77 mm), dal basso (lato del flat) verso l'alto
//   Z = spessore, 0 = faccia esterna davanti, cresce verso il retro
// Tutte le misure in mm.
// =============================================================================

parte = "leggio";  // "frontale" | "cornice" | "retro" | "leggio"
                   // "assemblato" | "esploso" | "in_piedi" (scatola sul leggio)

// --- display (vetro + touch) --------------------------------------------------
pan_w   = 121;     // larghezza vetro
pan_h   = 77;      // altezza vetro
pan_t   = 4;       // spessore totale
// area visibile: bordi dal vetro (display in orizzontale, flat in basso)
vis_sx  = 3.5;
vis_dx  = 3.5;
vis_top = 3;
vis_bot = 7;
flex_gioco = 1.5;  // spazio in piu' sul lato basso, dove il flat gira dietro

// --- Tang Nano 9K (appoggiata sul retro del display, componenti verso il retro)
tang_l      = 70;    // scheda
tang_w      = 27;
tang_pcb    = 1.6;
tang_hdmi   = 3;     // sporgenza del connettore HDMI oltre la scheda
tang_usb    = 1;     // sporgenza della USB-C oltre la scheda
tang_alto   = 5.5;   // altezza dei componenti piu' alti sopra la scheda (HDMI)
tang_spess  = 1.0;   // spessore del biadesivo/spugna tra display e Tang

// posizione della Tang (vista nella tua foto dal retro):
tang_dal_bordo_alto = 9;   // dal bordo ALTO del display al lato lungo della Tang
tang_dalla_fine     = 2;   // dal bordo del display alla punta del connettore HDMI
usb_lato  = "sinistra";    // da che parte (vista DAVANTI) punta la USB-C:
                           // "destra" o "sinistra". Se il corridoio esce dalla
                           // parte sbagliata, cambia solo questo.

// pulsanti S1/S2 (rispetto alla scheda): distanza dal bordo lato USB e dai lati lunghi
btn_dal_bordo_usb = 4.0;
btn_dal_lato      = 4.5;
btn_alto          = 1.8;   // altezza del pulsantino sopra la scheda

// LED (finestrella facoltativa), rispetto alla scheda
led_finestra   = true;
led_dal_bordo_hdmi = 52;   // centro della fila di LED, dal bordo lato HDMI
led_dal_lato   = 13.5;     // centro della fila, dal lato lungo
led_lungh      = 12;       // lunghezza della finestrella (lungo la fila)
led_larg       = 3;

// --- USB-C e corridoio ----------------------------------------------------------
usb_spina_w = 13;    // larghezza del corpo della spina (con un po' di gioco)
usb_spina_h = 8;     // spessore del corpo della spina
usb_solco   = true;  // true: solco aperto sul retro, la spina si inserisce
                     //       anche a scatola chiusa
                     // false: solo un'apertura nella parete
solco_parete = 1.2;  // spessore delle pareti del solco verso l'interno
hdmi_foro   = false; // foro per l'HDMI sul lato opposto (per il futuro)
hdmi_w = 17;
hdmi_h = 8;

// --- scatola ---------------------------------------------------------------------
gioco     = 0.3;   // tolleranza attorno al vetro
bordo     = 5;     // spessore delle pareti laterali (ci passano le viti)
fronte_t  = 1.6;   // spessore della cornice davanti
fondo_t   = 2.0;   // spessore del fondo dietro
dietro    = 9.5;   // spazio interno dietro al display (Tang + spina USB)
raggio    = 3;     // arrotondamento degli spigoli esterni
smusso    = 1.2;   // smusso della finestra sul lato esterno

// viti: autofilettanti M2.5 dal retro nella cornice
vite_foro   = 2.9;   // foro passante nel retro
vite_pilota = 2.2;   // foro nella cornice
vite_testa  = 5.0;   // diametro della testa
vite_testa_h = 2.2;

// --- cornicetta interna che blocca il display -------------------------------------
cornice_interna = true;
ci_t      = 2.5;   // spessore
// quanto copre il bordo del vetro (dal retro), lato per lato.
// Dal lato dell'HDMI la Tang arriva a 5 mm dal bordo: li' la cornicetta
// deve restare piu' stretta (il controllo qui sotto avvisa se tocca la scheda).
ci_l_alto  = 6;
ci_l_basso = 6;
ci_l_usb   = 6;    // lato verso cui punta la USB-C
ci_l_hdmi  = 4;    // lato dell'HDMI
ci_gioco  = 0.1;   // gioco nominale verso le pareti della cornice
ci_costola_d = 1.0;  // costoline "da schiacciare" sul bordo esterno:
ci_costola_s = 0.3;  //   sporgono di tanto oltre la parete -> incastro a pressione
ci_passo  = 25;    // distanza tra le costoline
ci_angolo = 12;    // sul lato basso il "ponte" sul flat parte a tanto dagli angoli
// Dove passa il flat sul lato basso (vista DAVANTI, da sinistra). Con i valori
// di default il ponte e' lungo quasi tutto il lato: misura il flat e restringilo,
// cosi' il ponte da stampare e' corto (vedi note di stampa in fondo).
flat_da_sx = -1;   // -1 = usa ci_angolo; altrimenti inizio del flat da sinistra
flat_larg  = -1;   // -1 = fino a ci_angolo dall'altro angolo; altrimenti larghezza
flat_margine = 3;  // gioco per parte attorno al flat
ponte_flat_h = 2.0;  // luce sotto il ponte del lato basso (flat ed eventuale bordo
                     // della schedina arancione ci passano sotto)
ponte_usb_gioco = 0.4; // gioco tra la spina USB e il ponte che le passa sopra
ponte_usb_t = 1.2;   // spessore del ponte sopra la spina
ponte_usb_pil = 2.0; // larghezza dei pilastrini del ponte USB

// --- tastini per S1/S2 ricavati nel fondo -----------------------------------------
tasto_lingua_l = 10;   // lunghezza della linguetta flessibile
tasto_lingua_w = 5;
tasto_taglio   = 0.8;  // larghezza del taglio a U
tasto_gioco    = 0.4;  // distanza tra perno e pulsante a riposo

// --- leggio --------------------------------------------------------------------------
leggio_incl    = 30;   // inclinazione all'indietro rispetto alla verticale (gradi)
leggio_gioco   = 0.6;  // gioco tra scatola e leggio
leggio_sedile  = 3;    // spessore del piano su cui appoggia il bordo della scatola
leggio_schiena = 3;    // spessore dei bracci che reggono il retro
leggio_alt     = 45;   // quanto salgono i bracci lungo il retro (mm)
leggio_braccio = 16;   // larghezza di ciascun braccio (alle due estremita')
leggio_labbro_h = 5;   // altezza del bordino davanti: resta sotto l'area visibile
                       // in tutti e due i versi (bordo basso 13,8 mm, alto 8,3 mm)
leggio_labbro_t = 3;   // spessore del bordino
leggio_coda    = 12;   // il piede sporge dietro i bracci di tanto (stabilita')
leggio_traversa = 5;   // altezza della traversa a terra che unisce i due bracci

$fn = 40;
eps = 0.01;

// =============================================================================
// Grandezze derivate
// =============================================================================
cav_x0 = -gioco;
cav_y0 = -gioco - flex_gioco;
cav_w  = pan_w + 2*gioco;
cav_h  = pan_h + 2*gioco + flex_gioco;

box_x0 = cav_x0 - bordo;
box_y0 = cav_y0 - bordo;
box_w  = cav_w + 2*bordo;
box_h  = cav_h + 2*bordo;

z_disp  = fronte_t + pan_t + gioco;    // retro del display
z_split = z_disp + (cornice_interna ? ci_t : 0);   // tra cornice e retro
z_fondo = z_disp + dietro;              // faccia interna del fondo
z_tot   = z_fondo + fondo_t;

// Tang in coordinate "davanti"
tang_y1  = pan_h - tang_dal_bordo_alto;     // lato lungo vicino al bordo alto
tang_y0  = tang_y1 - tang_w;
tang_yc  = (tang_y0 + tang_y1) / 2;
// lungo X: dalla punta HDMI alla punta USB
tang_tot = tang_hdmi + tang_l + tang_usb;
function sx(d) = (usb_lato == "destra") ? d : pan_w - d;   // distanza dal bordo HDMI -> X
pcb_xa   = sx(tang_dalla_fine + tang_hdmi);                // bordo scheda lato HDMI
pcb_xb   = sx(tang_dalla_fine + tang_hdmi + tang_l);       // bordo scheda lato USB
usb_dir  = (usb_lato == "destra") ? 1 : -1;

z_pcb0   = z_disp + tang_spess;                // faccia della scheda verso il display
z_pcb1   = z_pcb0 + tang_pcb;                  // faccia con i componenti
z_usb_c  = z_pcb1 + 1.6;                        // centro della USB-C

echo(str("Scatola esterna: ", box_w, " x ", box_h, " x ", z_tot, " mm"));
echo(str("Corridoio USB: dalla spina alla parete ",
         (usb_lato == "destra") ? (cav_x0 + cav_w) - (pcb_xb + tang_usb)
                                : (pcb_xb - tang_usb) - cav_x0, " mm"));

// =============================================================================
// Pezzi
// =============================================================================
module arrotondato(w, h, t, r) {
    hull() for (x = [r, w - r], y = [r, h - r])
        translate([x, y, 0]) cylinder(r = r, h = t);
}

module guscio(z0, z1) {
    translate([box_x0, box_y0, z0]) arrotondato(box_w, box_h, z1 - z0, raggio);
}

module viti_xy() {
    for (x = [box_x0 + bordo/2, box_x0 + box_w - bordo/2],
         y = [box_y0 + bordo/2, box_y0 + box_h - bordo/2])
        translate([x, y, 0]) children();
}

// --- FRONTALE --------------------------------------------------------------------
module frontale() {
    difference() {
        guscio(0, z_split);
        // tasca del display
        translate([cav_x0, cav_y0, fronte_t]) cube([cav_w, cav_h, z_split]);
        // finestra con smusso verso l'esterno
        hull() {
            translate([vis_sx, vis_bot, fronte_t - eps])
                cube([pan_w - vis_sx - vis_dx, pan_h - vis_top - vis_bot, eps]);
            translate([vis_sx - smusso, vis_bot - smusso, -eps])
                cube([pan_w - vis_sx - vis_dx + 2*smusso,
                      pan_h - vis_top - vis_bot + 2*smusso, eps]);
        }
        // fori pilota delle viti
        viti_xy() translate([0, 0, 1.2]) cylinder(d = vite_pilota, h = z_split);
        // passaggio della spina USB nella parete (la spina scende sotto z_split)
        if (z_usb_c - usb_spina_h/2 < z_split)
            translate([(usb_lato == "destra") ? cav_x0 + cav_w - eps : box_x0 - eps,
                       tang_yc - usb_spina_w/2, z_usb_c - usb_spina_h/2])
                cube([bordo + 2*eps, usb_spina_w, z_split - (z_usb_c - usb_spina_h/2) + eps]);
    }
}

// --- CORNICETTA INTERNA ---------------------------------------------------------------
// La cornicetta e' un anello CHIUSO (serve per l'incastro a pressione):
//  - sul lato basso diventa un ponte sopra il flat del display;
//  - dove passa la spina USB diventa un ponte sopra la spina.
ci_x0 = cav_x0 + ci_gioco;  ci_x1 = cav_x0 + cav_w - ci_gioco;
ci_y0 = cav_y0 + ci_gioco;  ci_y1 = cav_y0 + cav_h - ci_gioco;
// ponte USB (coordinate della cornicetta: z = 0 sul retro del display)
pu_z0  = z_usb_c + usb_spina_h/2 + ponte_usb_gioco - z_disp;
pu_z1  = pu_z0 + ponte_usb_t;
ci_l_sx = (usb_lato == "destra") ? ci_l_hdmi : ci_l_usb;
ci_l_dx = (usb_lato == "destra") ? ci_l_usb  : ci_l_hdmi;
pu_xa  = (usb_lato == "destra") ? pan_w - ci_l_usb : ci_x0;
pu_xb  = (usb_lato == "destra") ? ci_x1 : ci_l_usb;
// controllo: la cornicetta non deve finire sotto la Tang
if (cornice_interna) {
    if (pan_h - ci_l_alto < tang_y1 + 0.5)
        echo("ATTENZIONE: ci_l_alto troppo largo, la cornicetta tocca la Tang");
    if ((usb_lato == "destra") ? (ci_l_hdmi > pcb_xa - 0.5) : (pan_w - ci_l_hdmi < pcb_xa + 0.5))
        echo("ATTENZIONE: ci_l_hdmi troppo largo, la cornicetta tocca la Tang");
}
pu_ya  = tang_yc - usb_spina_w/2 - solco_parete - ponte_usb_pil;
pu_yb  = tang_yc + usb_spina_w/2 + solco_parete + ponte_usb_pil;

module cornice_int() {
    x0 = ci_x0; x1 = ci_x1; y0 = ci_y0; y1 = ci_y1;
    difference() {
        union() {
            difference() {
                translate([x0, y0, 0]) cube([x1 - x0, y1 - y0, ci_t]);
                translate([ci_l_sx, ci_l_basso, -eps])
                    cube([pan_w - ci_l_sx - ci_l_dx, pan_h - ci_l_basso - ci_l_alto, ci_t + 2*eps]);
            }
            // lato basso piu' alto: ponte sopra il flat
            translate([x0, y0, 0]) cube([x1 - x0, ci_l_basso - y0, ponte_flat_h + ci_t]);
            // ponte sopra la spina USB, con due pilastrini
            translate([pu_xa, pu_ya, 0]) cube([pu_xb - pu_xa, pu_yb - pu_ya, pu_z1]);
            // costoline da schiacciare
            costole(x0, x1, y1, true);
            costole(y0, y1, x0, false, -1);
            costole(y0, y1, x1, false, 1);
            costole(x0, x1, y0 + ci_costola_d - 2*ci_costola_s, true);   // lato basso
        }
        // luce del ponte sul flat (fuori dal flat la cornicetta appoggia sul vetro)
        fa = (flat_da_sx < 0) ? x0 + ci_angolo : flat_da_sx - flat_margine;
        fb = (flat_larg  < 0) ? x1 - ci_angolo : flat_da_sx + flat_larg + flat_margine;
        translate([fa, y0 - 2, -eps])
            cube([fb - fa, ci_l_basso - y0 + 2 + eps, ponte_flat_h + eps]);
        // luce del ponte USB: la spina passa sotto
        translate([pu_xa - 1, tang_yc - usb_spina_w/2, -eps])
            cube([pu_xb - pu_xa + 2, usb_spina_w, pu_z0 + eps]);
        // dentro il ponte USB, al posto delle pareti del solco: solo i pilastrini
        for (y = [tang_yc - usb_spina_w/2 - solco_parete, tang_yc + usb_spina_w/2])
            translate([pu_xa - 1, y, -eps]) cube([pu_xb - pu_xa + 2, solco_parete, pu_z0 + eps]);
    }
}
// costoline lungo un lato: orizz = lato parallelo a X (in y = pos), altrimenti a Y (in x = pos)
module costole(a, b, pos, orizz, verso = 1) {
    n = floor((b - a) / ci_passo);
    for (i = [0 : n]) {
        t = a + (b - a) * (i + 0.5) / (n + 1);
        if (orizz) translate([t, pos - ci_costola_d/2 + ci_costola_s, 0]) cylinder(d = ci_costola_d, h = ci_t);
        else translate([pos + verso*(ci_costola_s - ci_costola_d/2), t, 0]) cylinder(d = ci_costola_d, h = ci_t);
    }
}

// --- RETRO -------------------------------------------------------------------------
module retro() {
    difference() {
        union() {
            difference() {
                guscio(z_split, z_tot);
                translate([cav_x0, cav_y0, z_split - eps]) cube([cav_w, cav_h, z_fondo - z_split + eps]);
            }
            // battuta che tiene il display (non sul lato basso, dove passa il flat)
            if (!cornice_interna) battuta();
            // perni che premono la Tang contro il display
            premi_tang();
            // pareti del solco USB: lo separano dall'interno della scatola
            if (usb_solco) solco_pareti();
            // perni dei tastini (sotto le linguette)
            for (p = pulsanti()) translate([p[0], p[1], z_pcb1 + btn_alto + tasto_gioco])
                cylinder(d = 2.6, h = z_fondo - (z_pcb1 + btn_alto + tasto_gioco) + eps);
        }
        // fori delle viti con sede per la testa
        viti_xy() {
            translate([0, 0, z_split - eps]) cylinder(d = vite_foro, h = z_tot);
            translate([0, 0, z_tot - vite_testa_h]) cylinder(d = vite_testa, h = vite_testa_h + eps);
        }
        // corridoio USB: apertura nella parete per far passare la spina
        translate([(usb_lato == "destra") ? cav_x0 + cav_w - eps : box_x0 - eps,
                   tang_yc - usb_spina_w/2, z_usb_c - usb_spina_h/2])
            cube([bordo + 2*eps, usb_spina_w, usb_spina_h]);
        // solco USB aperto sul retro, dal connettore fino al bordo
        if (usb_solco) solco_vuoto();
        // spazio per il ponte USB della cornicetta
        if (cornice_interna)
            translate([pu_xa - 0.3, pu_ya - 0.3, z_disp - eps])
                cube([pu_xb - pu_xa + 0.6, pu_yb - pu_ya + 0.6, pu_z1 + 0.3 + eps]);
        // foro HDMI (facoltativo)
        if (hdmi_foro)
            translate([(usb_lato == "destra") ? box_x0 - eps : cav_x0 + cav_w - eps,
                       tang_yc - hdmi_w/2, z_pcb1 + tang_alto/2 - hdmi_h/2])
                cube([bordo + 2*eps, hdmi_w, hdmi_h]);
        // linguette flessibili dei tastini: taglio a U nel fondo
        for (p = pulsanti()) translate([p[0], p[1], z_fondo - eps]) lingua_taglio();
        // finestrella dei LED
        if (led_finestra)
            translate([sx(tang_dalla_fine + tang_hdmi + led_dal_bordo_hdmi) - led_lungh/2,
                       tang_y1 - led_dal_lato - led_larg/2, z_fondo - eps])
                cube([led_lungh, led_larg, fondo_t + 2*eps]);
    }
}

// --- solco USB ---------------------------------------------------------------
usb_punta = pcb_xb + usb_dir*tang_usb;       // faccia del connettore USB-C
solco_x0  = (usb_dir > 0) ? usb_punta - 0.5 : box_x0 - eps;
solco_x1  = (usb_dir > 0) ? box_x0 + box_w + eps : usb_punta + 0.5;

module solco_vuoto() {
    translate([solco_x0, tang_yc - usb_spina_w/2, z_disp])
        cube([solco_x1 - solco_x0, usb_spina_w, z_tot - z_disp + eps]);
}
module solco_pareti() {
    for (y = [tang_yc - usb_spina_w/2 - solco_parete, tang_yc + usb_spina_w/2]) {
        translate([solco_x0, y, z_split]) cube([solco_x1 - solco_x0, solco_parete, z_fondo - z_split + eps]);
        // sotto z_split (dentro l'apertura della cornicetta) fino al display
        if (cornice_interna) {
            xa = (usb_dir > 0) ? solco_x0 : ci_l_usb + 0.3;
            xb = (usb_dir > 0) ? pan_w - ci_l_usb - 0.3 : solco_x1;
            translate([xa, y, z_disp + 0.2]) cube([xb - xa, solco_parete, z_split - z_disp]);
        }
    }
    // chiusura in testa, dalla parte della Tang, sopra il connettore
    // (la spina entra dall'alto: lascio aperto, la Tang fa da fondo)
}

function pulsanti() = [
    [pcb_xb - usb_dir*btn_dal_bordo_usb, tang_y0 + btn_dal_lato],
    [pcb_xb - usb_dir*btn_dal_bordo_usb, tang_y1 - btn_dal_lato]
];

// taglio a U: la linguetta resta attaccata dal lato verso l'HDMI
module lingua_taglio() {
    L = tasto_lingua_l; W = tasto_lingua_w; c = tasto_taglio;
    // la linguetta si estende verso l'interno della scheda (verso l'HDMI)
    mirror([usb_dir < 0 ? 1 : 0, 0, 0])
    difference() {
        translate([-L + W/2, -W/2 - c, 0]) cube([L + c, W + 2*c, fondo_t + 2*eps]);
        translate([-L + W/2 - eps, -W/2, -eps]) cube([L, W, fondo_t + 4*eps]);
    }
}

module battuta() {
    l = 1.5;   // quanto entra sotto il bordo del vetro
    h = 1.2;
    translate([0, 0, z_disp]) {
        // alto
        translate([cav_x0, cav_y0 + cav_h - l, 0]) cube([cav_w, l, h]);
        // sinistra e destra (lasciando libera la zona della Tang)
        for (x = [cav_x0, cav_x0 + cav_w - l])
            translate([x, cav_y0 + flex_gioco + 10, 0]) cube([l, cav_h - flex_gioco - 10, h]);
    }
}

module premi_tang() {
    h0 = z_pcb1 - 0.2;   // preme un filo sulla scheda (c'e' la spugna sotto)
    for (dx = [12, tang_l - 18], y = [tang_y0 + 1.2, tang_y1 - 1.2])
        translate([min(pcb_xa, pcb_xb) + dx, y, h0])
            cylinder(d = 2.2, h = z_fondo - h0 + eps);
}

// --- sagome per la vista d'insieme --------------------------------------------------
module display_finto() {
    color("dimgray") translate([0, 0, fronte_t]) cube([pan_w, pan_h, pan_t]);
    color("black") translate([vis_sx, vis_bot, fronte_t - 0.05])
        cube([pan_w - vis_sx - vis_dx, pan_h - vis_top - vis_bot, 0.1]);
}
module tang_finta() {
    color("darkgreen") translate([min(pcb_xa, pcb_xb), tang_y0, z_pcb0]) cube([tang_l, tang_w, tang_pcb]);
    color("silver") translate([usb_dir > 0 ? pcb_xb - 7 : pcb_xb - 1, tang_yc - 4.5, z_pcb1])
        cube([8, 9, 3.2]);
    color("silver") translate([usb_dir > 0 ? pcb_xa - tang_hdmi : pcb_xa - 12 + tang_hdmi, tang_yc - 7.5, z_pcb1])
        cube([12, 15, tang_alto]);
    for (p = pulsanti()) color("white") translate([p[0] - 1.5, p[1] - 1.5, z_pcb1]) cube([3, 3, btn_alto]);
}

// --- LEGGIO --------------------------------------------------------------------------
// Profilo nel piano Y-Z (Y orizzontale verso chi guarda, Z verso l'alto),
// estruso lungo X. Coordinate "della scatola": s sale lungo il retro dal bordo
// d'appoggio, t va dal retro verso il davanti.
lg_a  = leggio_incl;
lg_T  = z_tot;
lg_z0 = leggio_sedile*cos(lg_a) + leggio_schiena*sin(lg_a) + 2;   // quota dello spigolo
function lgp(s, t) = [-s*sin(lg_a) + t*cos(lg_a), lg_z0 + s*cos(lg_a) + t*sin(lg_a)];
// un pezzo rettangolare (in s,t) con il suo "sostegno" fino a terra
module lg_pezzo(s0, s1, t0, t1, dietro = 0) {
    pts = [lgp(s0, t0), lgp(s1, t0), lgp(s1, t1), lgp(s0, t1)];
    hull() {
        polygon(pts);
        for (q = pts) translate([q[0] - dietro, 0]) square([eps + dietro, eps]);
    }
}
lg_tf = lg_T + leggio_gioco;   // faccia interna del bordino
module leggio_profilo_sedile() {
    // piano sotto il bordo della scatola + bordino davanti
    lg_pezzo(-leggio_sedile, 0, -leggio_schiena, lg_tf + leggio_labbro_t);
    // il bordino NON scende a terra: sotto il suo lato interno c'e' la scatola
    polygon([lgp(-leggio_sedile, lg_tf), lgp(leggio_labbro_h, lg_tf),
             lgp(leggio_labbro_h, lg_tf + leggio_labbro_t), lgp(-leggio_sedile, lg_tf + leggio_labbro_t)]);
}
module leggio_profilo_braccio() {
    leggio_profilo_sedile();
    lg_pezzo(-leggio_sedile, leggio_alt, -leggio_schiena, 0, leggio_coda);
}
module leggio() {
    difference() {
        leggio_pieno();
        // tacca poco profonda nei bracci dove passa il solco della USB, nei
        // due versi (scatola dritta o capovolta): lascia spazio al cavo
        g0 = tang_yc - usb_spina_w/2 - solco_parete - 1;
        g1 = tang_yc + usb_spina_w/2 + solco_parete + 1;
        yc = box_y0 + box_h/2;
        sul_leggio() for (b = [[g0, g1], [2*yc - g1, 2*yc - g0]])
            translate([box_x0 - 1, b[0], z_tot - eps])
                cube([box_w + 2, b[1] - b[0], 2 + eps]);
    }
}
module leggio_pieno() {
    x0 = box_x0; w = box_w;
    module estrudi(x, l) translate([x, 0, 0]) rotate([90, 0, 90]) linear_extrude(l) children();
    // sedile e bordino per tutta la larghezza
    estrudi(x0, w) leggio_profilo_sedile();
    // due bracci alle estremita'
    for (x = [x0, x0 + w - leggio_braccio]) estrudi(x, leggio_braccio) leggio_profilo_braccio();
    // traversa a terra dietro, tra i due bracci
    yb = lgp(leggio_alt, -leggio_schiena)[0] - leggio_coda;
    translate([x0, yb, 0]) cube([w, leggio_coda + 4, leggio_traversa]);
}
// la scatola appoggiata sul leggio (bordo d'appoggio = lato a y = box_y0)
module sul_leggio() {
    multmatrix([[1, 0, 0, 0],
                [0, -sin(lg_a), -cos(lg_a), box_y0*sin(lg_a) + z_tot*cos(lg_a)],
                [0,  cos(lg_a), -sin(lg_a), lg_z0 - box_y0*cos(lg_a) + z_tot*sin(lg_a)],
                [0, 0, 0, 1]])
        children();
}
yb_ingombro = lgp(leggio_alt, -leggio_schiena)[0] - leggio_coda;
echo(str("Leggio: ", box_w, " mm di larghezza, profondita' a terra ",
         lgp(0, lg_tf + leggio_labbro_t)[0] - yb_ingombro, " mm"));

// =============================================================================
if (parte == "frontale") {
    frontale();
} else if (parte == "cornice") {
    cornice_int();
} else if (parte == "retro") {
    // girato per la stampa: fondo sul piatto. Ruotato (non specchiato!) di 180
    // gradi attorno all'asse X: una volta stampato lo si rigira e combacia.
    translate([0, 0, z_tot]) rotate([180, 0, 0]) retro();
} else if (parte == "leggio") {
    leggio();
} else if (parte == "in_piedi") {
    color("tan") leggio();
    sul_leggio() {
        color("lightsteelblue") frontale();
        display_finto();
        color("lightsteelblue", 0.8) retro();
    }
} else if (parte == "esploso") {
    color("lightsteelblue") frontale();
    display_finto();
    if (cornice_interna) translate([0, 0, z_disp + 8]) color("orange") cornice_int();
    tang_finta();
    translate([0, 0, 20]) color("lightsteelblue", 0.8) retro();
} else {
    color("lightsteelblue") frontale();
    display_finto();
    tang_finta();
    if (cornice_interna) translate([0, 0, z_disp]) color("orange") cornice_int();
    color("lightsteelblue", 0.5) retro();
}

// =============================================================================
// Note di stampa
//   FRONTALE: faccia esterna sul piatto, senza supporti.
//   CORNICE : come esce (lato che tocca il vetro sul piatto). I due "ponti"
//             si stampano a ponte: quello sulla USB e' corto (circa 15 mm);
//             quello sul flat e' lungo quanto la luce (flat_da_sx/flat_larg):
//             se resta molto lungo, attiva i supporti solo li'.
//   RETRO   : fondo sul piatto (l'STL e' gia' girato), senza supporti.
//   LEGGIO  : come esce, appoggiato sulla base, senza supporti (i bracci
//             pendono di leggio_incl gradi: fino a 45 nessun problema).
// =============================================================================
