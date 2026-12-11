// =============================================================================
// Z80-Crt - contenitore v2: display 5" (800x480) + Tang Nano 9K
//
// Cinque pezzi:
//   FRONTALE : cornice con la finestra del display (come la v1).
//   PIASTRA  : prende il posto della cornicetta. Si incastra a pressione nella
//              cornice e tiene fermo il display; isola il retro metallico del
//              display e porta la CULLA della Tang: la scheda entra a scatto
//              tra quattro ganci e quattro fermi, cosi' spingendo o tirando la
//              USB la forza va nella piastra e non nel flat. Dove ci sono la
//              schedina arancione e il flat la piastra e' aperta.
//   RETRO    : coperchio con una finestra sopra la Tang (LED e pulsanti a
//              vista), il canale aperto per la spina USB e il foro HDMI.
//   SPORTELLO: chiude la finestra: due dentini dal lato HDMI, una vite dal
//              lato USB. Il cavo USB resta collegato a sportello chiuso.
//   LEGGIO   : supporto a 30 gradi (come la v1).
//
// Uso: imposta "parte" qui sotto, F6, esporta STL.
//
// Coordinate (guardando il display DA DAVANTI, in orizzontale):
//   X = lato lungo (121 mm), da sinistra a destra. La USB-C punta a sinistra.
//   Y = lato corto (77 mm), dal basso (lato del flat) verso l'alto
//   Z = spessore, 0 = faccia esterna davanti, cresce verso il retro
//
// Misure della Tang prese l'11/12/2026 sul pezzo montato (vedi le note in
// fondo). Tutte le misure in mm.
// =============================================================================

parte = "esploso"; // "frontale" | "piastra" | "retro" | "sportello" | "leggio"
                   // "assemblato" | "esploso" | "in_piedi"

// --- display ----------------------------------------------------------------------
pan_w   = 121;     // vetro
pan_h   = 77;
pan_t   = 4;
vis_sx  = 3.5;  vis_dx = 3.5;  vis_top = 3;  vis_bot = 7;   // bordi dell'area visibile
flex_gioco = 1.5;  // spazio in piu' sul lato basso, dove il flat gira dietro

// --- Tang Nano 9K (posizione misurata) -----------------------------------------------
tang_punta_usb = 38;    // dal bordo del vetro (lato USB) alla punta della USB-C
                        //   = 6 (cornicetta v1) + 32 (misura A)
tang_y0   = 39;         // lato lungo della Tang verso il flat = 6 + 33 (misura B)
tang_l    = 70.4;       // scheda
tang_w    = 26.5;       // = 77 - 6 - 5,5 (misura C) - tang_y0
tang_tot  = 73.8;       // dalla punta USB-C alla punta HDMI
usb_spor  = 1.0;        // sporgenza della USB-C oltre la scheda (il resto e' l'HDMI)
tang_pcb  = 1.6;
usb_w = 9;   usb_alto = 2.6;    // connettore USB-C sopra la scheda
hdmi_w = 15; hdmi_alto = 6.6;   // connettore HDMI sopra la scheda (centrato)
sd_l = 17;   sd_w = 15.2;  sd_alto = 2.5;   // SD sotto la scheda, al lato USB
fpc_x0 = 72; fpc_x1 = 97;       // dove il flat sottile sale al connettore della Tang

// --- schedina arancione del display (sul retro del display) --------------------------
ara_x0 = 45;  ara_x1 = 97;      // lungo X (misure E, G + margine)
ara_y1 = 25;                    // dal bordo basso fin qui (6 + 17, misura F + margine)

