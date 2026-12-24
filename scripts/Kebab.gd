extends Node3D
## El kebab del tejado: el rollo de carne da vueltas, el cuchillo sube y baja y sale humillo. Modelado en pruebas/real/kebab.py

const Real := preload("res://scripts/Real.gd")
var _carne: MeshInstance3D
var _cuchillo: MeshInstance3D
var _t := 0.0


func montar(sitio: Vector3) -> void:
	position = sitio
	name = "Kebab"
	var mat := Real.material("kebab")
	for k: String in ["caja", "carne", "cuchillo"]:
		var mi := MeshInstance3D.new()
		mi.mesh = Real.malla("kebab", k)
		mi.material_override = mat
		add_child(mi)
		if k == "carne":
			_carne = mi
		elif k == "cuchillo":
			_cuchillo = mi
	_pinta()


func con_humo() -> void:
	var p := Efectos.humareda(14 if not Datos.graficos_bajos else 7, 1.6, 0.35, 1.2, Color(0.9, 0.9, 0.92, 0.35), Color(1, 1, 1, 0.0))
	p.position = Vector3(0, 1.65, -0.03)
	p.emitting = true
	add_child(p)


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	_t += minf(dt, 0.05)
	_pinta()


func _pinta() -> void:
	_carne.transform = Transform3D(Basis(Vector3.UP, _t * 1.5), Vector3(0, 0, -0.03))
	# el tajo: baja pegado a la carne con un temblor y sube despegado
	var u := fposmod(_t * 0.55, 1.0)
	var baja := u < 0.6
	var y := lerpf(1.02, 0.52, u / 0.6) if baja else lerpf(0.52, 1.02, (u - 0.6) / 0.4)
	_cuchillo.transform = Transform3D(Basis(Vector3(0, 0, 1), 0.10) * Basis(Vector3.UP, 0.35), Vector3((0.235 + 0.05 * (y - 0.5)) + (0.012 * sin(_t * 34.0) if baja else 0.10 * sin((u - 0.6) / 0.4 * PI)), y, -0.24))
