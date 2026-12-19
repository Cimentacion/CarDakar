class_name Terreno
extends Node3D
## Desierto procedural: una franja larga desde el origen en la dirección de la carrera.
## altura() y blandura() son funciones puras: la física de los 100 coches las usa sin colisiones.

const LARGO := 2750.0
const ANCHO := 230.0        # medio ancho generado
const BORDE := 150.0        # a partir de aquí se levantan dunas enormes
const TAM_TROZO := 64.0
const CELDAS := 16

var origen := Vector3.ZERO
var dir := Vector3(0, 0, 1)
var lado := Vector3(1, 0, 0)
var _dir2 := Vector2(0, 1)
var _lado2 := Vector2(1, 0)
var n_ondula := FastNoiseLite.new()
var n_duna := FastNoiseLite.new()
var n_rizo := FastNoiseLite.new()
var n_blanda := FastNoiseLite.new()
var mojado := 0.0
var material: ShaderMaterial
var rng := RandomNumberGenerator.new()


func configurar(semilla: int, angulo: float) -> void:
	rng.seed = semilla
	dir = Vector3(sin(angulo), 0, cos(angulo))
	lado = Vector3(cos(angulo), 0, -sin(angulo))
	_dir2 = Vector2(dir.x, dir.z)
	_lado2 = Vector2(lado.x, lado.z)
	for n in [n_ondula, n_duna, n_rizo, n_blanda]:
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.fractal_type = FastNoiseLite.FRACTAL_NONE
	n_ondula.seed = semilla
	n_ondula.frequency = 0.0045
	n_duna.seed = semilla + 11
	n_duna.frequency = 0.0075
	n_rizo.seed = semilla + 23
	n_rizo.frequency = 0.06
	n_blanda.seed = semilla + 37
	n_blanda.frequency = 0.018


## Coordenadas de carrera: x = avance, y = lateral
func a_carrera(x: float, z: float) -> Vector2:
	var r := Vector2(x - origen.x, z - origen.z)
	return Vector2(r.dot(_dir2), r.dot(_lado2))


func punto(avance: float, lateral: float) -> Vector3:
	var p := origen + dir * avance + lado * lateral
	p.y = altura(p.x, p.z)
	return p


func altura(x: float, z: float) -> float:
	var c := a_carrera(x, z)
	var av := c.x
	var la := c.y
	# Las dunas grandes crecen según avanzas: al principio (coches cutres) casi llano
	var fuerza := clampf((av - 60.0) / 1100.0, 0.0, 1.0)
	var h := n_ondula.get_noise_2d(x, z) * (2.0 + 5.0 * fuerza)
	# crestas de duna, estiradas en perpendicular a la marcha
	var d := 1.0 - absf(n_duna.get_noise_2d(av * 1.3, la * 0.45))
	h += d * d * d * (1.5 + 9.0 * fuerza)
	h += n_rizo.get_noise_2d(x, z) * 0.3
	# zona de salida aplanada
	var dist0 := Vector2(av, la * 0.6).length()
	h *= smoothstep(35.0, 110.0, dist0)
	var al := absf(la)
	if al > BORDE:
		var k := (al - BORDE) / 60.0
		h += k * k * 22.0
	return h


func blandura(x: float, z: float) -> float:
	var c := a_carrera(x, z)
	if Vector2(c.x, c.y).length() < 45.0:
		return 0.0
	var s := n_blanda.get_noise_2d(x, z) * 1.7 + 0.25
	return clampf(s, 0.0, 1.0) * (1.0 - mojado * 0.55)


func normal(x: float, z: float) -> Vector3:
	var hx := altura(x - 1.0, z) - altura(x + 1.0, z)
	var hz := altura(x, z - 1.0) - altura(x, z + 1.0)
	return Vector3(hx, 2.0, hz).normalized()


# ---------------------------------------------------------------- mallas

