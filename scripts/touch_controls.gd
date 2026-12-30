extends Control
# On-screen touch controls: floating joystick, RUN button, vehicle buttons.
# Everything is drawn in code, no textures.

const JOY_RADIUS := 95.0

var mode: String = "walk"
var show_action: bool = false
var action_label: String = "ENTER"
var enabled: bool = true
var font_override = null
var move := Vector2.ZERO
var run_pressed: bool = false
var steer: float = 0.0
var gas_pressed: bool = false
var brake_pressed: bool = false
var action_pressed: bool = false

var joy_index: int = -1
var touches: Dictionary = {}   # touch index -> button id


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
    queue_redraw()


func _screen() -> Vector2:
    var s := size
    if s.x < 50.0 or s.y < 50.0:
        s = get_viewport_rect().size
    return s


func _joy_base() -> Vector2:
    var s := _screen()
    return Vector2(190.0, s.y - 195.0)


func _buttons() -> Array:
    var s := _screen()
    var out: Array = []
    if mode == "walk":
        out.append({"id": "run", "pos": Vector2(s.x - 115.0, s.y - 130.0), "r": 62.0, "label": "RUN", "fs": 24})
        if show_action:
            out.append({"id": "action", "pos": Vector2(s.x - 120.0, s.y - 290.0), "r": 62.0, "label": action_label, "fs": 24})
    else:
        out.append({"id": "left", "pos": Vector2(s.x - 330.0, s.y - 125.0), "r": 60.0, "label": "LEFT", "fs": 20})
        out.append({"id": "right", "pos": Vector2(s.x - 195.0, s.y - 125.0), "r": 60.0, "label": "RIGHT", "fs": 20})
        out.append({"id": "brake", "pos": Vector2(s.x - 330.0, s.y - 275.0), "r": 56.0, "label": "BRAKE", "fs": 18})
        out.append({"id": "gas", "pos": Vector2(s.x - 195.0, s.y - 275.0), "r": 56.0, "label": "GAS", "fs": 20})
        out.append({"id": "action", "pos": Vector2(s.x - 85.0, 82.0), "r": 48.0, "label": action_label, "fs": 18})
    return out


func _input(event: InputEvent) -> void:
    if not enabled:
        return
    if event is InputEventScreenTouch:
        if event.pressed:
            _handle_press(event.index, event.position)
        else:
            _handle_release(event.index)
    elif event is InputEventScreenDrag:
        _handle_drag(event.index, event.position)


func _handle_press(index: int, pos: Vector2) -> void:
    var s := _screen()
    for b in _buttons():
        var bpos: Vector2 = b["pos"]
        var br: float = b["r"]
        if pos.distance_to(bpos) <= br:
            touches[index] = b["id"]
            if b["id"] == "action":
                action_pressed = true
            _refresh()
            return
    if mode == "walk" and joy_index == -1 and pos.x < s.x * 0.45 and pos.y > s.y * 0.35:
        joy_index = index
        _update_joy(pos)
        return


func _handle_drag(index: int, pos: Vector2) -> void:
    if index == joy_index:
        _update_joy(pos)
        return
    if touches.has(index):
        var id: String = touches[index]
        var still := false
        for b in _buttons():
            var bpos: Vector2 = b["pos"]
            var br: float = b["r"]
            if b["id"] == id and pos.distance_to(bpos) <= br * 1.35:
                still = true
        if not still:
            touches.erase(index)
            _refresh()


func _handle_release(index: int) -> void:
    if index == joy_index:
        joy_index = -1
        move = Vector2.ZERO
    elif touches.has(index):
        touches.erase(index)
    _refresh()


func _update_joy(pos: Vector2) -> void:
    var v := pos - _joy_base()
    if v.length() > JOY_RADIUS:
        v = v.normalized() * JOY_RADIUS
    move = v / JOY_RADIUS
    if move.length() < 0.14:
        move = Vector2.ZERO


func _refresh() -> void:
    run_pressed = false
    gas_pressed = false
    brake_pressed = false
    var left_down := false
    var right_down := false
    for k in touches.keys():
        var id: String = touches[k]
        if id == "run":
            run_pressed = true
        elif id == "gas":
            gas_pressed = true
        elif id == "brake":
            brake_pressed = true
        elif id == "left":
            left_down = true
        elif id == "right":
            right_down = true
    steer = 0.0
    if right_down:
        steer += 1.0
    if left_down:
        steer -= 1.0


func set_mode(new_mode: String) -> void:
    if mode == new_mode:
        return
    mode = new_mode
    joy_index = -1
    move = Vector2.ZERO
    touches.clear()
    _refresh()


func _draw() -> void:
    if not enabled:
        return
    var font = font_override if font_override != null else ThemeDB.fallback_font
    if mode == "walk":
        var base := _joy_base()
        draw_circle(base, JOY_RADIUS, Color(1, 1, 1, 0.12))
        draw_arc(base, JOY_RADIUS, 0.0, TAU, 40, Color(1, 1, 1, 0.5), 4.0, true)
        draw_circle(base + move * JOY_RADIUS, 40.0, Color(1, 1, 1, 0.42))
    for b in _buttons():
        var id: String = b["id"]
        var pressed := false
        for k in touches.keys():
            if touches[k] == id:
                pressed = true
        var bg: Color = Color(0.9, 0.45, 0.1, 0.62) if pressed else Color(0.1, 0.1, 0.1, 0.4)
        var bpos: Vector2 = b["pos"]
        var br: float = b["r"]
        var fs: int = b["fs"]
        var label_text: String = b["label"]
        draw_circle(bpos, br, bg)
        draw_arc(bpos, br, 0.0, TAU, 36, Color(1, 1, 1, 0.8), 3.0, true)
        draw_string(font, bpos + Vector2(-br, 8.0), label_text, HORIZONTAL_ALIGNMENT_CENTER, br * 2.0, fs, Color(1, 1, 1, 0.95))
