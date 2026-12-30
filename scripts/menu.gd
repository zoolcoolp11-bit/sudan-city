extends Control
# Start menu for الخرطوم: PLAY / settings / about, dark cinematic look.

signal play_pressed
signal shadows_changed(on: bool)
signal sound_changed(on: bool)

var font_ar = null
var main_col: VBoxContainer
var settings_col: VBoxContainer
var about_col: VBoxContainer
var sound_btn: Button
var shadows_btn: Button
var sound_on: bool = true
var shadows_on: bool = true


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    font_ar = _load_font()
    _build()


func _load_font():
    if ResourceLoader.exists("res://fonts/DroidKufi-Arabic.ttf"):
        var f = load("res://fonts/DroidKufi-Arabic.ttf")
        if f != null:
            return f
    return ThemeDB.fallback_font


func _style(bg: Color, border: Color) -> StyleBoxFlat:
    var sb := StyleBoxFlat.new()
    sb.bg_color = bg
    sb.border_color = border
    sb.set_border_width_all(2)
    sb.set_corner_radius_all(16)
    sb.content_margin_left = 24
    sb.content_margin_right = 24
    sb.content_margin_top = 14
    sb.content_margin_bottom = 14
    return sb


func _make_button(text: String, fs: int = 34, min_size: Vector2 = Vector2(420, 76)) -> Button:
    var b := Button.new()
    b.text = text
    b.custom_minimum_size = min_size
    b.add_theme_font_override("font", font_ar)
    b.add_theme_font_size_override("font_size", fs)
    b.add_theme_color_override("font_color", Color(1.0, 0.92, 0.78))
    b.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
    b.add_theme_color_override("font_pressed_color", Color(1.0, 0.85, 0.5))
    b.add_theme_stylebox_override("normal", _style(Color(0.11, 0.08, 0.055, 0.92), Color(0.85, 0.42, 0.1, 0.85)))
    b.add_theme_stylebox_override("hover", _style(Color(0.26, 0.13, 0.05, 0.96), Color(1.0, 0.62, 0.18, 1.0)))
    b.add_theme_stylebox_override("pressed", _style(Color(0.4, 0.18, 0.05, 0.98), Color(1.0, 0.78, 0.3, 1.0)))
    b.add_theme_stylebox_override("focus", _style(Color(0.26, 0.13, 0.05, 0.96), Color(1.0, 0.62, 0.18, 1.0)))
    return b


func _make_label(text: String, fs: int, col: Color = Color(1.0, 0.93, 0.8)) -> Label:
    var l := Label.new()
    l.text = text
    l.add_theme_font_override("font", font_ar)
    l.add_theme_font_size_override("font_size", fs)
    l.add_theme_color_override("font_color", col)
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    return l


func _build() -> void:
    var dim := ColorRect.new()
    dim.color = Color(0.03, 0.022, 0.018, 0.72)
    dim.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(dim)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    var glow := ColorRect.new()
    glow.color = Color(0.85, 0.3, 0.05, 0.16)
    glow.anchor_left = 0.0
    glow.anchor_right = 1.0
    glow.anchor_top = 0.72
    glow.anchor_bottom = 1.0
    glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(glow)

    var center := CenterContainer.new()
    add_child(center)
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    var root := VBoxContainer.new()
    root.add_theme_constant_override("separation", 12)
    root.alignment = BoxContainer.ALIGNMENT_CENTER
    center.add_child(root)

    var title := _make_label("الخرطوم", 112, Color(1.0, 0.88, 0.6))
    title.add_theme_color_override("font_outline_color", Color(0.35, 0.08, 0.0, 1.0))
    title.add_theme_constant_override("outline_size", 12)
    root.add_child(title)

    var sub := _make_label("عالم مفتوح سوداني — النسخة 0.2", 26, Color(0.95, 0.82, 0.62))
    root.add_child(sub)

    var spacer := Control.new()
    spacer.custom_minimum_size = Vector2(0, 12)
    root.add_child(spacer)

    main_col = _make_col()
    root.add_child(main_col)
    var play_btn := _make_button("ابدأ اللعب", 40, Vector2(440, 92))
    play_btn.pressed.connect(_on_play)
    main_col.add_child(play_btn)
    var settings_btn := _make_button("الإعدادات")
    settings_btn.pressed.connect(_on_open_settings)
    main_col.add_child(settings_btn)
    var about_btn := _make_button("حول اللعبة")
    about_btn.pressed.connect(_on_open_about)
    main_col.add_child(about_btn)

    settings_col = _make_col()
    settings_col.visible = false
    root.add_child(settings_col)
    settings_col.add_child(_make_label("الإعدادات", 40, Color(1.0, 0.85, 0.55)))
    sound_btn = _make_button("الصوت: مفتوح")
    sound_btn.pressed.connect(_on_toggle_sound)
    settings_col.add_child(sound_btn)
    shadows_btn = _make_button("الظلال: مفتوح")
    shadows_btn.pressed.connect(_on_toggle_shadows)
    settings_col.add_child(shadows_btn)
    var back1 := _make_button("رجوع")
    back1.pressed.connect(_on_back)
    settings_col.add_child(back1)

    about_col = _make_col()
    about_col.visible = false
    root.add_child(about_col)
    about_col.add_child(_make_label("حول اللعبة", 40, Color(1.0, 0.85, 0.55)))
    var about_text := "الخرطوم — نسخة تجريبية 0.2\nعالم مفتوح سوداني: الخرطوم، شارع النيل، توتي، برج الفاتح، جامعة الخرطوم\n\nتم البناء بمحرك Godot 4.3\nمكسرات وأصوات CC0 من ambientCG وKenney وOpenGameArt وWikimedia Commons\n\nالفكرة والتطوير: أبوبكر — zoolcoolp11-bit"
    var about := _make_label(about_text, 22)
    about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    about.custom_minimum_size = Vector2(780, 0)
    about_col.add_child(about)
    var back2 := _make_button("رجوع")
    back2.pressed.connect(_on_back)
    about_col.add_child(back2)


func _make_col() -> VBoxContainer:
    var c := VBoxContainer.new()
    c.add_theme_constant_override("separation", 12)
    c.alignment = BoxContainer.ALIGNMENT_CENTER
    return c


func apply_settings(sound: bool, shadows: bool) -> void:
    sound_on = sound
    shadows_on = shadows
    if sound_btn != null:
        sound_btn.text = "الصوت: " + ("مفتوح" if sound_on else "مقفول")
    if shadows_btn != null:
        shadows_btn.text = "الظلال: " + ("مفتوح" if shadows_on else "مقفول")


func _on_play() -> void:
    play_pressed.emit()


func _on_open_settings() -> void:
    main_col.visible = false
    about_col.visible = false
    settings_col.visible = true


func _on_open_about() -> void:
    main_col.visible = false
    settings_col.visible = false
    about_col.visible = true


func _on_back() -> void:
    main_col.visible = true
    settings_col.visible = false
    about_col.visible = false


func _on_toggle_sound() -> void:
    sound_on = not sound_on
    sound_btn.text = "الصوت: " + ("مفتوح" if sound_on else "مقفول")
    sound_changed.emit(sound_on)


func _on_toggle_shadows() -> void:
    shadows_on = not shadows_on
    shadows_btn.text = "الظلال: " + ("مفتوح" if shadows_on else "مقفول")
    shadows_changed.emit(shadows_on)