func construir() -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform float mojado = 0.0;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = texture(ruido, wpos.xz * 0.045).r;
	float n2 = texture(ruido, wpos.xz * 0.29 + vec2(0.37, 0.11)).r;
	float rip = sin(wpos.x * 1.9 + wpos.z * 0.7 + n * 7.0) * 0.5 + 0.5;
	vec3 c = COLOR.rgb * (0.84 + 0.2 * n + 0.07 * n2) * (0.95 + 0.05 * rip);
	c = mix(c, c * vec3(0.55, 0.5, 0.48), mojado);
	ALBEDO = c;
	ROUGHNESS = mix(0.95, 0.45, mojado);
}
"""
	material = ShaderMaterial.new()
	material.shader = sh
	var nt := NoiseTexture2D.new()
	nt.width = 256
	nt.height = 256
	nt.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.02
	nt.noise = fn
	material.set_shader_parameter("ruido", nt)
	material.set_shader_parameter("mojado", mojado)

	# Recorre la rejilla mundial y se queda con los trozos dentro de la franja
	var esquinas := [punto_plano(-160, -ANCHO), punto_plano(-160, ANCHO),
		punto_plano(LARGO, -ANCHO), punto_plano(LARGO, ANCHO)]
	var mn := Vector2(INF, INF)
	var mx := Vector2(-INF, -INF)
	for e in esquinas:
		mn = Vector2(minf(mn.x, e.x), minf(mn.y, e.y))
		mx = Vector2(maxf(mx.x, e.x), maxf(mx.y, e.y))
	var i0 := int(floor(mn.x / TAM_TROZO))
	var i1 := int(ceil(mx.x / TAM_TROZO))
	var j0 := int(floor(mn.y / TAM_TROZO))
	var j1 := int(ceil(mx.y / TAM_TROZO))
	for i in range(i0, i1):
		for j in range(j0, j1):
			var cx := (i + 0.5) * TAM_TROZO
			var cz := (j + 0.5) * TAM_TROZO
			var c := a_carrera(cx, cz)
			if c.x < -160.0 - 46.0 or c.x > LARGO + 46.0 or absf(c.y) > ANCHO + 46.0:
				continue
			_trozo(i * TAM_TROZO, j * TAM_TROZO)
	_decorado()


func punto_plano(avance: float, lateral: float) -> Vector2:
	var p := origen + dir * avance + lado * lateral
	return Vector2(p.x, p.z)


func _trozo(x0: float, z0: float) -> void:
	var paso := TAM_TROZO / CELDAS
	var n := CELDAS + 1
	# alturas con un borde extra para las normales
	var hs := PackedFloat32Array()
	hs.resize((n + 2) * (n + 2))
	for jz in range(-1, n + 1):
		for ix in range(-1, n + 1):
			hs[(jz + 1) * (n + 2) + (ix + 1)] = altura(x0 + ix * paso, z0 + jz * paso)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	verts.resize(n * n)
	norms.resize(n * n)
	cols.resize(n * n)
	var arena_a := Color(0.74, 0.52, 0.30)
	var arena_blanda := Color(0.86, 0.68, 0.45)
	var arena_oscura := Color(0.55, 0.35, 0.19)
	for jz in n:
		for ix in n:
			var k := jz * n + ix
			var w := n + 2
			var h := hs[(jz + 1) * w + (ix + 1)]
			var hl := hs[(jz + 1) * w + ix]
			var hr := hs[(jz + 1) * w + ix + 2]
			var hb := hs[jz * w + ix + 1]
			var hf := hs[(jz + 2) * w + ix + 1]
			var x := x0 + ix * paso
			var z := z0 + jz * paso
			verts[k] = Vector3(x, h, z)
			var nn := Vector3(hl - hr, 2.0 * paso, hb - hf).normalized()
			norms[k] = nn
			var s := blandura(x, z)
			var c := arena_a.lerp(arena_blanda, s * 0.8)
			c = c.lerp(arena_oscura, clampf((1.0 - nn.y) * 2.5, 0.0, 0.6))
			cols[k] = c
	var idx := PackedInt32Array()
	for jz in CELDAS:
		for ix in CELDAS:
			var a := jz * n + ix
			var b := a + 1
			var c2 := a + n
			var d := c2 + 1
			idx.append_array([a, b, c2, b, d, c2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func poner_mojado(v: float) -> void:
	mojado = v
	if material:
		material.set_shader_parameter("mojado", v)


# ---------------------------------------------------------------- decorado

func _decorado() -> void:
	# piedras y matojos con MultiMesh (sin colisión)
	var roca := SphereMesh.new()
	roca.radius = 0.5
	roca.height = 0.7
	roca.radial_segments = 7
	roca.rings = 3
	var mat_roca := StandardMaterial3D.new()
	mat_roca.albedo_color = Color(0.42, 0.30, 0.22)
	mat_roca.roughness = 1.0
	roca.material = mat_roca
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = roca
	var n_rocas := 900
	mm.instance_count = n_rocas
	for i in n_rocas:
		var av := rng.randf_range(-100.0, LARGO)
		var la := rng.randf_range(-ANCHO, ANCHO)
		var grande := absf(la) > 120.0 and rng.randf() < 0.5
		var esc := rng.randf_range(2.5, 7.0) if grande else rng.randf_range(0.4, 1.3)
		var p := punto(av, la)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(esc, esc * rng.randf_range(0.5, 0.9), esc * rng.randf_range(0.7, 1.2)))
		mm.set_instance_transform(i, Transform3D(b, p - Vector3(0, esc * 0.12, 0)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)

	var mata := SphereMesh.new()
	mata.radius = 0.6
	mata.height = 0.8
	mata.radial_segments = 6
	mata.rings = 3
	var mat_mata := StandardMaterial3D.new()
	mat_mata.albedo_color = Color(0.40, 0.36, 0.18)
	mata.material = mat_mata
	var mm2 := MultiMesh.new()
	mm2.transform_format = MultiMesh.TRANSFORM_3D
	mm2.mesh = mata
	mm2.instance_count = 500
	for i in 500:
		var p2 := punto(rng.randf_range(-100.0, LARGO), rng.randf_range(-ANCHO, ANCHO))
		var e2 := rng.randf_range(0.5, 1.2)
		mm2.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(e2, e2 * 0.6, e2)), p2))
	var mmi2 := MultiMeshInstance3D.new()
	mmi2.multimesh = mm2
	add_child(mmi2)

	# postes de distancia cada 250 m
	var mat_rojo := StandardMaterial3D.new()
	mat_rojo.albedo_color = Color(0.85, 0.12, 0.1)
	var mat_blanco := StandardMaterial3D.new()
	mat_blanco.albedo_color = Color(0.95, 0.95, 0.9)
	var av_p := 250.0
	while av_p < LARGO:
		for lado_s in [-1.0, 1.0]:
			for k in range(-2, 3):
				var p3 := punto(av_p, lado_s * 14.0 + k * 45.0 * lado_s)
				var poste := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.12
				cm.bottom_radius = 0.12
				cm.height = 4.0
				cm.radial_segments = 6
				poste.mesh = cm
				poste.material_override = mat_rojo if k % 2 == 0 else mat_blanco
				poste.position = p3 + Vector3(0, 2.0, 0)
				add_child(poste)
		var et := Label3D.new()
		et.text = "%d m" % int(av_p)
		et.font_size = 220
		et.outline_size = 40
		et.pixel_size = 0.02
		et.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		et.modulate = Color(1, 0.95, 0.85)
		et.position = punto(av_p, 0) + Vector3(0, 7.0, 0)
		add_child(et)
		av_p += 250.0

	# arco de salida
	var mat_arco := StandardMaterial3D.new()
	mat_arco.albedo_color = Color(0.15, 0.15, 0.17)
	for lado_s in [-1.0, 1.0]:
		var pa := punto(2.0, lado_s * 66.0)
		var col := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.2, 9.0, 1.2)
		col.mesh = bm
		col.material_override = mat_arco
		col.position = pa + Vector3(0, 4.5, 0)
		add_child(col)
	var pancarta := MeshInstance3D.new()
	var bp := BoxMesh.new()
	bp.size = Vector3(133.0, 2.4, 0.4)
	pancarta.mesh = bp
	pancarta.material_override = mat_rojo
	var pc := punto(2.0, 0.0)
	pancarta.transform = Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.z)), Vector3(pc.x, punto(2.0, 66.0).y + 9.0, pc.z))
	add_child(pancarta)
	var cartel := Label3D.new()
	cartel.text = "SALIDA  ·  POLVO Y CHATARRA  ·  SALIDA"
	cartel.font_size = 200
	cartel.outline_size = 30
	cartel.pixel_size = 0.03
	cartel.double_sided = true
	cartel.transform = pancarta.transform.translated_local(Vector3(0, 0, -0.25)).rotated_local(Vector3.UP, PI)
	add_child(cartel)