// --- piastra e culla --------------------------------------------------------------------
pia_t     = 2.5;   // spessore della piastra (= cornicetta v1: il frontale v1 va ancora bene)
sd_tasca  = 0.6;   // sotto la SD la piastra resta spessa solo tanto (tasca)
sd_luce   = 0.2;   // aria sotto la SD
culla_gioco = 0.2; // gioco attorno alla scheda
binario_w = 1.6;   // larghezza dei binari sotto i bordi lunghi della scheda
gancio_t  = 1.4;   // spessore dei ganci (flessibili)
gancio_l  = 6;     // lunghezza dei ganci
gancio_dente = 0.8;// quanto il dente sporge sopra la scheda
ganci_y0  = [52, 104];        // posizioni (X) dei ganci sul lato verso il flat
ganci_y1  = [52, 78, 104];    // ... e sul lato opposto
fermo_l   = 5;     // fermi alle due estremita', negli angoli
pia_gioco = 0.1;   // gioco verso le pareti della cornice
costola_d = 1.0;   // costoline da schiacciare (incastro a pressione)
costola_s = 0.3;
costola_passo = 25;

// --- scatola ------------------------------------------------------------------------------
gioco     = 0.3;
bordo     = 5;
fronte_t  = 1.6;
fondo_t   = 2.0;
raggio    = 3;
smusso    = 1.2;
vite_foro = 2.9;  vite_pilota = 2.2;  vite_testa = 5.0;  vite_testa_h = 2.2;

// --- retro: finestra, sportello, USB, HDMI -----------------------------------------------
fin_margine  = 2;     // finestra = ingombro della Tang + margine
spo_bordo    = 3;     // lo sportello sborda di tanto oltre la finestra
spo_t        = 1.2;   // spessore dello sportello (sta a filo nella battuta)
spo_gioco    = 0.25;
dente_w      = 4;     // dentini dello sportello (lato HDMI)
dente_y      = [38.75, 65.75];
usb_spina_w  = 13;    // corpo della spina USB (con gioco)
usb_spina_h  = 8;
hdmi_foro    = true;
hdmi_foro_w  = 22;    // per la spina HDMI con il suo corpo in plastica
hdmi_foro_h  = 12;

$fn = 40;
eps = 0.01;

// =============================================================================
// Grandezze derivate
// =============================================================================
cav_x0 = -gioco;               cav_y0 = -gioco - flex_gioco;
cav_w  = pan_w + 2*gioco;      cav_h  = pan_h + 2*gioco + flex_gioco;
box_x0 = cav_x0 - bordo;       box_y0 = cav_y0 - bordo;
box_w  = cav_w + 2*bordo;      box_h  = cav_h + 2*bordo;

// Tang (z relative al retro del display)
pcb_x0  = tang_punta_usb + usb_spor;      // bordo scheda lato USB
pcb_x1  = pcb_x0 + tang_l;                // bordo scheda lato HDMI
hdmi_punta = tang_punta_usb + tang_tot;
tang_y1 = tang_y0 + tang_w;
tang_yc = (tang_y0 + tang_y1) / 2;
pcb_z0  = sd_tasca + sd_luce + sd_alto;   // faccia della scheda verso il display
pcb_z1  = pcb_z0 + tang_pcb;              // faccia con i componenti
usb_zc  = pcb_z1 + usb_alto/2;            // centro della USB-C
hdmi_zc = pcb_z1 + hdmi_alto/2;

z_disp  = fronte_t + pan_t + gioco;       // retro del display
z_split = z_disp + pia_t;                 // tra frontale (con piastra) e retro
dietro  = pcb_z1 + hdmi_alto + 0.7;       // spazio interno dietro al display
z_fondo = z_disp + dietro;
z_tot   = z_fondo + fondo_t;

// finestra e battuta dello sportello
fin_x0 = pcb_x0 - 2;              fin_x1 = hdmi_punta + 0.1;
fin_y0 = tang_y0 - fin_margine - 0.5;  fin_y1 = tang_y1 + fin_margine + 0.5;
bat_x0 = fin_x0 - spo_bordo;      bat_x1 = fin_x1 + spo_bordo;
bat_y0 = fin_y0 - spo_bordo;      bat_y1 = fin_y1 + spo_bordo;
vite_spo = [fin_x0 - spo_bordo/2, tang_y0 - 1];     // vite dello sportello

