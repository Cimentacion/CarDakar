class_name Terreno
extends Node3D
## Desierto infinito: se genera por trozos alrededor de las cámaras.
## Tipos de suelo (zonas): ERG (dunas de arena), HAMADA (llanura de piedras, dura y bacheada),
## FESH-FESH (polvo finísimo, te hunde) y CHOTT (salar blanco, plano y resbaladizo).
## Las dunas son transversales al viento: ladera suave de barlovento y cara de avalancha empinada.

const TAM_TROZO := 64.0
const RADIO := 470.0
const RADIO_LOD := 230.0
const BORDE := 150.0          # a partir de aquí te empuja de vuelta a la pista
const ANCHO_PISTA := 5.0

var ruta := Ruta.new()
var origen := Vector3.ZERO
var dir := Vector3(0, 0, 1)       # dirección de salida (para el clima y la parrilla)
var lado := Vector3(1, 0, 0)
var eje_dunas := Vector2(1, 0)
var mojado := 0.0
var material: ShaderMaterial
var rng := RandomNumberGenerator.new()
var semilla := 0
var _mallas_extra: Array = []
var fondo: MeshInstance3D           # dunas grandes del horizonte, siguen a la cámara
var trozos := {}                   # Vector2i -> {"nodo": Node3D, "lod": int}

var n_zona := FastNoiseLite.new()
var n_zona2 := FastNoiseLite.new()
var n_warp := FastNoiseLite.new()
var n_campo := FastNoiseLite.new()
var n_fase := FastNoiseLite.new()
var n_ondula := FastNoiseLite.new()
var n_rizo := FastNoiseLite.new()
var n_piedra := FastNoiseLite.new()
var n_blanda := FastNoiseLite.new()

static var _malla_roca: Mesh
static var _malla_mata: Mesh


func configurar(sem: int, angulo: float) -> void:
	semilla = sem
	rng.seed = sem
	dir = Vector3(sin(angulo), 0, cos(angulo))
	lado = Vector3(cos(angulo), 0, -sin(angulo))
	ruta.construir(sem, angulo)
	var ae := rng.randf() * TAU
	eje_dunas = Vector2(cos(ae), sin(ae))
	var cfg := [[n_zona, 0.0011], [n_zona2, 0.0015], [n_warp, 0.004], [n_campo, 0.0035], [n_fase, 0.006],
		[n_ondula, 0.003], [n_rizo, 0.06], [n_piedra, 0.12], [n_blanda, 0.02]]
	for i in cfg.size():
		var n: FastNoiseLite = cfg[i][0]
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.fractal_type = FastNoiseLite.FRACTAL_NONE
		n.seed = sem + i * 13
		n.frequency = cfg[i][1]


# ------------------------------------------------------------------ funciones del suelo

## Pesos de cada zona: x = erg, y = hamada, z = fesh-fesh, w = chott
func zonas(x: float, z: float) -> Vector4:
	var d0 := sqrt(x * x + z * z)
	var n1 := n_zona.get_noise_2d(x, z)
	var n2 := n_zona2.get_noise_2d(x, z)
	var ham := smoothstep(0.12, 0.32, n1)
	ham = maxf(ham, 1.0 - smoothstep(170.0, 270.0, d0))    # salida dura; a los ~250 m cambia
	var chott := smoothstep(0.42, 0.58, -n2) * (1.0 - ham)
	var fesh := smoothstep(0.3, 0.48, n2) * (1.0 - ham)
	var erg := maxf(0.0, 1.0 - ham - chott - fesh)
	return Vector4(erg, ham, fesh, chott)


