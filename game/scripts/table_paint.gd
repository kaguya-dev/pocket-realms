class_name TablePaint
extends BossTrench
## A stroke of wet paint: it hurts like an open trench until it has dried. See BossTrench.

const COLORS := [Color("3f9a8c"), Color("8a5cc0"), Color("4a78c8")]

const RIM := Color("ff4b4b")

var _color := COLORS[0]

func _init(length: float, wide: float, wait: float, stay: float, damage: float, color := 0) -> void:
	super(length, wide, wait, stay, damage)
	_color = COLORS[color % COLORS.size()]
	_grit = _color.lightened(0.15)

func _add_edge() -> void: pass

## What a big brush leaves: stripes that waver, a round start, a dry end in fingers, a few wet lights.
## The rim is red and straight like everything you must not step on, so nobody has to guess how wide it is.
func _hole() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := _wide * 0.5
	var tones := [0.0, 0.14, -0.10, 0.07, -0.14, 0.18, 0.0]
	var rows := tones.size()
	var parts := ceili(_length / 1.2)
	var inner := half - 0.16
	for i in parts:
		var a := _length * i / parts
		var b := _length * (i + 1) / parts
		for side: float in [-1.0, 1.0]:
			var x0 := minf(side * inner, side * half)
			FoeMark.quad(st, Vector3(x0, 0, a), Vector3(x0 + 0.16, 0, a), Vector3(x0, 0, b), Vector3(x0 + 0.16, 0, b), RIM)
		for k in rows:
			# The first and the last bit of every stripe has its own length.
			var from := maxf(a, 0.5 * pow(absf(k - 3.0) / 3.0, 2.0)) if i == 0 else a
			var to: float = b - [0.25, 0.0, 0.55, 0.1, 0.7, 0.05, 0.4][k] if i == parts - 1 else b
			var tone: float = tones[k]
			var color := _color.lightened(tone) if tone >= 0.0 else _color.darkened(-tone)
			FoeMark.quad(st, Vector3(_edge(k, from, inner), 0, from), Vector3(_edge(k + 1, from, inner), 0, from), Vector3(_edge(k, to, inner), 0, to), Vector3(_edge(k + 1, to, inner), 0, to), color)
		if i % 3 == 1:      # wet light on one stripe
			var x := _edge(1 + i % 5, a, inner) + 0.1
			FoeMark.quad(st, Vector3(x, 0.012, a), Vector3(x + 0.07, 0.012, a), Vector3(x + 0.03, 0.012, b), Vector3(x + 0.08, 0.012, b), _color.lightened(0.55))
	return st.commit()

## Where the line between two stripes runs, `z` along the stroke.
func _edge(k: int, z: float, inner: float) -> float:
	var x := lerpf(-inner, inner, k / 7.0)
	return x if k in [0, 7] else x + sin(z * 0.9 + k * 2.1) * inner * 0.07