echo(str("Scatola esterna: ", box_w, " x ", box_h, " x ", z_tot, " mm"));
echo(str("Dalla punta HDMI alla faccia esterna: ", box_x0 + box_w - hdmi_punta, " mm"));

// =============================================================================
module arrotondato(w, h, t, r) {
    hull() for (x = [r, w - r], y = [r, h - r]) translate([x, y, 0]) cylinder(r = r, h = t);
}
module guscio(z0, z1) { translate([box_x0, box_y0, z0]) arrotondato(box_w, box_h, z1 - z0, raggio); }
module viti_xy() {
    for (x = [box_x0 + bordo/2, box_x0 + box_w - bordo/2],
         y = [box_y0 + bordo/2, box_y0 + box_h - bordo/2]) translate([x, y, 0]) children();
}

// --- FRONTALE -----------------------------------------------------------------------
module frontale() {
    difference() {
        guscio(0, z_split);
        translate([cav_x0, cav_y0, fronte_t]) cube([cav_w, cav_h, z_split]);
        hull() {
            translate([vis_sx, vis_bot, fronte_t - eps])
                cube([pan_w - vis_sx - vis_dx, pan_h - vis_top - vis_bot, eps]);
            translate([vis_sx - smusso, vis_bot - smusso, -eps])
                cube([pan_w - vis_sx - vis_dx + 2*smusso, pan_h - vis_top - vis_bot + 2*smusso, eps]);
        }
        viti_xy() translate([0, 0, 1.2]) cylinder(d = vite_pilota, h = z_split);
        // passaggio della spina USB nella parete, se scende sotto z_split
        if (z_disp + usb_zc - usb_spina_h/2 < z_split)
            translate([box_x0 - eps, tang_yc - usb_spina_w/2, z_disp + usb_zc - usb_spina_h/2])
                cube([bordo + 2*eps, usb_spina_w, z_split]);
    }
}

// --- PIASTRA con la culla (z = 0 sul retro del display) ------------------------------
pia_x0 = cav_x0 + pia_gioco;  pia_x1 = cav_x0 + cav_w - pia_gioco;
pia_y0 = cav_y0 + pia_gioco;  pia_y1 = cav_y0 + cav_h - pia_gioco;

module piastra() {
    difference() {
        union() {
            translate([pia_x0, pia_y0, 0]) cube([pia_x1 - pia_x0, pia_y1 - pia_y0, pia_t]);
            costole(pia_x0, pia_x1, pia_y1, true, 1);
            costole(pia_x0, pia_x1, pia_y0, true, -1);
            costole(pia_y0, pia_y1, pia_x0, false, -1);
            costole(pia_y0, pia_y1, pia_x1, false, 1);
            culla();
        }
        // aperta sopra la schedina arancione e dove il flat gira dal davanti
        translate([ara_x0, pia_y0 - 2, -eps]) cube([ara_x1 - ara_x0, ara_y1 - pia_y0 + 2, 20]);
        // aperta dove il flat sottile sale al connettore della Tang
        translate([fpc_x0, ara_y1 - 1, -eps]) cube([fpc_x1 - fpc_x0, tang_y0 - ara_y1 + 1, 20]);
        // scanalatura per la spina USB (passa sopra la piastra)
        translate([pia_x0 - 1, tang_yc - usb_spina_w/2, usb_zc - usb_spina_h/2 - 0.5])
            cube([pcb_x0 - pia_x0, usb_spina_w, pia_t]);
        // tasca sotto la SD
        translate([pcb_x0 - 0.5, tang_yc - sd_w/2 - 0.5, pia_t - (pia_t - sd_tasca) + eps])
            cube([sd_l + 1, sd_w + 1, pia_t]);
    }
}

