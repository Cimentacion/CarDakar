class_name Publico
extends Node3D
## Pancartas raras a los lados de la ruta con los motes de los pilotos (humanos y bots).
## (La gente que hacía fotos está desactivada con CON_GENTE; si se vuelve a activar, se puede atropellar.)
## Las posiciones salen de la semilla de la carrera, así que en el online todos ven lo mismo.

const CON_GENTE := false     # la gente se ha quitado (quedan las pancartas)
const CELDA := 8.0
const RADIO := 1.5
const LEJOS := 230.0
const CAMISETAS := [Color(0.85, 0.15, 0.12), Color(0.15, 0.35, 0.8), Color(0.95, 0.8, 0.15), Color(0.2, 0.6, 0.25),
	Color(0.95, 0.95, 0.92), Color(0.1, 0.1, 0.12), Color(0.9, 0.45, 0.1), Color(0.55, 0.25, 0.6), Color(0.3, 0.75, 0.8)]
const PIELES := [Color(0.96, 0.8, 0.66), Color(0.82, 0.6, 0.42), Color(0.58, 0.38, 0.24), Color(0.38, 0.24, 0.15)]
const LEMAS := ["¡VAMOS %s!", "%s TE QUIERO", "%s PÁGAME LO QUE ME DEBES", "%s PRESIDENTE", "TODOS CON %s",
	"%s ATROPÉLLAME", "%s DEVUÉLVEME LA RADIAL", "%s ERES MI PADRE", "MI SUEGRA CORRE MÁS QUE %s", "%s = LEYENDA",
	"¿HAS VISTO A MI PERRO, %s?", "%s SIN FRENOS", "%s CÁSATE CONMIGO", "%s HUELE A GASOIL", "ÁNIMO %s, QUEDA POCO",
	"%s VUELVE A CASA", "%s, TU MADRE TE ESPERA", "%s DE 0 A 100 EN UN AÑO"]

var terreno: Terreno
var coches: Array = []
var personas: Array = []       # {"pos": Vector3, "rot": float, "viva": bool, "vel": Vector3, "giro": Vector3, "base": Transform3D, "t": float, "suelo": bool, "foto": bool}
var _rejilla := {}
var _mm: MultiMesh
var _mm_flash: MultiMesh
var _sangre_pool: Array = []
var _sangre_i := 0
var _charcos: Array = []
var _charco_i := 0
var _flash_t := 0.0
var _mat_charco: StandardMaterial3D