func _altura_con(x: float, z: float, zw: Vector4) -> float:
	var d0 := sqrt(x * x + z * z)
	var fuerza := smoothstep(60.0, 700.0, d0)
	var p := Vector2(x, z)
	var u := p.dot(eje_dunas) + n_warp.get_noise_2d(x, z) * 38.0
	var v := p.x * -eje_dunas.y + p.y * eje_dunas.x
	var campo := n_campo.get_noise_2d(x * 0.8, z * 0.8) * 0.5 + 0.5
	var lam := 75.0 + 55.0 * campo
	var ph := fposmod(u / lam + n_fase.get_noise_1d(v) * 0.8, 1.0)
	var perfil: float
	if ph < 0.74:
		var a := ph / 0.74
		perfil = a * a * (3.0 - 2.0 * a)
	else:
		var b := (ph - 0.74) / 0.26
		perfil = 1.0 - b * b * (3.0 - 2.0 * b)
	var dunas := perfil * (2.5 + 17.0 * pow(campo, 1.4)) * zw.x * fuerza
	# dunas pequeñas cruzadas encima de las grandes (como en el erg de verdad)
	var e2 := eje_dunas.rotated(0.6)
	var u2 := p.dot(e2) + n_warp.get_noise_2d(x * 2.3, z * 2.3) * 9.0
	var ph2 := fposmod(u2 / 23.0, 1.0)
	var perfil2 := ph2 / 0.7 if ph2 < 0.7 else 1.0 - (ph2 - 0.7) / 0.3
	perfil2 = perfil2 * perfil2 * (3.0 - 2.0 * perfil2)
	dunas += perfil2 * 1.4 * zw.x * fuerza * (0.35 + 0.65 * campo)
	var ond := n_ondula.get_noise_2d(x, z)
	var h := dunas + ond * (2.0 + 7.0 * zw.x * fuerza) + ond * 2.0 * zw.z
	h += n_piedra.get_noise_2d(x, z) * 0.35 * zw.y
	h += n_rizo.get_noise_2d(x, z) * 0.2 * (zw.x + zw.z)
	h = lerpf(h, -1.2 + n_rizo.get_noise_2d(x, z) * 0.04, zw.w)
	h *= smoothstep(30.0, 110.0, d0)
	return h


func altura(x: float, z: float) -> float:
	return _altura_con(x, z, zonas(x, z))


## Vector4(altura, blandura 0..1, agarre del suelo, rugosidad)
func muestra(x: float, z: float) -> Vector4:
	var zw := zonas(x, z)
	var h := _altura_con(x, z, zw)
	var bl := clampf(n_blanda.get_noise_2d(x, z) * 1.5 + 0.35, 0.0, 1.0)
	var s := zw.x * bl * 0.85 + zw.y * 0.03 + zw.z * 0.95 + zw.w * 0.08
	s *= 1.0 - mojado * 0.55
	var mu := 1.0 - 0.35 * zw.w - 0.1 * mojado
	var rug := zw.y * 1.0 + 0.15
	return Vector4(h, s, mu, rug)


func blandura(x: float, z: float) -> float:
	return muestra(x, z).y


func normal(x: float, z: float) -> Vector3:
	var hx := altura(x - 1.0, z) - altura(x + 1.0, z)
	var hz := altura(x, z - 1.0) - altura(x, z + 1.0)
	return Vector3(hx, 2.0, hz).normalized()


## Coordenadas de carrera: x = avance por la ruta, y = lateral (positivo a la izquierda)
func a_carrera(x: float, z: float, pista := -1) -> Vector2:
	var r := ruta.proyectar(x, z, pista)
	return Vector2(r.x, r.y)


func punto(avance: float, lateral: float) -> Vector3:
	var q := ruta.punto(avance, lateral)
	return Vector3(q.x, altura(q.x, q.y), q.y)


# ------------------------------------------------------------------ construcción

