class_name Dati
## Tabelle e costanti di Circus Maximus (Avalon Hill, 2a edizione), più le regole facoltative del General
## (vol. 17 n. 5). Ogni tabella riporta il numero della regola originale.

const FAZIONI := ["russata", "albata", "prasina", "veneta", "aurata", "purpurea", "flammea", "caerulea"]
const NOMI_FAZIONI := {
	"russata": "Russata", "albata": "Albata", "prasina": "Prasina", "veneta": "Veneta",
	"aurata": "Aurata", "purpurea": "Purpurea", "flammea": "Flammea", "caerulea": "Caerulea",
}
const COLORI_FAZIONI := {
	"russata": Color(0.80, 0.13, 0.11), "albata": Color(0.93, 0.92, 0.88), "prasina": Color(0.10, 0.55, 0.25),
	"veneta": Color(0.10, 0.30, 0.70), "aurata": Color(0.93, 0.78, 0.12), "purpurea": Color(0.55, 0.18, 0.55),
	"flammea": Color(0.93, 0.50, 0.10), "caerulea": Color(0.50, 0.75, 0.95),
}
## Velocità sicura in curva per corsia (1 = interna, accanto alla spina).
const SICURE := [8, 9, 12, 15, 17, 20, 24, 28]

## 3.61 Ferite dell'auriga: dado + modificatore -> caselle (massimo 10).
const FERITE_AURIGA := [0, 5, 6, 6, 7, 7, 8, 9, 10]

## 3.63 Velocità della squadra: [categoria][dado-1] -> velocità dei 4 cavalli (dal primo, a sinistra).
const VELOCITA_SQUADRA := [
	["5434", "4444", "5325", "5424", "5324", "4334"],
	["6445", "6435", "5445", "6335", "5435", "5335"],
	["7447", "7536", "7545", "7436", "6446", "7435"],
]
## 3.64 Resistenza della squadra: [categoria][dado-1].
const RESISTENZA := [
	[36, 33, 30, 27, 24, 21],
	[55, 52, 49, 46, 43, 40],
	[74, 71, 68, 65, 62, 59],
]

## 7.32 Tabella dello sforzo in curva: tiro di 3 dadi meno il modificatore attuale, punti di sforzo 1..9+.
## Il risultato scorre lungo la diagonale: "-", S, SS, J, LH, RH, poi FP.
const SEQ_SFORZO := ["S", "SS", "J", "LH", "RH"]
static func sforzo_curva(tiro: int, punti: int) -> String:
	if punti <= 0:
		return "-"
	var p := mini(punti, 9)
	if tiro <= 4:
		return "-"
	var k: int = mini(tiro, 18) - (14 - p)
	if k < 0:
		return "-"
	if k >= SEQ_SFORZO.size():
		return "FP"
	return SEQ_SFORZO[k]

## 9.42 Frustata contro l'auriga: righe 2..12 (tiro di 2 dadi), colonne fattore -4..+5.
const FRUSTATA := [
	"MMBGWMS-MG",
	"GMGBBWBSGS",
	"B-WMBBWGMB",
	"GBMWMMGBSS",
	"-GBBWGMMBW",
	"G-GGGSSSSS",
	"-G--SWWWWW",
	"MMMS---BWB",
	"MWS--BBW-M",
	"WS-MB-B-B-",
	"SM-WMB-MBB",
]
static func frustata(tiro: int, fattore: int) -> String:
	var f := clampi(fattore, -4, 5)
	var r := clampi(tiro, 2, 12)
	return FRUSTATA[r - 2][f + 4]

## 9.5 Ferite ai cavalli per gli speronamenti (tiro 2 dadi, +3 con le falci, -3 con il carro leggero).
static func ferita_cavallo(tiro: int) -> int:
	if tiro <= 5: return 0
	if tiro <= 8: return 1
	if tiro <= 10: return 2
	if tiro == 11: return 3
	if tiro == 12: return 4
	if tiro == 13: return 5
	if tiro == 14: return 6
	return 8

## 9.54 Danni ai carri: 3 dadi + CDM attaccante - CDM difensore.
static func danni_carri(tiro: int) -> String:
	if tiro <= 6: return "attaccante"
	if tiro <= 9: return "entrambi"
	if tiro <= 12: return "nessuno"
	return "difensore"

## 9.55 Danni alla ruota: 2 dadi (+3 se l'avversario ha le falci, -3 se ha il carro leggero).
static func danno_ruota(tiro: int) -> int:
	if tiro <= 4: return 1
	if tiro <= 7: return 2
	if tiro <= 9: return 3
	if tiro <= 11: return 4
	if tiro == 12: return 5
	if tiro == 13: return 6
	if tiro == 14: return 7
	return 8

## 12.2 Dove cade il relitto: [corsie (negativo = verso sinistra/interno), caselle avanti].
const RELITTO := {
	2: [-1, 3], 3: [2, 5], 4: [0, 0], 5: [0, 2], 6: [0, 1], 7: [1, 3],
	8: [-1, 1], 9: [1, 4], 10: [3, 2], 11: [4, 6], 12: [-3, 4],
}