func construir(ter: Terreno, lista_coches: Array, nombres: Array, semilla: int) -> void:
	terreno = ter
	coches = lista_coches
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla + 4242
	var ruta := terreno.ruta
	var largo := ruta.largo()
	# grupos: uno cada ~110 m alternando lados, y siempre uno por fuera de cada curva
	var grupos: Array = []
	var av := 60.0
	var lado := 1.0
	while av < largo - 20.0:
		grupos.append([av + rng.randf_range(-20.0, 20.0), lado * rng.randf_range(13.0, 19.0)])
		lado = -lado
		av += rng.randf_range(90.0, 130.0)
	for c in ruta.curvas:
		var a: float = c["avance"] - 30.0
		if a > 40.0:
			# por fuera de la curva (donde se sale la gente que va pasada)
			grupos.append([a, (-1.0 if float(c["signo"]) > 0.0 else 1.0) * rng.randf_range(14.0, 20.0)])
	var datos_ins: Array = []
	for g in grupos:
		var ga: float = g[0]
		var gl: float = g[1]
		var rumbo := ruta.rumbo(ga)
		var n := rng.randi_range(3, 7) if CON_GENTE else 0
		for k in n:
			var p := terreno.punto(ga + rng.randf_range(-6.0, 6.0), gl + signf(gl) * rng.randf_range(0.0, 4.0))
			# miran hacia la pista
			var hacia := terreno.punto(ga, 0.0) - p
			var r := atan2(hacia.x, hacia.z) + rng.randf_range(-0.5, 0.5)
			var foto := rng.randf() < 0.6
			var per := {"pos": p, "rot": r, "viva": true, "vel": Vector3.ZERO, "giro": Vector3.ZERO, "t": 0.0, "suelo": false,
				"foto": foto, "fase": rng.randf() * 10.0, "esc": rng.randf_range(0.9, 1.1)}
			personas.append(per)
			datos_ins.append([rng.randi() % CAMISETAS.size(), rng.randi() % PIELES.size()])
		# la pancarta del grupo
		if not nombres.is_empty() and rng.randf() < 0.85:
			var nom: String = nombres[rng.randi() % nombres.size()]
			var lema: String = LEMAS[rng.randi() % LEMAS.size()] % nom.to_upper()
			_pancarta(terreno.punto(ga, gl + signf(gl) * 5.0), rumbo, lema, rng)
	if personas.is_empty():
		return
	# MultiMesh de la gente
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.use_colors = true          # en Compatibility, sin colores por instancia el COLOR del vértice llega a negro
	_mm.mesh = _malla_persona()
	_mm.instance_count = personas.size()
	for i in personas.size():
		var per: Dictionary = personas[i]
		per["base"] = Transform3D(Basis(Vector3.UP, per["rot"]).scaled(Vector3.ONE * float(per["esc"])), per["pos"])
		_mm.set_instance_transform(i, per["base"])
		_mm.set_instance_custom_data(i, Color(float(datos_ins[i][0]), float(datos_ins[i][1]), 0.0, float(per["fase"])))
		_mm.set_instance_color(i, Color.WHITE)
		var celda := Vector2i(int(floor(per["pos"].x / CELDA)), int(floor(per["pos"].z / CELDA)))
		if not _rejilla.has(celda):
			_rejilla[celda] = []
		_rejilla[celda].append(i)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.material_override = _material_persona()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# flashes de las cámaras
	_mm_flash = MultiMesh.new()
	_mm_flash.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.9)
	var mf := StandardMaterial3D.new()
	mf.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mf.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mf.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mf.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mf.albedo_texture = Efectos.tex_suave()
	mf.albedo_color = Color(1.0, 0.97, 0.85)
	q.material = mf
	_mm_flash.mesh = q
	_mm_flash.instance_count = personas.size()
	for i in personas.size():
		_mm_flash.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), personas[i]["pos"]))
	var mif := MultiMeshInstance3D.new()
	mif.multimesh = _mm_flash
	mif.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mif)
	# sangre: chorros reutilizables y charcos en el suelo
	for k in 8:
		var s := Efectos.sangre()
		add_child(s)
		_sangre_pool.append(s)
	_mat_charco = StandardMaterial3D.new()
	_mat_charco.albedo_color = Color(0.45, 0.02, 0.02)
	_mat_charco.roughness = 0.3
	_mat_charco.albedo_texture = Efectos.tex_suave()
	_mat_charco.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


## Una persona de bloques: piernas, camiseta (color por instancia), cabeza, brazos y cámara delante de la cara
func _malla_persona() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pantalon := Color(0.2, 0.22, 0.3)
	var camiseta := Color(1, 0, 1)          # magenta = camiseta (color según la instancia)
	var piel := Color(0, 1, 1)              # cian = piel (tono según la instancia)
	ModeloCoche.bloque(s, Vector3(-0.11, 0.42, 0), Vector3(0.17, 0.84, 0.2), pantalon)
	ModeloCoche.bloque(s, Vector3(0.11, 0.42, 0), Vector3(0.17, 0.84, 0.2), pantalon)
	ModeloCoche.bloque(s, Vector3(0, 1.12, 0), Vector3(0.48, 0.58, 0.26), camiseta)
	ModeloCoche.bloque(s, Vector3(0, 1.6, 0), Vector3(0.26, 0.3, 0.26), piel)
	ModeloCoche.bloque(s, Vector3(0, 1.77, 0), Vector3(0.28, 0.08, 0.28), Color(0.15, 0.1, 0.07))
	# brazos hacia delante sujetando la cámara
	ModeloCoche.bloque(s, Vector3(-0.2, 1.35, 0.18), Vector3(0.1, 0.1, 0.4), camiseta)
	ModeloCoche.bloque(s, Vector3(0.2, 1.35, 0.18), Vector3(0.1, 0.1, 0.4), camiseta)
	ModeloCoche.bloque(s, Vector3(0, 1.52, 0.3), Vector3(0.26, 0.16, 0.12), Color(0.08, 0.08, 0.09))
	ModeloCoche.bloque(s, Vector3(0.04, 1.52, 0.38), Vector3(0.1, 0.1, 0.06), Color(0.3, 0.32, 0.36))
	return s.commit()


