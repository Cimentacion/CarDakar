extends RefCounted
## Valle verde: bosque de copas pintadas (siempre miran a la cámara), quitamiedos macizos, vallas de madera,
## iglesia, caseríos y vacas. La carretera la pinta el shader del suelo.

const M := preload("res://scripts/Malla.gd")
const Hitos := preload("res://scripts/Hitos.gd")
const ACERO := Color(0.55, 0.57, 0.59)

const SH_ARBOL := """
shader_type spatial;
render_mode world_vertex_coords, cull_disabled, diffuse_lambert, specular_disabled, shadows_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float noche = 0.0;
varying vec3 tinte;
varying vec2 pos;
void vertex() {
	vec3 w = MODEL_MATRIX[3].xyz;
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	vec3 r = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0001, INV_VIEW_MATRIX[0].z));
	// los que tocan la cámara se encogen: nunca tapan la vista
	float cerca = smoothstep(4.0, 11.0, distance(w.xz, CAMERA_POSITION_WORLD.xz));
	sx *= cerca;
	sy *= cerca;
	float x = UV.x - 0.5;
	float y = 1.0 - UV.y;
	float aire = sin(TIME * 1.3 + INSTANCE_CUSTOM.g * 40.0 + w.x * 0.05) * 0.012 * y * y * sy;
	VERTEX = w + r * (x * sx + aire) + vec3(0.0, y * sy, 0.0);
	pos = vec2(x * 2.0, y);
	float c = floor(INSTANCE_CUSTOM.r * 8.0 + 0.5);      // 0-3 árboles sueltos, 4-5 macizos
	float u = INSTANCE_CUSTOM.b > 0.5 ? 1.0 - UV.x : UV.x;
	UV = c < 3.5 ? vec2((c + clamp(u, 0.01, 0.99)) * 0.25, UV.y * 0.496) : vec2((c - 4.0 + clamp(u, 0.005, 0.995)) * 0.5, 0.504 + UV.y * 0.496);
	float g = INSTANCE_CUSTOM.g;
	tinte = mix(vec3(0.4, 0.56, 0.6), vec3(0.68, 0.74, 0.55), g * g) * (0.74 + 0.42 * fract(g * 7.3));
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	vec4 c = texture(tex, UV);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	// la copa se ilumina como una bola: el sol da por un lado y por arriba
	NORMAL = normalize(vec3(pos.x * 0.75, (pos.y - 0.3) * 1.7 + 0.35, 0.5));
	ALBEDO = c.rgb * tinte;
	ROUGHNESS = 1.0;
}
"""

static var _mat: ShaderMaterial
static var _quad: ArrayMesh


static func material_arbol() -> ShaderMaterial:
	if _mat == null:
		var s := Shader.new()
		s.code = SH_ARBOL
		_mat = ShaderMaterial.new()
		_mat.shader = Datos.cache_shader(s)
		_mat.set_shader_parameter("tex", load("res://texturas/arboles.png"))
	return _mat


static func _cuadro() -> ArrayMesh:
	if _quad == null:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), Vector3(0.5, 1, 0), Vector3(-0.5, 1, 0)])
		a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
		a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
		a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
		_quad = ArrayMesh.new()
		_quad.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return _quad