## 13.1 Colpi critici (dopo un risultato W).
const CRITICI := {
	2: "trascinato", 3: "ferita_grave", 4: "braccio", 5: "occhio", 6: "sorpresa", 7: "ferita_profonda",
	8: "-", 9: "-", 10: "-", 11: "-", 12: "impigliato",
}

## 14.3 Investire un relitto: 3 dadi meno CDM.
static func sul_relitto(tiro: int) -> String:
	if tiro <= 8: return "-"
	if tiro <= 10: return "J"
	if tiro == 11: return "ruote"
	if tiro <= 13: return "zoppi"
	if tiro == 14: return "zoppi_gravi"
	if tiro <= 16: return "pericolo"
	return "FP"

## 21.41 Cavallo nuovo (campagna): [tiro 2..12][spesa 500..4000 a passi di 500].
const CAVALLO_NUOVO := [
	[3, 4, 5, 6, 7, 8, 8, 8],
	[2, 3, 4, 5, 6, 7, 7, 8],
	[2, 2, 3, 4, 5, 6, 7, 7],
	[2, 2, 2, 3, 4, 5, 6, 7],
	[2, 2, 2, 2, 3, 4, 5, 6],
	[2, 2, 2, 2, 2, 3, 4, 5],
	[2, 2, 2, 2, 3, 4, 5, 6],
	[2, 3, 3, 4, 4, 5, 6, 7],
	[2, 3, 4, 5, 5, 6, 7, 8],
	[3, 4, 5, 6, 7, 7, 7, 8],
	[4, 5, 6, 7, 8, 8, 8, 8],
]
## 23.1 Esperienza per posizione: [normale, bonus 6+ caselle, bonus 11+ caselle].
const ESPERIENZA := [[14, 3, 5], [8, 2, 3], [4, 1, 2], [1, 1, 1]]
## 21.5 Aurighi nuovi: costo per modificatore 0, +1, +2.
const COSTO_AURIGA := [1500, 2500, 4000]

## --- Regole facoltative del General ---
## Specifiche dettagliate: 32 punti preparazione. Costi.
static func costo_cavallo(v: int) -> int: return v - 1                     # 1..8 -> 0..7
const COSTO_MODIFICATORE := [0, 5, 10, 15]                                 # 0..+3
const FERITE_SPEC := {2: 0, 4: 1, 6: 2, 8: 3, 10: 4, 12: 5}
const RUOTA_SPEC := {2: 0, 4: 1, 6: 2, 8: 3, 10: 4}
static func costo_resistenza(e: int) -> int: return (e - 20) / 5           # 20..80 a passi di 5
const COSTO_FRUSTA := {"normale": 2, "lunga": 4}
const COSTO_FALCI := {"": 0, "sinistra": 4, "destra": 4, "entrambe": 7, "lunghe_sinistra": 6, "lunghe_destra": 6, "lunghe_entrambe": 11}
const COSTO_ARMI := {"polvere": 1, "coltello": 2, "lancia": 4}

## Polvere negli occhi (tiro 2 dadi + mod del difensore).
static func polvere(tiro: int) -> String:
	if tiro <= 2: return "cade"
	if tiro <= 5: return "sbanda_contro"
	if tiro <= 8: return "occhio"
	if tiro <= 10: return "sbanda_via"
	if tiro == 11: return "accecato"
	return "ritorno"
## Coltello lanciato (tiro 2 dadi + mod del difensore).
static func coltello(tiro: int) -> String:
	if tiro <= 2: return "ucciso"
	if tiro <= 6: return "grave"
	if tiro <= 9: return "leggera"
	if tiro == 10: return "cavallo_leggera"
	if tiro == 11: return "cavallo_grave"
	return "cavallo_ucciso"
## Lancia (tiro 2 dadi senza modifiche).
static func lancia(tiro: int) -> String:
	if tiro <= 6: return "grave"
	if tiro <= 9: return "leggera"
	return "ucciso"
## Colpi critici ai cavalli.
static func critico_cavallo(tiro: int) -> int:
	if tiro <= 8: return 0
	if tiro == 9: return 1
	if tiro == 10: return 2
	if tiro == 11: return 3
	return 99   # cavallo ucciso

## Descrizioni dei risultati, per la cronaca.
const NOMI_SFORZO := {
	"-": "nessun effetto", "S": "sbandata (una corsia verso l'esterno)", "SS": "doppia sbandata (due corsie verso l'esterno)",
	"J": "scossone (modificatore -3)", "LH": "ferito il cavallo esterno sinistro", "RH": "ferito il cavallo esterno destro",
	"FP": "la biga si ribalta",
}
const NOMI_FRUSTATA := {
	"-": "nessun effetto", "B": "frena (indietro di una casella, -2 resistenza)", "S": "scarta di lato",
	"M": "perde velocità", "W": "ferito", "G": "afferra la frusta",
}