func _material_persona() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
varying vec3 tinte;
const vec3 CAM[9] = vec3[9](vec3(0.85, 0.15, 0.12), vec3(0.15, 0.35, 0.80), vec3(0.95, 0.80, 0.15), vec3(0.20, 0.60, 0.25), vec3(0.95, 0.95, 0.92), vec3(0.10, 0.10, 0.12), vec3(0.90, 0.45, 0.10), vec3(0.55, 0.25, 0.60), vec3(0.30, 0.75, 0.80));
const vec3 PIEL[4] = vec3[4](vec3(0.96, 0.80, 0.66), vec3(0.82, 0.60, 0.42), vec3(0.58, 0.38, 0.24), vec3(0.38, 0.24, 0.15));
// índices fijos: indexar arrays con una variable falla en algunas gráficas de móvil
vec3 cam(float f) {
	int i = int(f + 0.5);
	if (i <= 0) return CAM[0]; if (i == 1) return CAM[1]; if (i == 2) return CAM[2]; if (i == 3) return CAM[3];
	if (i == 4) return CAM[4]; if (i == 5) return CAM[5]; if (i == 6) return CAM[6]; if (i == 7) return CAM[7];
	return CAM[8];
}
vec3 piel_de(float f) {
	int i = int(f + 0.5);
	if (i <= 0) return PIEL[0]; if (i == 1) return PIEL[1]; if (i == 2) return PIEL[2];
	return PIEL[3];
}
void vertex() {
	vec3 piel = piel_de(INSTANCE_CUSTOM.g);
	vec3 camisa = cam(INSTANCE_CUSTOM.r);
	vec3 c = COLOR.rgb;
	float m = max(c.r, max(c.g, c.b));
	if (c.g < 0.15 * m && c.r > 0.5 * m && c.b > 0.5 * m) {
		tinte = camisa * m;
	} else if (c.r < 0.15 * m && c.g > 0.5 * m && c.b > 0.5 * m) {
		tinte = piel * m;
	} else {
		tinte = c;
	}
	// balanceo de animado (los caídos tienen fase negativa y no se mueven)
	float fase = INSTANCE_CUSTOM.a;
	if (fase >= 0.0) {
		float t = TIME * 3.0 + fase;
		VERTEX.x += sin(t) * 0.04 * VERTEX.y;
		VERTEX.y += max(0.0, sin(t * 1.7)) * 0.04;
	}
}
void fragment() {
	ALBEDO = tinte;
	EMISSION = tinte * 0.22;
}
"""
	var m := ShaderMaterial.new()
	m.shader = Datos.cache_shader(sh)
	return m


func _pancarta(p: Vector3, rumbo: float, texto: String, rng: RandomNumberGenerator) -> void:
	var raiz := Node3D.new()
	raiz.position = p
	raiz.rotation.y = rumbo
	add_child(raiz)
	var ancho := clampf(texto.length() * 0.28, 2.6, 7.5)
	var mat_tela := StandardMaterial3D.new()
	mat_tela.albedo_color = [Color(0.95, 0.93, 0.86), Color(0.95, 0.85, 0.2), Color(0.85, 0.2, 0.15), Color(0.2, 0.4, 0.85), Color(0.25, 0.65, 0.3)][rng.randi() % 5]
	var tela := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(ancho, 0.9, 0.04)
	bm.material = mat_tela
	tela.mesh = bm
	tela.position = Vector3(0, 2.0, 0)
	tela.rotation.z = rng.randf_range(-0.06, 0.06)
	tela.visibility_range_end = LEJOS
	raiz.add_child(tela)
	var mat_palo := StandardMaterial3D.new()
	mat_palo.albedo_color = Color(0.45, 0.32, 0.2)
	for sx in [-1.0, 1.0]:
		var palo := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.07, 2.5, 0.07)
		cm.material = mat_palo
		palo.mesh = cm
		palo.position = Vector3(sx * ancho * 0.5, 1.25, 0)
		palo.visibility_range_end = LEJOS
		raiz.add_child(palo)
	var claro := mat_tela.albedo_color.get_luminance() > 0.5
	for cara in [1.0, -1.0]:
		var et := Label3D.new()
		et.text = texto
		et.font_size = 64
		et.pixel_size = 0.0105
		et.outline_size = 0
		et.modulate = Color(0.08, 0.06, 0.05) if claro else Color(1, 1, 0.95)
		et.position = Vector3(0, 2.0, 0.03 * cara)
		et.rotation.y = 0.0 if cara > 0.0 else PI
		et.width = ancho / et.pixel_size
		et.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		et.double_sided = false
		et.visibility_range_end = LEJOS * 0.7
		raiz.add_child(et)


# ------------------------------------------------------------------ cada fotograma

func _process(dt: float) -> void:
	if _mm == null:
		return
	# atropellos
	for c in coches:
		var cc: CocheSim = c
		var v := Vector2(cc.vel.x, cc.vel.z).length()
		if v < 3.0:
			continue
		var cx := int(floor(cc.pos.x / CELDA))
		var cz := int(floor(cc.pos.z / CELDA))
		for ox in range(-1, 2):
			for oz in range(-1, 2):
				var lista = _rejilla.get(Vector2i(cx + ox, cz + oz))
				if lista == null:
					continue
				for i in lista:
					var per: Dictionary = personas[i]
					if not per["viva"]:
						continue
					var d: Vector3 = per["pos"] - cc.pos
					if d.x * d.x + d.z * d.z < RADIO * RADIO and absf(d.y) < 2.0:
						_atropello(i, cc)
	# los que vuelan
	for i in personas.size():
		var per: Dictionary = personas[i]
		if per["viva"] or per["suelo"]:
			continue
		per["t"] = float(per["t"]) + dt
		var vel: Vector3 = per["vel"]
		vel.y -= 14.0 * dt
		per["vel"] = vel
		per["pos"] = (per["pos"] as Vector3) + vel * dt
		var giro: Vector3 = per["giro"]
		var b: Basis = (per["base"] as Transform3D).basis
		b = b.rotated(Vector3.RIGHT, giro.x * dt).rotated(Vector3.UP, giro.y * dt).rotated(Vector3.FORWARD, giro.z * dt)
		var p: Vector3 = per["pos"]
		var suelo := terreno.altura(p.x, p.z, p.y)
		if p.y <= suelo and float(per["t"]) > 0.15:
			# cae tumbado y deja un charco
			p.y = suelo + 0.12
			per["pos"] = p
			per["suelo"] = true
			b = Basis(Vector3.UP, float(per["rot"])).rotated(Vector3.UP, 0.0) * Basis(Vector3.RIGHT, -PI * 0.5)
			_charco(p)
		per["base"] = Transform3D(b, p)
		_mm.set_instance_transform(i, per["base"])
	# flashes al azar (solo los vivos con cámara)
	_flash_t -= dt
	if _flash_t <= 0.0:
		_flash_t = 0.07
		for i in personas.size():
			var per: Dictionary = personas[i]
			var ver: bool = per["viva"] and per["foto"] and randf() < 0.05
			var bt: Transform3D = per["base"]
			var pos_f := bt * Vector3(0.04, 1.52, 0.45)
			_mm_flash.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * (randf_range(0.8, 1.4) if ver else 0.0)), pos_f))


func _atropello(i: int, c: CocheSim) -> void:
	var per: Dictionary = personas[i]
	if OS.get_environment("PYC_ATROPELLO") != "":   # TODO-TESTEO
		print("ATROPELLO ", i, " por ", c.nombre, " a ", int(c.kmh()), " km/h")
		for dly in [0.25, 0.9, 2.5]:
			get_tree().create_timer(dly).timeout.connect(func():
				get_viewport().get_texture().get_image().save_png("/tmp/k3/atropello_%d_%d.png" % [i, int(dly * 100)]))
	per["viva"] = false
	per["t"] = 0.0
	var v := c.vel
	per["vel"] = Vector3(v.x * 1.1, 0.0, v.z * 1.1) + Vector3(randf_range(-2, 2), randf_range(5.0, 9.0) + v.length() * 0.15, randf_range(-2, 2))
	per["giro"] = Vector3(randf_range(-12, 12), randf_range(-8, 8), randf_range(-12, 12))
	var cd := _mm.get_instance_custom_data(i)
	_mm.set_instance_custom_data(i, Color(cd.r, cd.g, cd.b, -1.0))
	# chorro de sangre
	var s: GPUParticles3D = _sangre_pool[_sangre_i % _sangre_pool.size()]
	_sangre_i += 1
	s.global_position = (per["pos"] as Vector3) + Vector3(0, 1.0, 0)
	s.restart()
	s.emitting = true
	c.vel *= 0.96
	c.golpe = maxf(c.golpe, 0.3)
	if c.jugador >= 0:
		c.avisar("¡ATROPELLO!", 1.0)


func _charco(p: Vector3) -> void:
	var m: MeshInstance3D
	if _charcos.size() < 60:
		m = MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(1.0, 1.0)
		pm.material = _mat_charco
		m.mesh = pm
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_charcos.append(m)
	else:
		m = _charcos[_charco_i % _charcos.size()]
	_charco_i += 1
	var n := terreno.normal(p.x, p.z, p.y)
	var x := n.cross(Vector3.FORWARD).normalized()
	m.global_transform = Transform3D(Basis(x, n, x.cross(n)).scaled(Vector3(randf_range(1.6, 2.6), 1.0, randf_range(1.6, 2.6))), Vector3(p.x, terreno.altura(p.x, p.z, p.y) + 0.04, p.z))
