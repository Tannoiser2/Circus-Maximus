class_name Tema
## Grafica dell'interfaccia: colori del Circo (marmo, sabbia, terracotta, porpora, oro), caratteri romani.
## Cinzel per i titoli (lettere da iscrizione), Marcellus per pulsanti ed etichette, EB Garamond per i testi.

const MARMO := Color(0.95, 0.92, 0.85)
const SABBIA := Color(0.91, 0.84, 0.66)
const PERGAMENA := Color(0.97, 0.93, 0.80)
const TERRACOTTA := Color(0.62, 0.24, 0.14)
const PORPORA := Color(0.36, 0.08, 0.16)
const ORO := Color(0.86, 0.68, 0.24)
const BRONZO := Color(0.55, 0.38, 0.17)
const INCHIOSTRO := Color(0.16, 0.11, 0.07)
const NOTTE := Color(0.10, 0.07, 0.05)
const VERDE := Color(0.24, 0.47, 0.22)

static var _titolo: Font
static var _testo: Font
static var _lungo: Font
static var _lungo_g: Font
static var tema: Theme

static func carica() -> void:
	if tema != null:
		return
	_titolo = load("res://assets/font/Cinzel[wght].ttf")
	var tv := FontVariation.new()
	tv.base_font = _titolo
	tv.variation_opentype = {"wght": 700}
	_titolo = tv
	_testo = load("res://assets/font/Marcellus-Regular.ttf")
	var g: Font = load("res://assets/font/EBGaramond[wght].ttf")
	var lv := FontVariation.new()
	lv.base_font = g
	lv.variation_opentype = {"wght": 500}
	_lungo = lv
	var lg := FontVariation.new()
	lg.base_font = g
	lg.variation_opentype = {"wght": 700}
	_lungo_g = lg
	tema = Theme.new()
	tema.default_font = _testo
	tema.default_font_size = 24
	# pulsanti: terracotta con bordo d'oro
	tema.set_stylebox("normal", "Button", _box(TERRACOTTA, ORO, 3, 10))
	tema.set_stylebox("hover", "Button", _box(TERRACOTTA.lightened(0.12), ORO.lightened(0.2), 3, 10))
	tema.set_stylebox("pressed", "Button", _box(PORPORA, ORO, 3, 10))
	tema.set_stylebox("disabled", "Button", _box(Color(0.45, 0.38, 0.33), Color(0.6, 0.55, 0.45), 2, 10))
	tema.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	tema.set_color("font_color", "Button", MARMO)
	tema.set_color("font_hover_color", "Button", Color.WHITE)
	tema.set_color("font_pressed_color", "Button", ORO.lightened(0.3))
	tema.set_color("font_disabled_color", "Button", Color(0.8, 0.76, 0.7))
	tema.set_font_size("font_size", "Button", 24)
	tema.set_color("font_color", "Label", INCHIOSTRO)
	tema.set_stylebox("panel", "PanelContainer", _box(PERGAMENA, BRONZO, 3, 12))
	tema.set_stylebox("panel", "Panel", _box(PERGAMENA, BRONZO, 3, 12))
	tema.set_stylebox("normal", "LineEdit", _box(MARMO, BRONZO, 2, 8))
	tema.set_stylebox("focus", "LineEdit", _box(MARMO, ORO, 3, 8))
	tema.set_color("font_color", "LineEdit", INCHIOSTRO)
	tema.set_color("font_color", "CheckBox", INCHIOSTRO)
	tema.set_color("font_hover_color", "CheckBox", PORPORA)
	tema.set_color("font_pressed_color", "CheckBox", INCHIOSTRO)
	tema.set_color("font_hover_pressed_color", "CheckBox", PORPORA)
	tema.set_color("font_focus_color", "CheckBox", INCHIOSTRO)
	tema.set_stylebox("focus", "CheckBox", StyleBoxEmpty.new())
	tema.set_stylebox("normal", "OptionButton", _box(TERRACOTTA, ORO, 2, 8))
	tema.set_stylebox("hover", "OptionButton", _box(TERRACOTTA.lightened(0.1), ORO, 2, 8))
	tema.set_stylebox("pressed", "OptionButton", _box(PORPORA, ORO, 2, 8))
	tema.set_stylebox("focus", "OptionButton", StyleBoxEmpty.new())
	tema.set_color("font_color", "OptionButton", MARMO)
	tema.set_stylebox("panel", "PopupMenu", _box(PERGAMENA, BRONZO, 2, 8))
	tema.set_color("font_color", "PopupMenu", INCHIOSTRO)
	tema.set_color("font_hover_color", "PopupMenu", PORPORA)
	tema.set_font_size("font_size", "PopupMenu", 24)
	tema.set_stylebox("hover", "PopupMenu", _box(SABBIA, ORO, 1, 4))
	tema.set_color("default_color", "RichTextLabel", INCHIOSTRO)
	tema.set_font("normal_font", "RichTextLabel", _lungo)
	tema.set_font("bold_font", "RichTextLabel", _lungo_g)
	tema.set_font_size("normal_font_size", "RichTextLabel", 24)
	tema.set_font_size("bold_font_size", "RichTextLabel", 24)
	tema.set_stylebox("slider", "HSlider", _box(SABBIA, BRONZO, 2, 6))
	tema.set_constant("separation", "VBoxContainer", 8)
	tema.set_constant("separation", "HBoxContainer", 8)

static func _box(fondo: Color, bordo: Color, spessore: int, raggio: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = bordo
	s.set_border_width_all(spessore)
	s.set_corner_radius_all(raggio)
	s.content_margin_left = maxi(14, spessore + 12)
	s.content_margin_right = maxi(14, spessore + 12)
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	s.shadow_color = Color(0, 0, 0, 0.25)
	s.shadow_size = 3
	return s

static func box(fondo: Color, bordo := BRONZO, spessore := 3, raggio := 12) -> StyleBoxFlat:
	return _box(fondo, bordo, spessore, raggio)

static func titolo() -> Font:
	carica()
	return _titolo

static func testo() -> Font:
	carica()
	return _testo

static func lungo() -> Font:
	carica()
	return _lungo

## Etichetta con larghezza minima: mai colonne con una lettera per riga.
static func etichetta(t: String, size := 24, col := INCHIOSTRO, font: Font = null, a_capo := false, min_w := 0.0) -> Label:
	carica()
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if font:
		l.add_theme_font_override("font", font)
	if a_capo:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = maxf(min_w, 160.0)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elif min_w > 0:
		l.custom_minimum_size.x = min_w
	return l

static func pulsante(t: String, size := 24, min_w := 120.0) -> Button:
	carica()
	var b := Button.new()
	b.text = t
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = Vector2(min_w, 48)
	b.focus_mode = Control.FOCUS_NONE
	return b

static func pannello(fondo := PERGAMENA, bordo := BRONZO) -> PanelContainer:
	carica()
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _box(fondo, bordo, 3, 14))
	return p

static func colore(f: String) -> Color:
	return Dati.COLORI_FAZIONI.get(f, Color.GRAY)

## Colore leggibile del testo sopra il colore della fazione.
static func su_colore(f: String) -> Color:
	var c := colore(f)
	return INCHIOSTRO if c.get_luminance() > 0.55 else MARMO