// costoline lungo un lato: orizz = lato parallelo a X (in y = pos), altrimenti a Y
module costole(a, b, pos, orizz, verso) {
    n = floor((b - a) / costola_passo);
    for (i = [0 : n]) {
        t = a + (b - a) * (i + 0.5) / (n + 1);
        off = verso * (costola_s - costola_d/2);
        if (orizz) translate([t, pos + off, 0]) cylinder(d = costola_d, h = pia_t);
        else       translate([pos + off, t, 0]) cylinder(d = costola_d, h = pia_t);
    }
}

module culla() {
    g = culla_gioco;
    // binari sotto i bordi lunghi (interrotti dove sale il flat)
    for (y = [tang_y0, tang_y1 - binario_w]) {
        if (y == tang_y0) {
            translate([pcb_x0, y, 0]) cube([fpc_x0 - pcb_x0, binario_w, pcb_z0]);
            translate([fpc_x1, y, 0]) cube([pcb_x1 - fpc_x1, binario_w, pcb_z0]);
        } else
            translate([pcb_x0, y, 0]) cube([tang_l, binario_w, pcb_z0]);
    }
    // traversa sotto il bordo lato HDMI
    translate([pcb_x1 - 2, tang_y0, 0]) cube([2, tang_w, pcb_z0]);
    // fermi negli angoli (oltre le testate, fuori dai connettori)
    for (x = [pcb_x0 - g - 1.5, pcb_x1 + g], y = [tang_y0, tang_y1 - fermo_l])
        translate([x, y, 0]) cube([1.5, fermo_l, pcb_z1 + 0.8]);
    // ganci a scatto sui lati lunghi
    for (x = ganci_y0) gancio(x, tang_y0 - g, -1);
    for (x = ganci_y1) gancio(x, tang_y1 + g,  1);
}
// gancio: parete flessibile con un dente che si appoggia sopra la scheda.
// y = faccia interna, verso = da che parte sta la parete (-1 = verso y minori)
module gancio(xc, y, verso) {
    h = pcb_z1 + 0.1;                       // sotto il dente: scheda + aria
    translate([xc - gancio_l/2, 0, 0]) rotate([90, 0, 90]) linear_extrude(gancio_l)
        polygon(verso < 0
            ? [[y - gancio_t, 0], [y, 0], [y, h], [y + gancio_dente, h],
               [y, h + 1.4], [y - gancio_t, h + 1.4]]
            : [[y, 0], [y + gancio_t, 0], [y + gancio_t, h + 1.4], [y, h + 1.4],
               [y - gancio_dente, h], [y, h]]);
}

// --- RETRO ---------------------------------------------------------------------------
module retro() {
    difference() {
        union() {
            difference() {
                guscio(z_split, z_tot);
                translate([cav_x0, cav_y0, z_split - eps]) cube([cav_w, cav_h, z_fondo - z_split + eps]);
            }
            // torretta per la vite dello sportello
            translate([vite_spo[0], vite_spo[1], z_fondo - 5]) cylinder(d = 6, h = 5 + eps);
        }
        // viti della scatola
        viti_xy() {
            translate([0, 0, z_split - eps]) cylinder(d = vite_foro, h = z_tot);
            translate([0, 0, z_tot - vite_testa_h]) cylinder(d = vite_testa, h = vite_testa_h + eps);
        }
        // finestra sopra la Tang
        translate([fin_x0, fin_y0, z_fondo - 1]) cube([fin_x1 - fin_x0, fin_y1 - fin_y0, fondo_t + 2]);
        // battuta dello sportello
        translate([bat_x0, bat_y0, z_tot - spo_t]) cube([bat_x1 - bat_x0, bat_y1 - bat_y0, spo_t + eps]);
        // foro pilota della vite dello sportello
        translate([vite_spo[0], vite_spo[1], z_fondo - 5 - eps]) cylinder(d = vite_pilota, h = 10);
        // canale della spina USB: aperto sul retro, dalla parete alla finestra
        translate([box_x0 - eps, tang_yc - usb_spina_w/2, z_disp + usb_zc - usb_spina_h/2])
            cube([fin_x0 - box_x0 + 1, usb_spina_w, z_tot]);
        // foro HDMI nella parete (aperto verso il retro)
        if (hdmi_foro)
            translate([cav_x0 + cav_w - 1, tang_yc - hdmi_foro_w/2, z_disp + hdmi_zc - hdmi_foro_h/2])
                cube([bordo + 2, hdmi_foro_w, z_tot]);
    }
}

