class_name Banderas
extends Node3D
## Banderas de la ruta (cada 100 m a los dos lados) con tela que ondea según el viento de verdad
## (dirección y fuerza de la carrera: flojas cuelgan, con vendaval restallan) y palo con física:
## si un coche las golpea se doblan y vuelven con un muelle; si el golpe es fuerte se quedan tumbadas.

const CELDA := 8.0
const RADIO := 1.3

var clima: Clima
var coches: Array = []
var _mm: MultiMesh
var _mat: ShaderMaterial
var _pos: Array = []          # Vector3 de cada bandera
var _ang: Array = []          # Vector2: inclinación (dirección * ángulo, rad)
var _vel: Array = []          # Vector2: velocidad de la inclinación
var _rota: Array = []         # bool: se quedó tumbada
var _activas := {}            # índices que se están moviendo
var _rejilla := {}


func construir(terreno: Terreno, lista_coches: Array, cl: Clima) -> void:
	clima = cl
	coches = lista_coches
	var largo := terreno.ruta.largo()
	var n := int(largo / 100.0)
	for i in n:
		var av := (i + 1) * 100.0
		for la in [9.5, -9.5]:
			if terreno.tramos.hueco(av, la):
				continue
			var p := terreno.punto(av, la)
			_pos.append(p)
			_ang.append(Vector2.ZERO)
			_vel.append(Vector2.ZERO)
			_rota.append(false)
			var c := Vector2i(int(floor(p.x / CELDA)), int(floor(p.z / CELDA)))
			if not _rejilla.has(c):
				_rejilla[c] = []
			_rejilla[c].append(_pos.size() - 1)
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true          # en Compatibility hace falta para que lleguen los colores del vértice
	_mm.use_custom_data = true
	_mm.mesh = _malla()
	_mm.instance_count = _pos.size()
	for i in _pos.size():
		_mm.set_instance_transform(i, Transform3D(Basis(), _pos[i]))
		_mm.set_instance_color(i, Color.WHITE)
		_mm.set_instance_custom_data(i, Color(0, 0, randf() * 10.0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	_mat = ShaderMaterial.new()
	_mat.shader = Datos.cache_shader(_shader())
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mi)


## Palo blanco con franjas rojas y tela roja subdividida (UV.x = distancia al palo, -1 en el palo)
func _malla() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var alto := 3.0
	var r := 0.045
	var segs := 6
	for k in 6:
		var y0 := alto * k / 6.0
		var y1 := alto * (k + 1) / 6.0
		var col := Color(0.95, 0.95, 0.9) if k % 2 == 0 else Color(0.85, 0.12, 0.08)
		for j in segs:
			var a0 := TAU * j / segs
			var a1 := TAU * (j + 1) / segs
			var p0 := Vector3(cos(a0) * r, y0, sin(a0) * r)
			var p1 := Vector3(cos(a1) * r, y0, sin(a1) * r)
			var p2 := Vector3(cos(a1) * r, y1, sin(a1) * r)
			var p3 := Vector3(cos(a0) * r, y1, sin(a0) * r)
			for q in [[p0, p2, p1], [p0, p3, p2]]:
				for v in q:
					s.set_color(col)
					s.set_uv(Vector2(-1.0, v.y))
					s.set_normal(Vector3(v.x, 0, v.z).normalized())
					s.add_vertex(v)
	# tela: 10 x 4 cuadros, de 1,1 m x 0,7 m, colgada arriba del palo
	var nu := 10
	var nv := 4
	var largo := 1.1
	var h := 0.7
	for iu in nu:
		for iv in nv:
			var u0 := float(iu) / nu
			var u1 := float(iu + 1) / nu
			var v0 := float(iv) / nv
			var v1 := float(iv + 1) / nv
			var col2 := Color(0.9, 0.12, 0.08) if iv != 1 else Color(0.98, 0.92, 0.85)
			var pts := [Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v0), Vector2(u1, v1), Vector2(u0, v1)]
			for pp in pts:
				s.set_color(col2)
				s.set_uv(Vector2(pp.x, pp.y))
				s.set_normal(Vector3(0, 0, 1))
				s.add_vertex(Vector3(pp.x * largo, alto - pp.y * h, 0))
	return s.commit()