func construir() -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform float mojado = 0.0;
uniform vec2 eje = vec2(1.0, 0.0);
varying vec3 wpos;
varying vec3 wnor;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnor = NORMAL;
}
void fragment() {
	float n = texture(ruido, wpos.xz * 0.045).r;
	float n2 = texture(ruido, wpos.xz * 0.29 + vec2(0.37, 0.11)).r;
	float n3 = texture(ruido, wpos.xz * 1.7).r;
	float nm = texture(ruido, wpos.xz * 0.006 + vec2(0.5, 0.2)).r;
	float ham = COLOR.a;
	// rizos de arena perpendiculares al viento, retorcidos con ruido; se iluminan (tocan la normal)
	float u = dot(wpos.xz, eje) + (n - 0.5) * 7.0 + (n2 - 0.5) * 1.5;
	float fase = u * 2.6;
	float rip = sin(fase) * 0.5 + 0.5;
	float fuerza = (1.0 - ham) * (0.55 + 0.45 * n2) * smoothstep(0.2, 0.9, wnor.y);
	vec3 nw = normalize(wnor + vec3(eje.x, 0.0, eje.y) * cos(fase) * 0.38 * fuerza);
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	// color: grandes manchas ocre/claro, crestas más claras, caras al viento más rojizas
	vec3 c = COLOR.rgb;
	c *= mix(vec3(0.93, 0.9, 0.88), vec3(1.07, 1.04, 0.98), nm);
	// zonas de arena naranja intensa (erg rojo) y otras más pálidas
	float naranja = smoothstep(0.42, 0.66, texture(ruido, wpos.xz * 0.0023 + vec2(0.13, 0.77)).r) * (1.0 - ham);
	c = mix(c, c * vec3(1.22, 0.8, 0.5), naranja * 0.9);
	float palido = smoothstep(0.6, 0.8, texture(ruido, wpos.xz * 0.0031 + vec2(0.61, 0.29)).r) * (1.0 - ham);
	c = mix(c, c * vec3(1.06, 1.04, 1.0) + vec3(0.05), palido * 0.5);
	c *= 0.88 + 0.16 * n + 0.06 * n2;
	c = mix(c, c * vec3(1.08, 0.94, 0.82), smoothstep(0.92, 0.55, wnor.y) * (1.0 - ham) * 0.6);
	c *= mix(1.0, 0.95 + 0.07 * rip, fuerza);
	// vetas que deja el viento
	float veta = smoothstep(0.55, 0.75, texture(ruido, vec2(dot(wpos.xz, eje) * 0.02, dot(wpos.xz, vec2(-eje.y, eje.x)) * 0.35)).r);
	c = mix(c, c * vec3(1.06, 1.03, 0.98), veta * 0.35 * (1.0 - ham));
	// granos que brillan y piedrecitas en la hamada
	c += vec3(0.08, 0.07, 0.05) * smoothstep(0.86, 0.9, n3) * (1.0 - ham);
	// llanura de grava: piedras sueltas y escasas, lenguas de arena que trae el viento y manchas de grava más oscura
	float ng = texture(ruido, wpos.xz * 0.55 + vec2(0.71, 0.33)).r;
	float piedra = smoothstep(0.8, 0.84, ng) * ham;
	c = mix(c, vec3(0.42, 0.33, 0.26), piedra * 0.7);
	c = mix(c, c * vec3(0.9, 0.86, 0.82), smoothstep(0.45, 0.8, n) * ham * 0.35);
	float lengua = smoothstep(0.5, 0.7, texture(ruido, vec2(dot(wpos.xz, eje) * 0.012, dot(wpos.xz, vec2(-eje.y, eje.x)) * 0.05)).r);
	c = mix(c, vec3(0.8, 0.58, 0.34), lengua * ham * 0.6);
	c += (n3 - 0.5) * 0.05 * ham;
	// capa de arena por encima: grano fino irregular y polvo que corre a ras de suelo con el viento
	float g1 = texture(ruido, wpos.xz * 3.7 + vec2(0.2, 0.9)).r;
	float g2 = texture(ruido, wpos.xz * 9.3 + vec2(0.6, 0.1)).r;
	c *= 0.95 + 0.07 * g1 + 0.05 * g2;
	vec2 corre = wpos.xz * 0.08 - eje * TIME * 0.35;
	float polvo = smoothstep(0.55, 0.85, texture(ruido, corre).r) * smoothstep(0.4, 0.8, texture(ruido, corre * 0.37 + vec2(0.3, 0.7)).r);
	c = mix(c, vec3(0.95, 0.8, 0.58), polvo * 0.18);
	c = mix(c, c * vec3(0.55, 0.5, 0.48), mojado);
	ALBEDO = c;
	ROUGHNESS = mix(0.95, 0.45, mojado);
}
// luz de la arena: crestas muy iluminadas, sotavento en sombra fría y una franja naranja saturada en el borde
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float luz = smoothstep(-0.05, 0.6, ndl) * 0.9;
	vec3 borde = vec3(1.0, 0.45, 0.12) * exp(-pow((ndl - 0.08) * 6.0, 2.0)) * 0.55;
	vec3 sombra = vec3(0.32, 0.36, 0.55) * (1.0 - luz) * 0.35;
	DIFFUSE_LIGHT += (LIGHT_COLOR * ATTENUATION * (luz + borde) + sombra * LIGHT_COLOR) / PI;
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
	material.set_shader_parameter("eje", eje_dunas)
	_construir_pista()
	_construir_marcas()
	_construir_fondo()
	actualizar([Vector3.ZERO], 100000)