// --- SPORTELLO (coordinate di montaggio) ---------------------------------------------
module sportello() {
    g = spo_gioco;
    difference() {
        union() {
            translate([bat_x0 + g, bat_y0 + g, z_tot - spo_t])
                cube([bat_x1 - bat_x0 - 2*g, bat_y1 - bat_y0 - 2*g, spo_t]);
            // dentini: scendono nella finestra lungo il bordo lato HDMI e si
            // infilano sotto il fondo. Si monta inclinato: prima i dentini,
            // poi si abbassa lo sportello e si mette la vite.
            for (y = dente_y) translate([fin_x1 - g - 1.2, y - dente_w/2, 0]) {
                translate([0, 0, z_fondo - 1.4]) cube([1.2, dente_w, z_tot - spo_t - z_fondo + 1.4 + eps]);
                // piede che va sotto il fondo (resta 0,2 mm sotto)
                translate([0, 0, z_fondo - 1.4]) cube([1.2 + g + 1.8, dente_w, 1.2]);
            }
        }
        translate([vite_spo[0], vite_spo[1], z_tot - spo_t - eps]) cylinder(d = vite_foro, h = spo_t + 1);
    }
}

// --- sagome per le viste d'insieme ---------------------------------------------------
module display_finto() {
    color("dimgray") translate([0, 0, fronte_t]) cube([pan_w, pan_h, pan_t]);
    color("orange") translate([ara_x0 + 2, 0, z_disp]) cube([ara_x1 - ara_x0 - 4, ara_y1 - 2, 2]);
}
module tang_finta() {
    translate([0, 0, z_disp]) {
        color("darkgreen") translate([pcb_x0, tang_y0, pcb_z0]) cube([tang_l, tang_w, tang_pcb]);
        color("silver") translate([tang_punta_usb, tang_yc - usb_w/2, pcb_z1]) cube([8, usb_w, usb_alto]);
        color("silver") translate([hdmi_punta - 12, tang_yc - hdmi_w/2, pcb_z1]) cube([12, hdmi_w, hdmi_alto]);
        color("silver") translate([pcb_x0, tang_yc - sd_w/2, pcb_z0 - sd_alto]) cube([sd_l, sd_w, sd_alto]);
        // spina USB inserita
        color("dimgray") translate([tang_punta_usb - 30, tang_yc - 11/2, usb_zc - 7/2]) cube([30, 11, 7]);
    }
}