func _shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform vec2 viento = vec2(3.0, 0.0);
varying vec3 col;
vec3 girar(vec3 p, vec3 eje, float a) {
	float c = cos(a);
	float s = sin(a);
	return p * c + cross(eje, p) * s + eje * dot(eje, p) * (1.0 - c);
}
void vertex() {
	col = COLOR.rgb;
	float fase = INSTANCE_CUSTOM.b;
	float fuerza = length(viento);
	vec2 d = fuerza > 0.01 ? viento / fuerza : vec2(1.0, 0.0);
	float s = clamp(fuerza / 10.0, 0.08, 1.3);
	if (UV.x >= 0.0) {
		float u = UV.x;
		float v = UV.y;
		// con poco viento cuelga; con mucho se pone horizontal y restalla
		vec3 dir = normalize(mix(vec3(0.0, -1.0, 0.0), vec3(d.x, 0.0, d.y), clamp(s * 1.2, 0.1, 1.0)));
		vec3 lado = normalize(vec3(-d.y, 0.0, d.x));
		float t = TIME * (3.0 + 7.0 * s) + fase;
		float onda = sin(t - u * 6.5) * (0.06 + 0.16 * s) * u + sin(t * 1.7 - u * 11.0 + v * 3.0) * 0.04 * s * u;
		vec3 arriba = vec3(0.0, 3.0 - v * 0.7, 0.0);
		VERTEX = arriba + dir * u * 1.1 + lado * onda + vec3(0.0, -u * u * 0.25 * (1.0 - min(s, 1.0)), 0.0);
		NORMAL = normalize(cross(dir, vec3(0.0, 1.0, 0.0)) + lado * cos(t - u * 6.5) * 0.6 * s);
	}
	// el palo se inclina un poco con el viento y se dobla con los golpes (custom.rg = inclinación)
	vec2 inc = INSTANCE_CUSTOM.rg + d * min(fuerza, 25.0) * 0.004;
	float ang = length(inc);
	if (ang > 0.0001) {
		vec3 eje = normalize(vec3(inc.y, 0.0, -inc.x));
		VERTEX = girar(VERTEX, eje, ang);
		NORMAL = girar(NORMAL, eje, ang);
	}
}
void fragment() {
	ALBEDO = col;
	ROUGHNESS = 0.85;
}
"""
	return sh


func _process(dt: float) -> void:
	if _mm == null:
		return
	if clima:
		_mat.set_shader_parameter("viento", clima.viento)
	# golpes de los coches
	for c in coches:
		var cc: CocheSim = c
		var v := Vector2(cc.vel.x, cc.vel.z)
		if v.length() < 2.0:
			continue
		var cx := int(floor(cc.pos.x / CELDA))
		var cz := int(floor(cc.pos.z / CELDA))
		for ox in range(-1, 2):
			for oz in range(-1, 2):
				var lista = _rejilla.get(Vector2i(cx + ox, cz + oz))
				if lista == null:
					continue
				for i in lista:
					if _rota[i]:
						continue
					var p: Vector3 = _pos[i]
					var dd := Vector2(p.x - cc.pos.x, p.z - cc.pos.z)
					if dd.length() < RADIO and (_ang[i] as Vector2).length() < 0.5:
						var fuerte := v.length() > 16.0
						_vel[i] = (_vel[i] as Vector2) + v.normalized() * (v.length() * 0.35 + 2.0)
						if fuerte and randf() < 0.6:
							_rota[i] = true
							_ang[i] = v.normalized() * 1.45
							_vel[i] = Vector2.ZERO
						_activas[i] = true
	# muelle del palo
	var quitar: Array = []
	for i in _activas.keys():
		if _rota[i]:
			var cd := _mm.get_instance_custom_data(i)
			_mm.set_instance_custom_data(i, Color(_ang[i].x, _ang[i].y, cd.b, 0))
			quitar.append(i)
			continue
		var a: Vector2 = _ang[i]
		var w: Vector2 = _vel[i]
		w += (-a * 38.0 - w * 3.2) * dt
		a += w * dt
		if a.length() > 1.2:
			a = a.normalized() * 1.2
			w *= -0.3
		_ang[i] = a
		_vel[i] = w
		var cd2 := _mm.get_instance_custom_data(i)
		_mm.set_instance_custom_data(i, Color(a.x, a.y, cd2.b, 0))
		if a.length() < 0.002 and w.length() < 0.01:
			_mm.set_instance_custom_data(i, Color(0, 0, cd2.b, 0))
			quitar.append(i)
	for i in quitar:
		_activas.erase(i)
