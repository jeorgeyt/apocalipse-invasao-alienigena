class_name Estilo
extends RefCounted
static var _t: Theme
static func fonte() -> Font: return preload("res://assets/fontes/Inter.woff2")
static func _sis(n: PackedStringArray, it := false) -> SystemFont:
	var f := SystemFont.new(); f.font_names = n; f.font_italic = it; f.fallbacks = [fonte()]; return f
static func manuscrita() -> Font: return _sis(["Segoe Print", "Bradley Hand", "Noteworthy", "Dancing Script", "Comic Neue", "cursive"])
static func mono() -> Font: return _sis(["Consolas", "Menlo", "Droid Sans Mono", "DejaVu Sans Mono", "monospace"])
static func serifa() -> Font: return _sis(["Georgia", "Noto Serif", "Times New Roman", "serif"])
static func tema() -> Theme:
	if _t: return _t
	_t = Theme.new(); _t.default_font = fonte(); _t.default_font_size = 22
	for e in ["normal", "hover", "pressed", "focus"]:
		var s := StyleBoxFlat.new(); s.bg_color = Color(1, 1, 1, {"normal": 0.0, "hover": 0.07, "pressed": 0.14, "focus": 0.05}[e]); s.border_width_left = 3; s.border_color = Color(1, 0.5, 0.22, 0.0 if e == "normal" else 0.9); s.content_margin_left = 22; s.content_margin_right = 26; s.content_margin_top = 11; s.content_margin_bottom = 11; _t.set_stylebox(e, "Button", s)
	_t.set_color("font_color", "Button", Color(0.86, 0.84, 0.8)); _t.set_font_size("font_size", "Button", 25)
	return _t