## Los árboles de un trozo de 64 m: de cerca sueltos, de lejos macizos enteros de un golpe
static func arboles(t: Terreno, raiz: Node3D, k: Vector2i, x0: float, z0: float, lod: int, g: Dictionary) -> void:
	var tm := t.tramos
	# todo sale de la rejilla que ya se ha calculado para el suelo (sin volver a tirar de ruido)
	var ng: int = g["n"]
	var hs: PackedFloat32Array = g["hs"]
	var bos: PackedFloat32Array = g["bos"]
	var lats: PackedFloat32Array = g["lats"]
	var avs: PackedFloat32Array = g["avs"]
	var pesos: PackedFloat32Array = g["pesos"]
	var tipos: PackedInt32Array = g["tipos"]
	var pg := Terreno.TAM_TROZO / (ng - 1)
	var tr: Dictionary = {}
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector3i(k.x, k.y, t.semilla + 5))
	var paso := 6.2 if lod == 0 else 11.5
	if t.calidad_baja or OS.has_feature("mobile"):
		paso = 8.0 if lod == 0 else 15.0
	var n := int(Terreno.TAM_TROZO / paso)
	paso = Terreno.TAM_TROZO / n
	var trs: Array = []
	var cus: Array = []
	for i in n:
		for j in n:
			var x := x0 + (i + r.randf()) * paso
			var z := z0 + (j + r.randf()) * paso
			var q0 := r.randf()
			var q1 := r.randf()
			var q2 := r.randf()
			var q3 := r.randf()
			var gx := clampf((x - x0) / pg, 0.0, ng - 1.001)
			var gz := clampf((z - z0) / pg, 0.0, ng - 1.001)
			var kk := int(gz + 0.5) * ng + int(gx + 0.5)
			if tipos[kk] != Tramos.VALLE or pesos[kk] < 0.25:
				continue
			var l := lats[kk]
			var d := bos[kk] * smoothstep(0.25, 0.6, pesos[kk])
			if d < 0.35 and q0 >= 0.035:
				continue
			var a := avs[kk]
			if tr.is_empty():
				tr = tm.tramo_en(a)
				if tr.is_empty() or int(tr["tipo"]) != Tramos.VALLE:
					tr = {}
					continue
			var suelto := false
			if d < 0.35:
				# algún árbol suelto por los prados
				suelto = q0 < 0.035 and absf(l) > 24.0 and absf(l) > tm.medio_valle(tr, a) + 8.0
				var ig: Array = tr["iglesia"]
				if Vector2(a - float(ig[0]), l - float(ig[1])).length() < 32.0:
					suelto = false
				if not suelto:
					continue
			elif q0 > 0.35 + d * 0.8:
				continue
			var ix := int(gx)
			var iz := int(gz)
			var w0 := ng + 2
			var k0 := (iz + 1) * w0 + ix + 1
			var y := lerpf(lerpf(hs[k0], hs[k0 + 1], gx - ix), lerpf(hs[k0 + w0], hs[k0 + w0 + 1], gx - ix), gz - iz) - 0.35
			var alto := y - tm.rasante_valle(tr, a)
			var celda := 0
			var w := 0.0
			var h := 0.0
			if lod == 1 and not suelto:
				celda = 4 + int(q1 * 1.99)
				w = lerpf(24.0, 31.0, q2)
				h = lerpf(12.0, 16.0, q3)
				y -= 2.2
			else:
				# arriba de las lomas, abetos
				celda = 3 if q1 < clampf((alto - 26.0) / 40.0, 0.04, 0.6) else int(q1 * 2.99)
				h = lerpf(8.5, 13.5, q3) * (1.25 if celda == 3 else 1.0)
				w = h * lerpf(0.95, 1.2, q2) * (0.82 if celda == 3 else 1.0)
				if d >= 0.35:
					y -= h * 0.12
			trs.append(Transform3D(Basis.from_scale(Vector3(w, h, w)), Vector3(x, y, z)))
			cus.append(Color(celda / 8.0, clampf(q2 * 0.75 + (0.25 if suelto else 0.0), 0.0, 1.0), q3, 0))
	if trs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _cuadro()
	mm.instance_count = trs.size()
	for i in trs.size():
		mm.set_instance_transform(i, trs[i])
		mm.set_instance_custom_data(i, cus[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = material_arbol()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lod == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(mi)


# ------------------------------------------------------------------ lo que se construye una vez

static func _y(t: Terreno, a: float, l: float) -> float:
	var p := t.ruta.punto(a, l)
	return t._altura_con(p.x, p.y, t.zonas(p.x, p.y))


static func _p(t: Terreno, a: float, l: float, y: float) -> Vector3:
	var p := t.ruta.punto(a, l)
	return Vector3(p.x, y, p.y)


## Lista de tareas cortas para levantar el valle poco a poco. Empieza por lo que el jugador tiene más cerca
static func obras(t: Terreno, tr: Dictionary, desde: float) -> Array:
	var r: Array = []
	var a0 := float(tr["a0"]) + 12.5
	var a1 := float(tr["a1"]) - 25.5
	var trozos: Array = []
	var a := a0
	while a < a1 - 0.1:
		trozos.append([a, minf(a + 60.0, a1)])
		a += 60.0
	trozos.sort_custom(func(p, q): return absf(p[0] + 30.0 - desde) < absf(q[0] + 30.0 - desde))
	for q: Array in trozos:
		for lado in [-1.0, 1.0]:
			r.append(_quitamiedos.bind(t, tr, lado, q[0], q[1]))
	r.append(_edificios.bind(t, tr))
	r.append(_camino.bind(t, tr))
	for lado in [-1.0, 1.0]:
		var b := float(tr["a0"]) + 260.0
		while b < float(tr["a1"]) - 190.0:
			r.append(_vallas.bind(t, tr, lado, b, b + 150.0))
			b += 190.0
	return r


static func _edificios(t: Terreno, tr: Dictionary) -> void:
	for q in [["iglesia", [tr["iglesia"]]], ["caserio", tr["casas"]], ["vacas", tr["vacas"]], ["balas", tr["balas"]]]:
		for s: Array in q[1]:
			var a := float(s[0])
			var l := float(s[1])
			var mi := MeshInstance3D.new()
			mi.mesh = Hitos.malla(q[0])
			mi.material_override = ModeloCoche.material_rueda()
			mi.position = _p(t, a, l, _y(t, a, l) - (0.25 if q[0] in ["iglesia", "caserio"] else 0.05))
			# la iglesia, de costado a la carretera con el campanario hacia el que llega; las casas, de frente
			mi.rotation.y = t.ruta.rumbo(a) + (0.25 * signf(l) if q[0] == "iglesia" else 0.4)
			mi.visibility_range_end = 700.0 if q[0] == "iglesia" else 420.0
			t.add_child(mi)


## Doble bionda con postes gruesos, a los dos lados, sin un hueco
static func _quitamiedos(t: Terreno, tr: Dictionary, lado: float, d0: float, d1: float) -> void:
	var tm := t.tramos
	var a0 := float(tr["a0"]) + 12.5
	var a1 := float(tr["a1"]) - 25.5
	var perfil := [[0.0, 0.42], [0.07, 0.5], [0.07, 0.56], [0.0, 0.62], [0.07, 0.68], [0.07, 0.74], [0.0, 0.82]]
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := d0
	var n := int((d0 - a0) / 4.0 + 0.5)
	while a < d1 - 0.1:
		var b := minf(a + 4.0, d1)
		var la: float = tm.medio_valle(tr, a) * lado
		var lb: float = tm.medio_valle(tr, minf(b, a1)) * lado
		var ya := _y(t, a, la)
		var yb := _y(t, b, lb)
		var pa := _p(t, a, la, ya)
		var pb := _p(t, b, lb, yb)
		var dirv := (pb - pa).normalized()
		var fuera = Vector3.UP.cross(dirv).normalized() * lado      # hacia fuera de la carretera
		for piso in [0.0, 0.52]:
			for j in perfil.size() - 1:
				var o0 = -fuera * float(perfil[j][0]) + Vector3(0, float(perfil[j][1]) + piso, 0)
				var o1 = -fuera * float(perfil[j + 1][0]) + Vector3(0, float(perfil[j + 1][1]) + piso, 0)
				var nn = (o1 - o0).cross(dirv).normalized()
				if nn.dot(-fuera) < 0.0:
					nn = -nn
				var tono := ACERO * (0.92 + 0.16 * float((n * 7 + j) % 3) / 2.0)
				for v in [pa + o0, pb + o0, pb + o1, pa + o0, pb + o1, pa + o1]:
					s.set_color(Color(tono.r, tono.g, tono.b))
					s.set_normal(nn)
					s.add_vertex(v)
		# poste y captafaro
		ModeloCoche.bloque(s, pa + fuera * 0.09 + Vector3(0, 0.66, 0), Vector3(0.16, 1.4, 0.16), Color(0.5, 0.52, 0.54))
		if n % 3 == 0:
			ModeloCoche.bloque(s, pa - fuera * 0.09 + Vector3(0, 1.16, 0), Vector3(0.1, 0.12, 0.1), Color(1.0, 0.28, 0.1) if lado < 0.0 else Color(1.0, 0.85, 0.3))
		n += 1
		a = b
	# cabezas del embudo: flechas amarillas y negras
	for q in [a0, a1]:
		if q == a0 and d0 > a0 + 1.0 or q == a1 and d1 < a1 - 1.0:
			continue
		var lq: float = tm.medio_valle(tr, clampf(q, a0, a1 - 0.2)) * lado
		var pq := _p(t, q, lq, _y(t, q, lq))
		for k in 4:
			ModeloCoche.bloque(s, pq + Vector3(0, 0.3 + k * 0.42, 0), Vector3(0.75, 0.42, 0.75), Color(0.98, 0.76, 0.1) if k % 2 == 0 else Color(0.08, 0.08, 0.08))
	if _macero == null:
		_macero = StandardMaterial3D.new()
		_macero.vertex_color_use_as_albedo = true
		_macero.metallic = 0.25
		_macero.roughness = 0.5
		_macero.cull_mode = BaseMaterial3D.CULL_DISABLED
	t._malla(s, _macero, true)


## Cercas de madera de los prados, detrás del quitamiedos
static func _vallas(t: Terreno, tr: Dictionary, lado: float, d0: float, d1: float) -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector2(d0 * lado, t.semilla))
	var mad := Color(0.4, 0.32, 0.24)
	var a := d0 + r.randf_range(0.0, 35.0)
	var l0 := r.randf_range(17.0, 21.0)
	var ant := Vector3.ZERO
	while a < minf(d1, float(tr["a1"]) - 180.0):
		var l: float = (l0 + sin(a * 0.05) * 1.5) * lado
		var p := _p(t, a, l, _y(t, a, l))
		ModeloCoche.bloque(s, p + Vector3(0, 0.6, 0), Vector3(0.13, 1.3, 0.13), mad * r.randf_range(0.85, 1.1))
		if ant != Vector3.ZERO:
			var nn := Vector3.UP.cross(p - ant).normalized() * -lado
			for y in [0.55, 1.0]:
				var q := [ant + Vector3(0, y - 0.06, 0), p + Vector3(0, y - 0.06, 0), p + Vector3(0, y + 0.06, 0), ant + Vector3(0, y + 0.06, 0)]
				for v in [q[0], q[1], q[2], q[0], q[2], q[3]]:
					s.set_color(mad)
					s.set_normal(nn)
					s.add_vertex(v)
		ant = p
		a += 3.2
	t._malla(s, _material_doble(), false)


static var _mdoble: StandardMaterial3D
static var _macero: StandardMaterial3D


static func _material_doble() -> StandardMaterial3D:
	if _mdoble == null:
		_mdoble = _mat_doble()
	return _mdoble


static func _mat_doble() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Senda de tierra que sube a la iglesia
static func _camino(t: Terreno, tr: Dictionary) -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ig: Array = tr["iglesia"]
	var li := signf(float(ig[1]))
	var ini := Vector2(float(ig[0]) - 62.0, li * 12.5)
	var fin := Vector2(float(ig[0]) - 12.5, float(ig[1]))
	var n := 34
	var pi: Array = []
	for i in n + 1:
		var f := float(i) / n
		var q := ini.lerp(fin, f) + Vector2(sin(f * PI) * 14.0, 0.0) + Vector2(0, sin(f * 9.0) * 1.2)
		pi.append(q)
	for i in n:
		var a: Vector2 = pi[i]
		var b: Vector2 = pi[i + 1]
		var d := (b - a).normalized()
		var o := Vector2(-d.y, d.x) * 1.15
		var vs: Array = []
		for q: Vector2 in [a - o, a + o, b + o, b - o]:
			vs.append(_p(t, q.x, q.y, _y(t, q.x, q.y) + 0.12))
		var tono := 0.92 + 0.16 * float(i % 3) / 2.0
		for v in [vs[0], vs[1], vs[2], vs[0], vs[2], vs[3]]:
			s.set_color(Color(0.42 * tono, 0.31 * tono, 0.22 * tono))
			s.set_normal(Vector3.UP)
			s.add_vertex(v)
	t._malla(s, _material_doble(), false)
