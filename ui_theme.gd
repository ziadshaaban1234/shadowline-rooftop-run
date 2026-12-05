extends Node

# Original SHADOWLINE palette: midnight glass, neon cyan, warm amber.
const ACCENT_CYAN := Color("#45E1D2")
const ACCENT_CYAN_HOVER := Color("#33CABB")
const ACCENT_CYAN_PRESSED := Color("#1EAA9D")
const ACCENT_TINT := Color("#173D43")
const DANGER := Color("#F06470")
const DANGER_HOVER := Color("#D94A58")
const SUCCESS := Color("#76E0A5")
const AMBER := Color("#F6BD60")
const SURFACE_DARK := Color(0.035, 0.055, 0.075, 0.97)
const SURFACE_CONTAINER := Color("#13212B")
const OUTLINE := Color("#34505E")
const TEXT_PRIMARY := Color("#EEF7F8")
const TEXT_SECONDARY := Color("#A5BBC4")

func style_card(panel: Control, bg_color := SURFACE_DARK, border_color := OUTLINE, radius := 24):
    var sb := StyleBoxFlat.new()
    sb.bg_color = bg_color
    sb.border_color = border_color
    sb.set_border_width_all(1)
    sb.set_corner_radius_all(radius)
    sb.shadow_color = Color(0.0, 0.015, 0.025, 0.48)
    sb.shadow_size = 24
    sb.shadow_offset = Vector2(0, 8)
    panel.add_theme_stylebox_override("panel", sb)

func style_pill(panel: Control, bg_color := ACCENT_TINT, border_color := Color(0.27, 0.88, 0.82, 0.30), radius := 999):
    var sb := StyleBoxFlat.new()
    sb.bg_color = bg_color
    sb.border_color = border_color
    sb.set_border_width_all(1)
    sb.set_corner_radius_all(radius)
    panel.add_theme_stylebox_override("panel", sb)

func style_button(btn: Button, variant := "tonal"):
    # Variants: filled, tonal, outlined, danger.
    var normal := StyleBoxFlat.new()
    normal.set_corner_radius_all(999)
    normal.shadow_color = Color(0.0, 0.015, 0.025, 0.34)
    normal.shadow_offset = Vector2(0, 2)

    var hover := normal.duplicate()
    var pressed := normal.duplicate()
    var font_col := TEXT_PRIMARY

    if variant == "filled":
        normal.bg_color = ACCENT_CYAN
        normal.shadow_size = 6
        hover.bg_color = ACCENT_CYAN_HOVER
        hover.shadow_size = 10
        pressed.bg_color = ACCENT_CYAN_PRESSED
        pressed.shadow_size = 1
        font_col = Color("#062323")
    elif variant == "danger":
        normal.bg_color = DANGER
        normal.shadow_size = 6
        hover.bg_color = DANGER_HOVER
        hover.shadow_size = 10
        pressed.bg_color = Color("#A93240")
        pressed.shadow_size = 1
        font_col = Color("#250B10")
    elif variant == "outlined":
        normal.bg_color = Color("#172630")
        normal.border_color = OUTLINE
        normal.set_border_width_all(1)
        normal.shadow_size = 2
        hover.bg_color = Color("#203742")
        hover.border_color = ACCENT_CYAN
        hover.set_border_width_all(1)
        hover.shadow_size = 4
        pressed.bg_color = ACCENT_TINT
        pressed.border_color = ACCENT_CYAN
        pressed.set_border_width_all(1)
        font_col = ACCENT_CYAN
    else:
        normal.bg_color = ACCENT_TINT
        normal.border_color = Color(0.27, 0.88, 0.82, 0.20)
        normal.set_border_width_all(1)
        normal.shadow_size = 2
        hover.bg_color = Color("#20545A")
        hover.shadow_size = 5
        pressed.bg_color = Color("#28666A")
        pressed.shadow_size = 1
        font_col = Color("#B9FFFA")

    btn.add_theme_stylebox_override("normal", normal)
    btn.add_theme_stylebox_override("hover", hover)
    btn.add_theme_stylebox_override("pressed", pressed)
    btn.add_theme_stylebox_override("focus", hover)
    btn.focus_mode = Control.FOCUS_ALL
    btn.custom_minimum_size.y = maxf(btn.custom_minimum_size.y, 46.0)
    btn.add_theme_color_override("font_color", font_col)
    btn.add_theme_color_override("font_focus_color", font_col)
    btn.add_theme_color_override("font_hover_color", font_col)
    btn.add_theme_color_override("font_pressed_color", font_col)
    btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

    btn.mouse_entered.connect(func():
        SoundFX.play("hover")
        btn.pivot_offset = btn.size * 0.5
        var tween := btn.create_tween()
        tween.tween_property(btn, "scale", Vector2(1.02, 1.02), 0.08).set_trans(Tween.TRANS_QUAD)
    )
    btn.mouse_exited.connect(func():
        btn.pivot_offset = btn.size * 0.5
        var tween := btn.create_tween()
        tween.tween_property(btn, "scale", Vector2.ONE, 0.08).set_trans(Tween.TRANS_QUAD)
    )
    btn.pressed.connect(func():
        SoundFX.play("click")
    )

func style_progress_bar(bar: ProgressBar):
    var bg := StyleBoxFlat.new()
    bg.bg_color = Color("#263B47")
    bg.set_corner_radius_all(999)
    var fill := StyleBoxFlat.new()
    fill.bg_color = ACCENT_CYAN
    fill.set_corner_radius_all(999)
    bar.add_theme_stylebox_override("background", bg)
    bar.add_theme_stylebox_override("fill", fill)
