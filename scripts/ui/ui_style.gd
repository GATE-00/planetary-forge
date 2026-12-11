class_name UiStyle
extends RefCounted
## Shared look for the Start Menu / Pause Menu / Settings / Loading screens: dark-slate metal panels,
## crisp cyan + amber accents and the bundled Rajdhani typeface (SIL OFL, assets/fonts).

const SLATE_DEEP := Color("070b11")
const SLATE := Color("0d141d")
const SLATE_PANEL := Color("111b27")
const SLATE_RAISED := Color("182534")
const EDGE := Color("2b4258")
const TEXT := Color("d3e6f3")
const TEXT_DIM := Color("7f9ab0")
const CYAN := Palette.CYAN
const AMBER := Palette.AMBER

const FONT_BOLD := "res://assets/fonts/Rajdhani-Bold.ttf"
const FONT_SEMI := "res://assets/fonts/Rajdhani-SemiBold.ttf"

static var _fonts := {}


## Cached font (falls back to the engine default font if the file is missing).
static func font(bold := false, spacing := 0) -> Font:
	var path := FONT_BOLD if bold else FONT_SEMI
	var key := "%s|%d" % [path, spacing]
	if _fonts.has(key):
		return _fonts[key]
	var base: Font = null
	if FileAccess.file_exists(path):
		var ff := FontFile.new()
		if ff.load_dynamic_font(path) == OK:
			base = ff
	if base == null:
		base = ThemeDB.fallback_font
	var f: Font = base
	if spacing != 0 and base is FontFile:
		var fv := FontVariation.new()
		fv.base_font = base
		fv.spacing_glyph = spacing
		f = fv
	_fonts[key] = f
	return f


static func box(bg: Color, border: Color = EDGE, bw := 1, radius := 2, margin := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	return s


## Slate panel with a bright cyan top edge (the "metal plate" look used by every card here).
static func plate(bg := Color(SLATE_PANEL, 0.96), accent := CYAN) -> StyleBoxFlat:
	var s := box(bg, EDGE, 1, 2, 16)
	s.border_width_top = 2
	s.border_color = EDGE
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 10
	return s


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = font(false)
	t.default_font_size = 17
	t.set_font("font", "Label", font(false))
	t.set_color("font_color", "Label", TEXT)
	t.set_font("normal_font", "RichTextLabel", font(false))
	t.set_font("bold_font", "RichTextLabel", font(true))
	t.set_font_size("normal_font_size", "RichTextLabel", 16)
	t.set_color("default_color", "RichTextLabel", TEXT)
	t.set_stylebox("panel", "PanelContainer", plate())
	t.set_stylebox("normal", "Button", box(SLATE_RAISED, EDGE, 1, 2, 8))
	t.set_stylebox("hover", "Button", box(Color("1e3144"), CYAN, 1, 2, 8))
	t.set_stylebox("pressed", "Button", box(Color("0e3b4b"), CYAN, 2, 2, 8))
	t.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 2, 8))
	t.set_stylebox("disabled", "Button", box(Color("101822"), Color("1d2a38"), 1, 2, 8))
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color("4b6074"))
	t.set_stylebox("normal", "LineEdit", box(Color("0a1118"), EDGE, 1, 2, 8))
	t.set_stylebox("focus", "LineEdit", box(Color("0a1118"), CYAN, 1, 2, 8))
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_color("caret_color", "LineEdit", CYAN)
	t.set_stylebox("panel", "ItemList", box(Color("0a1118"), EDGE, 1, 2, 4))
	t.set_stylebox("selected", "ItemList", box(Color("0e3b4b"), CYAN, 1, 2, 2))
	t.set_stylebox("selected_focus", "ItemList", box(Color("0e3b4b"), CYAN, 1, 2, 2))
	t.set_color("font_color", "ItemList", TEXT)
	# Sliders
	var track := box(Color("0a1118"), EDGE, 1, 3, 0)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", box(Color(CYAN, 0.55), CYAN.darkened(0.3), 0, 3, 0))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(CYAN, CYAN, 0, 3, 0))
	# Check boxes use the default icons tinted to the palette
	t.set_color("font_color", "CheckButton", TEXT)
	t.set_color("font_color", "CheckBox", TEXT)
	return t


static func label(text: String, size := 17, color := TEXT, bold := false, spacing := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(bold, spacing))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


## Big menu button: left accent bar on hover, uppercase label, optional dim sub-caption.
static func menu_button(text: String, sub := "", accent := CYAN, height := 52) -> Button:
	if sub != "":
		height = maxi(height, 66)
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, height)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", font(true, 2))
	b.add_theme_font_size_override("font_size", 22)
	var n := box(Color(SLATE_PANEL, 0.82), EDGE, 1, 2, 14)
	n.border_width_left = 3
	n.border_color = EDGE
	var h := box(Color("16293a"), CYAN, 1, 2, 14)
	h.border_width_left = 5
	var p := box(Color("0e3b4b"), accent, 1, 2, 14)
	p.border_width_left = 5
	if sub != "":
		for sb_ in [n, h, p]:
			sb_.content_margin_bottom = 27
			sb_.content_margin_top = 6
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", p)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	if sub != "":
		var cap := label(sub, 14, TEXT_DIM, false, 1)
		cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cap.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		cap.offset_left = 17
		cap.offset_bottom = -7
		cap.offset_top = -26
		cap.clip_text = true
		b.add_child(cap)
		b.tooltip_text = ""
	return b


static func accent_button(text: String, accent := AMBER) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 50)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", font(true, 2))
	b.add_theme_font_size_override("font_size", 21)
	b.add_theme_color_override("font_color", SLATE_DEEP)
	b.add_theme_color_override("font_hover_color", SLATE_DEEP)
	b.add_theme_color_override("font_pressed_color", SLATE_DEEP)
	b.add_theme_stylebox_override("normal", box(accent.darkened(0.05), accent.lightened(0.25), 1, 2, 10))
	b.add_theme_stylebox_override("hover", box(accent.lightened(0.18), Color.WHITE, 1, 2, 10))
	b.add_theme_stylebox_override("pressed", box(accent.darkened(0.2), accent, 2, 2, 10))
	return b


static func section_title(text: String, color := CYAN) -> Label:
	return label(text, 15, color, true, 3)


static func hline(color := EDGE) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.custom_minimum_size = Vector2(0, 1)
	return r