## Mantiene generados los trozos alrededor de los focos (cámaras). presupuesto = trozos nuevos por llamada
func actualizar(focos: Array, presupuesto := 3) -> void:
	if fondo and not focos.is_empty():
		var f0: Vector3 = focos[0]
		fondo.position = Vector3(f0.x, 0.0, f0.z)
	var necesarios := {}
	var r_celdas := int(ceil(RADIO / TAM_TROZO))
	for f in focos:
		var fc := Vector2i(int(floor(f.x / TAM_TROZO)), int(floor(f.z / TAM_TROZO)))
		for dx in range(-r_celdas, r_celdas + 1):
			for dz in range(-r_celdas, r_celdas + 1):
				var k := fc + Vector2i(dx, dz)
				var centro := Vector2((k.x + 0.5) * TAM_TROZO, (k.y + 0.5) * TAM_TROZO)
				var d := centro.distance_to(Vector2(f.x, f.z))
				if d > RADIO:
					continue
				var lod := 0 if d < RADIO_LOD else 1
				if not necesarios.has(k) or necesarios[k][0] > lod:
					necesarios[k] = [lod, d]
	# quitar los que sobran
	for k in trozos.keys():
		if not necesarios.has(k):
			trozos[k]["nodo"].queue_free()
			trozos.erase(k)
	# construir los que faltan, primero los más cercanos
	var pendientes: Array = []
	for k in necesarios.keys():
		var lod: int = necesarios[k][0]
		if not trozos.has(k) or trozos[k]["lod"] != lod:
			pendientes.append([necesarios[k][1], k, lod])
	pendientes.sort_custom(func(a, b): return a[0] < b[0])
	for i in mini(presupuesto, pendientes.size()):
		var k2: Vector2i = pendientes[i][1]
		if trozos.has(k2):
			trozos[k2]["nodo"].queue_free()
		trozos[k2] = {"nodo": _trozo(k2, pendientes[i][2]), "lod": pendientes[i][2]}


func _trozo(k: Vector2i, lod: int) -> Node3D:
	var celdas := 16 if lod == 0 else 6
	var x0 := k.x * TAM_TROZO
	var z0 := k.y * TAM_TROZO
	var paso := TAM_TROZO / celdas
	var n := celdas + 1
	var w := n + 2
	var hs := PackedFloat32Array()
	hs.resize(w * w)
	var zs: Array = []
	zs.resize(n * n)
	for jz in range(-1, n + 1):
		for ix in range(-1, n + 1):
			var x := x0 + ix * paso
			var z := z0 + jz * paso
			var zw := zonas(x, z)
			hs[(jz + 1) * w + (ix + 1)] = _altura_con(x, z, zw)
			if ix >= 0 and jz >= 0 and ix < n and jz < n:
				zs[jz * n + ix] = zw
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	verts.resize(n * n)
	norms.resize(n * n)
	cols.resize(n * n)
	var c_erg := Color(0.76, 0.53, 0.3)
	var c_cara := Color(0.62, 0.41, 0.21)
	var c_ham := Color(0.66, 0.52, 0.38)   # llanura de grava (reg): beige tostado, no marrón
	var c_fesh := Color(0.86, 0.74, 0.56)
	var c_chott := Color(0.8, 0.74, 0.64)
	for jz in n:
		for ix in n:
			var kk := jz * n + ix
			var h := hs[(jz + 1) * w + (ix + 1)]
			var hl := hs[(jz + 1) * w + ix]
			var hr := hs[(jz + 1) * w + ix + 2]
			var hb := hs[jz * w + ix + 1]
			var hf := hs[(jz + 2) * w + ix + 1]
			var x := x0 + ix * paso
			var z := z0 + jz * paso
			verts[kk] = Vector3(x, h, z)
			var nn := Vector3(hl - hr, 2.0 * paso, hb - hf).normalized()
			norms[kk] = nn
			var zw: Vector4 = zs[kk]
			var empinado := clampf((1.0 - nn.y) * 3.0, 0.0, 1.0)
			var erg := c_erg.lerp(c_cara, empinado * 0.7)
			var bl := clampf(n_blanda.get_noise_2d(x, z) * 1.5 + 0.35, 0.0, 1.0)
			erg = erg.lerp(Color(0.88, 0.68, 0.42), bl * 0.35)
			var c := erg * zw.x + c_ham * zw.y + c_fesh * zw.z + c_chott * zw.w
			# vertex colors no uniformes (estilo PS2): manchas grandes que tiran a rojo o a amarillo,
			# valles más oscuros y un temblor de color distinto en cada vértice
			var vm := n_campo.get_noise_2d(x * 3.1 + 517.0, z * 3.1 - 211.0)
			var vt := n_ondula.get_noise_2d(x * 2.4 - 93.0, z * 2.4 + 41.0)
			c = c.lerp(Color(0.86, 0.42, 0.2), clampf(vm, 0.0, 1.0) * 0.38)
			c = c.lerp(Color(0.93, 0.8, 0.52), clampf(-vm, 0.0, 1.0) * 0.3)
			c = c * (1.0 + vt * 0.12)
			var hv := hash(Vector2i(int(x * 2.0), int(z * 2.0)))
			var j1 := float(hv & 255) / 255.0 - 0.5
			var j2 := float((hv >> 8) & 255) / 255.0 - 0.5
			c = Color(c.r * (1.0 + j1 * 0.09), c.g * (1.0 + (j1 + j2) * 0.045), c.b * (1.0 + j2 * 0.08))
			c = c.darkened(clampf(-(h - (hl + hr + hb + hf) * 0.25) * 0.6, 0.0, 0.18))
			c.a = zw.y
			cols[kk] = c
	var idx := PackedInt32Array()
	for jz in celdas:
		for ix in celdas:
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
	var raiz := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(mi)
	if lod == 0:
		_props(raiz, k, x0, z0)
	add_child(raiz)
	return raiz


