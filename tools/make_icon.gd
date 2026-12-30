extends SceneTree
# Generates icon_192.png, icon_432.png and icon_432_bg.png with zero dependencies.
# Run by the build: godot --headless --script tools/make_icon.gd

const SKYLINE := [Vector2(34, 320), Vector2(34, 270), Vector2(58, 270), Vector2(58, 246), Vector2(82, 246), Vector2(82, 286), Vector2(106, 286), Vector2(106, 258), Vector2(130, 258), Vector2(130, 300), Vector2(156, 300), Vector2(156, 232), Vector2(178, 232), Vector2(178, 300), Vector2(254, 300), Vector2(254, 244), Vector2(276, 244), Vector2(276, 214), Vector2(300, 214), Vector2(300, 280), Vector2(324, 280), Vector2(324, 252), Vector2(348, 252), Vector2(348, 288), Vector2(372, 288), Vector2(372, 262), Vector2(398, 262), Vector2(398, 320)]
const TOWER := [Vector2(178, 322), Vector2(196, 282), Vector2(204, 282), Vector2(204, 140), Vector2(170, 122), Vector2(168, 112), Vector2(204, 96), Vector2(262, 112), Vector2(262, 122), Vector2(228, 140), Vector2(228, 282), Vector2(236, 282), Vector2(254, 322)]


func _in_poly(x: float, y: float, poly: Array) -> bool:
    var inside := false
    var j := poly.size() - 1
    for i in poly.size():
        var a: Vector2 = poly[i]
        var b: Vector2 = poly[j]
        if ((a.y > y) != (b.y > y)) and (x < (b.x - a.x) * (y - a.y) / (b.y - a.y) + a.x):
            inside = not inside
        j = i
    return inside


func _render(size: int, transparent: bool, scale: float) -> Image:
    var ss := 2
    var s := size * ss
    var acc := PackedFloat32Array()
    acc.resize(size * size * 4)
    var k := (float(s) / 432.0) * scale
    var cxs := float(s) * 0.5
    var cys := float(s) * 0.5
    for py in s:
        for px in s:
            var dx: float = (float(px) - cxs) / k + 216.0
            var dy: float = (float(py) - cys) / k + 216.0
            var r := 0.0
            var g := 0.0
            var b := 0.0
            var a := 0.0
            if not transparent:
                var t := clampf(dy / 432.0, 0.0, 1.0)
                r = 12.0 + 42.0 * t * t
                g = 10.0 + 8.0 * t * t
                b = 9.0 + 3.0 * t * t
                a = 255.0
            var dist := Vector2(dx - 216.0, dy - 206.0).length()
            var glow := exp(-pow(dist / 155.0, 2.0)) * 0.85
            if glow > 0.004:
                var ga := minf(1.0, glow)
                r = r * (1.0 - ga) + 255.0 * ga * 0.92
                g = g * (1.0 - ga) + 106.0 * ga * 0.92
                b = b * (1.0 - ga) + 26.0 * ga * 0.92
                if transparent:
                    a = maxf(a, 255.0 * ga)
            if dist <= 66.0:
                var inner := maxf(0.0, 1.0 - dist / 66.0)
                r = 255.0
                g = 150.0 + 70.0 * inner
                b = 46.0 + 90.0 * inner
                a = 255.0
            if dy < 322.0 and dy > 150.0 and _in_poly(dx, dy, SKYLINE):
                r = 24.0
                g = 16.0
                b = 11.0
                a = 255.0
            if _in_poly(dx, dy, TOWER):
                r = 16.0
                g = 11.0
                b = 8.0
                a = 255.0
            var ed := Vector2((dx - 216.0) / 32.0, (dy - 114.0) / 14.0).length()
            if absf(ed - 1.0) < 0.09 and dy < 135.0:
                r = 255.0
                g = 176.0
                b = 70.0
                a = 255.0
            if dx > 214.6 and dx < 217.4 and dy > 52.0 and dy <= 100.0:
                r = 255.0
                g = 196.0
                b = 96.0
                a = 255.0
            if ((dx > 203.4 and dx < 204.6) or (dx > 227.4 and dx < 228.4)) and dy > 140.0 and dy < 282.0:
                r = 235.0
                g = 140.0
                b = 50.0
                a = 255.0
            var nile_top := 330.0 + 8.0 * sin(dx * 0.045)
            if dy > nile_top and dy < 430.0:
                r = 14.0
                g = 58.0
                b = 84.0
                a = 255.0
            for w in 3:
                var yb := 352.0 + float(w) * 22.0 + 5.0 * sin(dx * 0.06 + float(w) * 1.4)
                if absf(dy - yb) < (2.4 if w == 0 else 1.7) and dy > nile_top:
                    r = 86.0
                    g = 168.0
                    b = 198.0
                    a = 210.0 if w == 0 else 140.0
            var oy := int(float(py) / float(ss))
            var ox := int(float(px) / float(ss))
            var o := (oy * size + ox) * 4
            acc[o] += r
            acc[o + 1] += g
            acc[o + 2] += b
            acc[o + 3] += a
    var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
    var n := float(ss * ss)
    for y in size:
        for x in size:
            var i := (y * size + x) * 4
            img.set_pixel(x, y, Color(acc[i] / n / 255.0, acc[i + 1] / n / 255.0, acc[i + 2] / n / 255.0, acc[i + 3] / n / 255.0))
    return img


func _init() -> void:
    _render(192, false, 1.0).save_png("res://icon_192.png")
    _render(432, true, 0.72).save_png("res://icon_432.png")
    var bg := Image.create(432, 432, false, Image.FORMAT_RGBA8)
    for y in 432:
        var t := float(y) / 432.0
        var col := Color8(int(12.0 + 32.0 * t * t), int(10.0 + 6.0 * t * t), int(9.0 + 3.0 * t * t), 255)
        for x in 432:
            bg.set_pixel(x, y, col)
    bg.save_png("res://icon_432_bg.png")
    print("icons generated")
    quit()
