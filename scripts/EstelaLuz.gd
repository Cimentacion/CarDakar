extends MeshInstance3D
## Estelas de luz de todos los coches que la llevan (una sola malla). Cada coche deja una cinta de pie que se apaga
## en segundo y medio; al que la cruza le da un calambre. Cada aparato calcula las suyas: no va nada por la red.

const DURA := 1.5              # segundos que tarda en apagarse
const PASO := 1.1              # metros entre puntos
const MAXP := 72
const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
	float y = UV.y;
	float vida = COLOR.a;
	float filo = smoothstep(0.86, 0.97, y) + (1.0 - smoothstep(0.02, 0.1, y)) * 0.55;
	float pulso = 0.5 + 0.5 * sin(UV.x * 1.7 + TIME * 21.0);
	float rejilla = smoothstep(0.93, 1.0, fract(UV.x * 0.42)) * 0.5;
	float cuerpo = mix(0.88, 0.34, y) * (0.82 + 0.18 * pulso) + rejilla * (1.0 - y);
	vec3 col = COLOR.rgb * COLOR.rgb;
	ALBEDO = mix(col, mix(col, vec3(1.0), 0.72), clamp(filo, 0.0, 1.0)) * (1.0 + 0.35 * filo + 0.25 * rejilla);
	ALPHA = clamp(cuerpo + filo, 0.0, 0.97) * smoothstep(0.0, 0.7, vida);
}
"""

static var _mat: ShaderMaterial
var lista: Array = []         # {c, col, pts: [[abajo, arriba, t, metros]], z}
var _t := 0.0
var _malla := ArrayMesh.new()


func _init() -> void:
	if _mat == null:
		var sh := Shader.new()
		sh.code = SHADER
		_mat = ShaderMaterial.new()
		_mat.shader = sh
	mesh = _malla
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-20000, -500, -20000), Vector3(40000, 2000, 40000))


## El color de tu pintura, pero de neón
static func neon(html: String) -> Color:
	var c := Color.html(html)
	if c.s < 0.2:
		return Color(0.25, 0.85, 1.0)
	return Color.from_hsv(c.h, clampf(c.s * 1.2, 0.75, 1.0), 1.0)


func pon(c: CocheSim) -> void:
	for e: Dictionary in lista:
		if e["c"] == c:
			return
	lista.append({"c": c, "col": neon(str(c.cfg.get("c1", "2fd0ff"))), "pts": [], "m": 0.0})


func quita(c: CocheSim) -> void:
	lista = lista.filter(func(e): return e["c"] != c)


## focos = dónde están las cámaras (las estelas lejanas ni se calculan)
func paso(dt: float, focos: Array) -> void:
	_t += dt
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var co := PackedColorArray()
	var ix := PackedInt32Array()
	for e: Dictionary in lista:
		var c: CocheSim = e["c"]
		var pts: Array = e["pts"]
		while not pts.is_empty() and _t - float(pts[0][2]) > DURA:
			pts.pop_front()
		var cerca := focos.is_empty()
		for f: Vector3 in focos:
			if c.pos.distance_squared_to(f) < 170.0 * 170.0:
				cerca = true
		var vel := Vector2(c.vel.x, c.vel.z).length()
		var tr := c.transformacion()
		var cola := tr * Vector3(0, 0.12, -(c.semi + c.radio_c) * 0.92)
		var alto := tr.basis.y.normalized() * 0.95
		if cerca and vel > 7.0 and c.volcado_t <= 0.0:
			if pts.is_empty() or cola.distance_squared_to(pts[-1][0]) > PASO * PASO:
				if not pts.is_empty():
					var d: float = cola.distance_to(pts[-1][0])
					if d > 14.0:
						pts.clear()
					e["m"] = fmod(float(e["m"]) + d, 4000.0)
				pts.append([cola, cola + alto, _t, e["m"]])
				if pts.size() > MAXP:
					pts.pop_front()
		if pts.size() < 2:
			continue
		var col: Color = e["col"]
		var i0 := v.size()
		var n := pts.size()
		for k in n + 1:
			# el último punto va pegado a la cola del coche
			var p: Array = pts[k] if k < n else [cola, cola + alto, _t, float(e["m"]) + cola.distance_to(pts[-1][0])]
			var vida := clampf(1.0 - (_t - float(p[2])) / DURA, 0.0, 1.0)
			var cc := Color(col.r, col.g, col.b, vida)
			v.push_back(p[0])
			v.push_back(p[1])
			u.push_back(Vector2(p[3], 0.0))
			u.push_back(Vector2(p[3], 1.0))
			co.push_back(cc)
			co.push_back(cc)
			if k > 0:
				var a := i0 + k * 2
				ix.append_array(PackedInt32Array([a - 2, a - 1, a, a, a - 1, a + 1]))
	_malla.clear_surfaces()
	visible = not ix.is_empty()
	if ix.is_empty():
		return
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = v
	ar[Mesh.ARRAY_TEX_UV] = u
	ar[Mesh.ARRAY_COLOR] = co
	ar[Mesh.ARRAY_INDEX] = ix
	_malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)


## Quién acaba de cruzar una estela ajena: [[coche, punto]…]
func cruces(rejilla: Dictionary, celda: float) -> Array:
	var r: Array = []
	for e: Dictionary in lista:
		var dueno: CocheSim = e["c"]
		for p: Array in e["pts"]:
			if _t - float(p[2]) < 0.12:
				continue
			var q: Vector3 = p[0]
			var l = rejilla.get(Vector2i(int(floor(q.x / celda)), int(floor(q.z / celda))))
			if l == null:
				continue
			for o: CocheSim in l:
				if o == dueno or o.remoto or o.calambre_t > 0.0 or absf(o.pos.y - q.y) > 1.6:
					continue
				var d := q - o.pos
				d.y = 0.0
				if d.length_squared() < (o.radio_c + 0.5) * (o.radio_c + 0.5):
					r.append([o, q])
	return r