func _props(raiz: Node3D, k: Vector2i, x0: float, z0: float) -> void:
	if _malla_roca == null:
		var roca := SphereMesh.new()
		roca.radius = 0.5
		roca.height = 0.7
		roca.radial_segments = 7
		roca.rings = 3
		var mr := StandardMaterial3D.new()
		mr.albedo_color = Color(0.52, 0.42, 0.33)
		mr.roughness = 1.0
		roca.material = mr
		_malla_roca = roca
		var mata := SphereMesh.new()
		mata.radius = 0.6
		mata.height = 0.8
		mata.radial_segments = 6
		mata.rings = 3
		var mm := StandardMaterial3D.new()
		mm.albedo_color = Color(0.38, 0.34, 0.17)
		mata.material = mm
		_malla_mata = mata
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector3i(k.x, k.y, semilla))
	var cz := zonas(x0 + 32.0, z0 + 32.0)
	var n_rocas := int(cz.y * 12.0 + cz.x * 2.0)
	var n_matas := int(cz.x * 5.0 + cz.z * 2.0)
	for tipo in 2:
		var cuantos := n_rocas if tipo == 0 else n_matas
		if cuantos <= 0:
			continue
		var mm2 := MultiMesh.new()
		mm2.transform_format = MultiMesh.TRANSFORM_3D
		mm2.mesh = _malla_roca if tipo == 0 else _malla_mata
		mm2.instance_count = cuantos
		for i in cuantos:
			var x := x0 + r.randf() * TAM_TROZO
			var z := z0 + r.randf() * TAM_TROZO
			var e := r.randf_range(0.3, 1.4) if tipo == 0 else r.randf_range(0.5, 1.1)
			if tipo == 0 and r.randf() < 0.06:
				e = r.randf_range(2.5, 5.0)
			var b := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(e, e * r.randf_range(0.5, 0.9), e * r.randf_range(0.7, 1.2)))
			mm2.set_instance_transform(i, Transform3D(b, Vector3(x, altura(x, z) - e * 0.12, z)))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm2
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(mmi)
	# cactus, huesos, neumáticos viejos y coches abandonados (fuera de la pista)
	if _mallas_extra.is_empty():
		_mallas_extra = [_malla_cactus(), _malla_huesos(), _malla_neumatico(), _malla_chatarra()]
	var cuantos_x := [int(cz.y * 4.0 + cz.z * 3.0 + cz.x * 1.2 + r.randf() * 1.5), int(r.randf() * 2.2), 1 if r.randf() < 0.25 else 0, 1 if r.randf() < 0.07 else 0]
	for tipo in 4:
		if cuantos_x[tipo] <= 0:
			continue
		var mm3 := MultiMesh.new()
		mm3.transform_format = MultiMesh.TRANSFORM_3D
		mm3.mesh = _mallas_extra[tipo]
		var tr: Array = []
		for i in cuantos_x[tipo]:
			var x := x0 + r.randf() * TAM_TROZO
			var z := z0 + r.randf() * TAM_TROZO
			var q := ruta.proyectar(x, z)
			if absf(q.y) < 14.0:
				continue
			var e := r.randf_range(0.7, 1.4)
			var b := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * e)
			if tipo == 3:
				b = b.rotated(Vector3.FORWARD, r.randf_range(-0.3, 0.3))
			tr.append(Transform3D(b, Vector3(x, altura(x, z) - (0.35 if tipo == 3 else 0.05), z)))
		if tr.is_empty():
			continue
		mm3.instance_count = tr.size()
		for i in tr.size():
			mm3.set_instance_transform(i, tr[i])
		var mmi3 := MultiMeshInstance3D.new()
		mmi3.multimesh = mm3
		mmi3.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if tipo in [0, 3] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi3.visibility_range_end = 380.0
		raiz.add_child(mmi3)