// --- LEGGIO (come la v1) ---------------------------------------------------------------
leggio_incl    = 30;   // inclinazione all'indietro rispetto alla verticale (gradi)
leggio_gioco   = 0.6;
leggio_sedile  = 3;
leggio_schiena = 3;
leggio_alt     = 45;
leggio_braccio = 16;
leggio_labbro_h = 5;
leggio_labbro_t = 3;
leggio_coda    = 12;
leggio_traversa = 5;
lg_a  = leggio_incl;
lg_T  = z_tot;
lg_z0 = leggio_sedile*cos(lg_a) + leggio_schiena*sin(lg_a) + 2;
function lgp(s, t) = [-s*sin(lg_a) + t*cos(lg_a), lg_z0 + s*cos(lg_a) + t*sin(lg_a)];
module lg_pezzo(s0, s1, t0, t1, dietro = 0) {
    pts = [lgp(s0, t0), lgp(s1, t0), lgp(s1, t1), lgp(s0, t1)];
    hull() {
        polygon(pts);
        for (q = pts) translate([q[0] - dietro, 0]) square([eps + dietro, eps]);
    }
}
lg_tf = lg_T + leggio_gioco;
module leggio_profilo_sedile() {
    lg_pezzo(-leggio_sedile, 0, -leggio_schiena, lg_tf + leggio_labbro_t);
    polygon([lgp(-leggio_sedile, lg_tf), lgp(leggio_labbro_h, lg_tf),
             lgp(leggio_labbro_h, lg_tf + leggio_labbro_t), lgp(-leggio_sedile, lg_tf + leggio_labbro_t)]);
}
module leggio_profilo_braccio() {
    leggio_profilo_sedile();
    lg_pezzo(-leggio_sedile, leggio_alt, -leggio_schiena, 0, leggio_coda);
}
module leggio() {
    x0 = box_x0; w = box_w;
    module estrudi(x, l) translate([x, 0, 0]) rotate([90, 0, 90]) linear_extrude(l) children();
    estrudi(x0, w) leggio_profilo_sedile();
    for (x = [x0, x0 + w - leggio_braccio]) estrudi(x, leggio_braccio) leggio_profilo_braccio();
    yb = lgp(leggio_alt, -leggio_schiena)[0] - leggio_coda;
    translate([x0, yb, 0]) cube([w, leggio_coda + 4, leggio_traversa]);
}
module sul_leggio() {
    multmatrix([[1, 0, 0, 0],
                [0, -sin(lg_a), -cos(lg_a), box_y0*sin(lg_a) + z_tot*cos(lg_a)],
                [0,  cos(lg_a), -sin(lg_a), lg_z0 - box_y0*cos(lg_a) + z_tot*sin(lg_a)],
                [0, 0, 0, 1]])
        children();
}

// =============================================================================
module tutto(esploso = 0) {
    color("lightsteelblue") frontale();
    display_finto();
    translate([0, 0, z_disp + esploso]) color("orange", 0.9) piastra();
    translate([0, 0, 2*esploso]) tang_finta();
    translate([0, 0, 3*esploso]) color("indianred", 0.8) retro();
    translate([0, 0, 4*esploso]) color("lightsteelblue") sportello();
}

if (parte == "frontale") {
    frontale();
} else if (parte == "piastra") {
    piastra();                                   // lato display sul piatto
} else if (parte == "retro") {
    translate([0, 0, z_tot]) rotate([180, 0, 0]) retro();     // fondo sul piatto
} else if (parte == "sportello") {
    translate([0, 0, z_tot]) rotate([180, 0, 0]) sportello(); // faccia esterna sul piatto
} else if (parte == "leggio") {
    leggio();
} else if (parte == "in_piedi") {
    color("tan") leggio();
    sul_leggio() tutto();
} else if (parte == "esploso") {
    tutto(12);
} else {
    tutto();
}

// =============================================================================
// Note
//   Misure (11/12/2026, dal bordo interno della cornicetta v1, che copriva
//   6 mm sui lati e 4 mm dal lato HDMI):
//     A = 32 bordo -> punta USB-C;  B = 33 bordo -> lato Tang;  C = 5,5
//     E = 41, F = 17, G = 22,5, H = 20 (schedina arancione e flat)
//     Tang 70,4 x 26,5, da punta a punta 73,8; SD sotto la USB: 17 x 15,2 x 2,5
//     HDMI largo 15, alto 6,6 sopra la scheda; USB-C alta 2,6.
//   Stampa:
//     FRONTALE : faccia esterna sul piatto, senza supporti.
//     PIASTRA  : lato display sul piatto, senza supporti.
//     RETRO    : fondo sul piatto (l'STL e' gia' girato), senza supporti.
//     SPORTELLO: faccia esterna sul piatto (gia' girato), senza supporti.
//     LEGGIO   : sulla base, senza supporti.
//   Montaggio: display nella cornice, piastra a pressione, Tang a scatto nella
//   culla (prima il lato con i ganci, poi si preme), flat nel connettore,
//   retro con le 4 viti, sportello: dentini nelle feritoie e una vite M2.5.
// =============================================================================
