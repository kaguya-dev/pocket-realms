class_name TablePaint
extends BossTrench
## A stroke of wet paint: it hurts like an open trench until it has dried. See BossTrench.

const COLORS := [Color("3f9a8c"), Color("8a5cc0"), Color("4a78c8")]

var _color := COLORS[0]

func _init(length: float, wide: float, wait: float, stay: float, damage: float, color := 0) -> void:
	super(length, wide, wait, stay, damage)
	_color = COLORS[color % COLORS.size()]
	_grit = _color.lightened(0.15)

func _add_edge() -> void: pass

## Bristles leave stripes. The rim is red like everything you must not step on.
func _hole() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := _wide * 0.5
	var rows := 9
	var parts := ceili(_length)
	for i in parts:
		var a := _length * i / parts
		var b := _length * (i + 1) / parts
		for k in rows:
			var x := lerpf(-half, half, float(k) / rows)
			var color := Color("ff4b4b") if k in [0, rows - 1] else _color.lightened([0.0, 0.16, -0.1, 0.08, 0.22, 0.0, 0.12][k - 1]) if k != 3 else _color.darkened(0.12)
			FoeMark.quad(st, Vector3(x, 0, a), Vector3(x + _wide / rows, 0, a), Vector3(x, 0, b), Vector3(x + _wide / rows, 0, b), color)
	return st.commit()