static func _malla_cactus() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v := Color(0.27, 0.46, 0.22)
	var v2 := Color(0.22, 0.4, 0.18)
	ModeloCoche.bloque(s, Vector3(0, 1.9, 0), Vector3(0.55, 3.8, 0.55), v, 0.08, 0.08, 0.08)
	ModeloCoche.bloque(s, Vector3(0.55, 1.6, 0), Vector3(0.6, 0.35, 0.35), v2)
	ModeloCoche.bloque(s, Vector3(0.75, 2.3, 0), Vector3(0.35, 1.3, 0.35), v2, 0.05, 0.05, 0.05)
	ModeloCoche.bloque(s, Vector3(-0.5, 2.2, 0), Vector3(0.5, 0.32, 0.32), v2)
	ModeloCoche.bloque(s, Vector3(-0.68, 2.75, 0), Vector3(0.32, 1.0, 0.32), v2, 0.05, 0.05, 0.05)
	ModeloCoche.bloque(s, Vector3(0, 3.85, 0), Vector3(0.2, 0.15, 0.2), Color(0.95, 0.75, 0.3))
	var m := s.commit()
	m.surface_set_material(0, ModeloCoche.mat_fijo())
	return m


static func _malla_huesos() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := Color(0.9, 0.86, 0.76)
	ModeloCoche.bloque(s, Vector3(0, 0.25, 0), Vector3(0.5, 0.42, 0.6), h)
	ModeloCoche.bloque(s, Vector3(0, 0.15, 0.42), Vector3(0.36, 0.25, 0.3), h)
	ModeloCoche.bloque(s, Vector3(-0.12, 0.3, 0.29), Vector3(0.12, 0.12, 0.05), Color(0.1, 0.08, 0.06))
	ModeloCoche.bloque(s, Vector3(0.12, 0.3, 0.29), Vector3(0.12, 0.12, 0.05), Color(0.1, 0.08, 0.06))
	ModeloCoche.bloque(s, Vector3(0.6, 0.06, -0.6), Vector3(1.2, 0.1, 0.12), h)
	ModeloCoche.bloque(s, Vector3(-0.4, 0.06, -0.9), Vector3(0.12, 0.1, 0.9), h)
	var m := s.commit()
	m.surface_set_material(0, ModeloCoche.mat_fijo())
	return m


static func _malla_neumatico() -> Mesh:
	var tm := TorusMesh.new()
	tm.inner_radius = 0.28
	tm.outer_radius = 0.55
	tm.rings = 10
	tm.ring_segments = 6
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.09, 0.08, 0.08)
	mt.roughness = 1.0
	tm.material = mt
	return tm


