# Circus Maximus

Versione digitale in italiano di **Circus Maximus** (Avalon Hill, 2a edizione): corse di bighe nel Circo Massimo,
realizzata in Godot 4 per la ludoteca di [tannoiser2.github.io](https://tannoiser2.github.io).

## Che cosa c'è

- Gioco base, gioco avanzato (relitti, cavalli in fuga, aurighi trascinati e a piedi, colpi critici),
  stagione di dieci corse (scuderie, acquisti, ferite, esperienza, colpi bassi, sorveglianza, scommesse a quota)
  e le regole facoltative del General (partenza a due dadi, frusta scritta, pioggia e fango, critici ai cavalli,
  carcasse, biga su misura a 32 punti con falci, frusta lunga, polvere, coltello e lancia).
- Tabellone originale con le tabelle rifatte in italiano (vista 2D) e Circo Massimo ricostruito in 3D: arena di
  sabbia con polvere sollevata dalle quadrighe, spalti, carceres, spina con obelisco, mete, uova e delfini.
  Le tabelle compaiono dal basso, le righe scorrono fino al tiro uscito e mostrano l'esito.
- Fino a 8 bighe; ogni fazione può essere guidata da questo schermo, dal computer, da un telefono o online.
- TV e telefoni: la pista sulla TV, ognuno decide dal telefono inquadrando il QR code (`web/telefono.html`).
- Corse online con stanze Firebase (`circusmaximus/rooms`), salvataggi locali e in rete.
- Replay finale continuo, tutorial guidato, regolamento completo impaginato senza barre di scorrimento.

## Struttura

- `scripts/motore.gd` regole e stato della corsa; `scripts/dati.gd` tabelle; `scripts/pista.gd` geometria ricavata dal tabellone (`assets/pista.json`).
- `scripts/ia.gd` le fazioni del computer; `scripts/main.gd` interfaccia; `scripts/mondo3d.gd` e `scripts/circo3d.gd` la vista 3D.
- `scripts/regolamento.gd`, `scripts/tutorial.gd`, `scripts/campagna.gd`.
- `assets/3d` cavalli, auriga, biga e comparse (modelli semplificati, riggati e animati con Blender).
- `tests/sim.gd` corse automatiche; `tests/campagna_sim.gd` due corse di stagione; `tests/foto.gd` schermate.

## Pubblicazione

`tools/costruisci_web.sh` esporta in `build/web`. Il workflow `.github/workflows/pages.yml` pubblica su GitHub Pages
(a mano o con un commit che contiene `[pubblica]`); la ludoteca raccoglie la scheda da `ludoteca/`.