static func _malla_chatarra() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var oxido := Color(0.55, 0.28, 0.14)
	var oxido2 := Color(0.42, 0.22, 0.12)
	ModeloCoche.bloque(s, Vector3(0, 0.45, 0), Vector3(1.7, 0.7, 3.8), oxido, 0.3, 0.1)
	ModeloCoche.bloque(s, Vector3(0, 1.05, -0.3), Vector3(1.5, 0.55, 1.8), oxido2, 0.4, 0.2, 0.1)
	ModeloCoche.bloque(s, Vector3(0, 1.0, 0.35), Vector3(1.3, 0.4, 0.05), Color(0.1, 0.1, 0.1))
	ModeloCoche.bloque(s, Vector3(0.9, 0.25, 1.2), Vector3(0.3, 0.6, 0.6), Color(0.1, 0.09, 0.09))
	var m := s.commit()
	m.surface_set_material(0, ModeloCoche.mat_fijo())
	return m


## Pista marcada por las rodadas: una cinta oscura que sigue la ruta
func _construir_pista() -> void:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var n := ruta.puntos.size()
	for i in n:
		var p := ruta.puntos[i]
		var t := ruta.dirs[i]
		var izq := Vector2(t.y, -t.x)
		for s in [-1.0, 1.0]:
			var q: Vector2 = p + izq * ANCHO_PISTA * s
			verts.append(Vector3(q.x, altura(q.x, q.y) + 0.06, q.y))
			uvs.append(Vector2((s + 1.0) * 0.5, i * Ruta.PASO / 10.0))
		if i > 0:
			var a := (i - 1) * 2
			idx.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled, depth_draw_never, blend_mix;
void fragment() {
	float x = UV.x;
	float borde = smoothstep(0.0, 0.25, x) * smoothstep(1.0, 0.75, x);
	float rodada = smoothstep(0.06, 0.0, abs(x - 0.3)) + smoothstep(0.06, 0.0, abs(x - 0.7));
	float marcas = 0.5 + 0.5 * sin(UV.y * 40.0);
	ALBEDO = vec3(0.42, 0.29, 0.17) * (0.85 + 0.15 * marcas * rodada);
	ALPHA = borde * (0.32 + 0.35 * rodada);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.render_priority = -1
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Anillo de dunas grandes en el horizonte (de 520 m a 1,7 km), más allá de los trozos que se cargan.
## Sale con el mismo material de arena, así que coge las mismas luces, naranjas y sombras.
func _construir_fondo() -> void:
	var n := FastNoiseLite.new()
	n.seed = semilla + 31
	n.frequency = 0.9
	var segs := 160
	var anillos := 9
	var r0 := 520.0
	var r1 := 1700.0
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	for j in anillos:
		var f := float(j) / (anillos - 1)
		var r := lerpf(r0, r1, pow(f, 1.3))
		for i in segs:
			var a := TAU * i / segs
			var dirv := Vector2(cos(a), sin(a))
			var crestas := absf(n.get_noise_2d(dirv.x * 3.0 + f * 2.0, dirv.y * 3.0)) 
			var h := (1.0 - crestas) * (25.0 + 85.0 * f) * smoothstep(0.0, 0.25, f) * (0.6 + 0.4 * n.get_noise_2d(a * 4.0, f * 6.0))
			h = maxf(h, 0.0) - 2.0
			verts.append(Vector3(dirv.x * r, h, dirv.y * r))
			var tono := Color(0.78, 0.5, 0.26).lerp(Color(0.86, 0.6, 0.34), n.get_noise_2d(a * 9.0, f * 3.0) * 0.5 + 0.5)
			cols.append(Color(tono.r, tono.g, tono.b, 0.0))
	var idx := PackedInt32Array()
	for j in anillos - 1:
		for i in segs:
			var a0 := j * segs + i
			var a1 := j * segs + (i + 1) % segs
			var b0 := (j + 1) * segs + i
			var b1 := (j + 1) * segs + (i + 1) % segs
			idx.append_array([a0, b0, a1, a1, b0, b1])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in idx:
		st.set_color(cols[k])
		st.add_vertex(verts[k])
	st.generate_normals()
	fondo = MeshInstance3D.new()
	fondo.mesh = st.commit()
	fondo.material_override = material
	fondo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fondo)


## Banderas cada 100 m a los dos lados de la ruta
func _construir_marcas() -> void:
	pass   # las banderas ahora tienen física y viento: ver Banderas.gd (las crea la carrera)


func poner_mojado(v: float) -> void:
	mojado = v
	if material:
		material.set_shader_parameter("mojado", v)
