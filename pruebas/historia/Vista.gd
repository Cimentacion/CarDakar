extends Node3D
## Fotos del mundo de la historia. VI="k:x:z:rumbo:cabeceo:alto; s:k:sitio:dist:giro:alto[:cabeceo] ; d:k:sitio:x:z:giro (dentro)"  SALE=carpeta
const Mu := preload("res://scripts/HiMundo.gd")
const Mo2 := preload("res://scripts/HiModelos.gd")
const Tipo := preload("res://scripts/HiTipo.gd")
class Falsa extends Node3D:
	var coches: Array = []
	var jugadores_coches: Array = []
	var clima
	var _focos_cam: Array = []

func _ready() -> void:
	var te := Terreno.new()
	var mu := Mu.new()
	te.tumba = mu
	add_child(te)
	te.dir = Vector3(0, 0, 1)
	te.lado = Vector3(1, 0, 0)
	te.ruta.recta(400.0)
	te.add_child(mu)
	await mu.montar(OS.get_environment("BAJA") != "")
	mu.lee_plan()
	var cl := Clima.new()
	add_child(cl)
	cl.configurar(Clima.Tipo.DAKAR, 1, te, false)
	var cam := Camera3D.new()
	cam.far = 4600.0
	cam.near = 0.08
	cam.fov = 72.0
	add_child(cam)
	mu.quien = func(): return cam.position
	var sale := OS.get_environment("SALE")
	if OS.get_environment("LODN") != "":
		get_viewport().mesh_lod_threshold = float(OS.get_environment("LODN"))
	var i := 0
	var tmp: Array = []
	for v in OS.get_environment("VI").split(";", false):
		var q := v.strip_edges().split(":")
		for n in tmp:
			n.queue_free()
		tmp.clear()
		var k := int(q[0]) if not q[0] in ["s", "d", "c", "g", "e"] else int(q[1])
		mu.muda(k)
		while true:
			mu.atiende([Vector3(0, 0, 2048)])
			if mu.sec.has(k) and mu._paso_cola.is_empty() and mu.pide.is_empty():
				break
			await get_tree().process_frame
		if q[0] == "s":
			var si: Dictionary = mu.sec[k]["sitios"][int(q[2])]
			var g := float(si["giro"]) + deg_to_rad(float(q[4]))
			var o: Vector3 = si["p"] + Vector3(sin(g), 0, cos(g)) * float(q[3])
			o.y = maxf(mu.altura(o.x, o.z), si["p"].y) + float(q[5])
			cam.position = o
			var m: Vector3 = si["p"] + Vector3(0, 2.2, 0) - o
			cam.rotation = Vector3(atan2(m.y, Vector2(m.x, m.z).length()), atan2(-m.x, -m.z), 0)
		elif q[0] == "d":
			var si: Dictionary = mu.sec[k]["sitios"][int(q[2])]
			var o: Vector3 = mu.de_sitio(si, Vector3(float(q[3]), 0.0, float(q[4])))
			o.y = mu.piso(Vector3(o.x, si["p"].y + 0.3, o.z)) + 1.66 + (float(q[6]) if q.size() > 6 else 0.0)
			cam.position = o
			cam.rotation = Vector3(-0.08, float(si["giro"]) + deg_to_rad(float(q[5])) + PI, 0)
		elif q[0] == "e":          # e:k:sitio:coche,x,z,giro;tio…: escena con coche y gente en un sitio; cámara x,y,z → mira x,y,z
			var si: Dictionary = mu.sec[k]["sitios"][int(q[2])]
			for w in q[3].split("|", false):
				var a := w.split(",")
				var o: Vector3 = mu.de_sitio(si, Vector3(float(a[1]), 0, float(a[2])))
				o.y = mu.piso(Vector3(o.x, si["p"].y + 0.4, o.z))
				var gi := float(si["giro"]) + deg_to_rad(float(a[3]))
				if a[0] in ["anda", "empuja", "carga", "ataca", "apunta", "aire", "cae"]:
					var g := Tipo.new()
					add_child(g)
					tmp.append(g)
					g.montar(mu._m_suelto, mu._m_suelto_v, (int(a[4]) if a[4].is_valid_int() else a[4]) if a.size() > 4 else 0)
					for m in g.get_meta("mats"):
						mu._todos.append(m)
					mu._luz_k = -1.0
					if a.size() > 4 and not a[4].is_valid_int():
						g.empuna({"bandido": "tubo", "tirador": "rifle"}[a[4]], mu._m_suelto)
						g.golpe = float(a[6]) if a.size() > 6 else 0.0
					g.position = o
					g.rotation.y = gi
					g.modo = a[0]
					g.vel = float(a[5]) if a.size() > 5 else 0.0
					for _i in 46:
						g.postura(0.03)
					if a.size() > 6 and a[4].is_valid_int():
						var cs: Node3D = preload("res://scripts/HiCosas.gd").nodo(a[6].replace("+", ":"))
						g.add_child(cs)
						cs.position = Vector3(0, 0.88, 0.42)
				else:
					var cfg := Datos.coche_nuevo(a[0])
					cfg["garrafas"] = []
					if a.size() > 5:
						cfg["c1"] = a[4]
						cfg["c2"] = a[5]
					var n := ModeloCoche.construir(cfg)
					add_child(n)
					tmp.append(n)
					n.transform = Transform3D(Basis(Vector3.UP, gi), o)
			var c0 := q[4].split(",")
			var c1 := q[5].split(",")
			var o0: Vector3 = mu.de_sitio(si, Vector3(float(c0[0]), 0, float(c0[2]))) + Vector3(0, float(c0[1]), 0)
			var o1: Vector3 = mu.de_sitio(si, Vector3(float(c1[0]), 0, float(c1[2]))) + Vector3(0, float(c1[1]), 0)
			cam.look_at_from_position(o0, o1)
			cam.fov = 58.0
		elif q[0] == "g":          # g:k:modo:vel:giro
			var ca: Array = mu.camino(k, 0, 300.0)
			for u in 3:
				var g := Tipo.new()
				add_child(g)
				tmp.append(g)
				g.montar(mu._m_suelto, mu._m_suelto_v, u)
				g.position = ca[0] + Vector3(u * 1.1 - 1.1, 0, 0)
				g.rotation.y = deg_to_rad(float(q[4]))
				g.modo = q[2].split(",")[u % q[2].split(",").size()]
				g.vel = float(q[3])
				for _i in 40 + u * 5:
					g.postura(0.03)
			cam.position = ca[0] + Vector3(0, 1.35, -3.0)
			cam.rotation = Vector3(-0.10, PI, 0)
		else:
			cam.position = Vector3(float(q[1]), mu.altura(float(q[1]), float(q[2])) + float(q[5]), float(q[2]))
			cam.rotation = Vector3(deg_to_rad(float(q[4])), deg_to_rad(float(q[3])) + PI, 0)
		for _f in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [sale, i])
		print("VISTA %d draws=%d prims=%d fps %s" % [i, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), v])
		if OS.get_environment("DESGLOSE") != "":
			for u in [0.0, 1.0, 4.0, 20.0]:
				get_viewport().mesh_lod_threshold = u
				for _f in 3:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				print("VISTA LOD ", u, " ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " viewport ", get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
			get_viewport().mesh_lod_threshold = 1.0
			var me: Mesh = mu.sec[4]["sitios"][1]["mo"]["mallas"][120]
			print("VISTA LODS ", (RenderingServer.mesh_get_surface(me.get_rid(), 0).get("lods", []) as Array).map(func(x): return [x["edge_length"], x["index_data"].size()]), " ", me.surface_get_array_index_len(0))
			var gr := {"suelo": [], "casas": [], "pecios": [], "cosas": [], "resto": []}
			for n in mu.sec[k]["nodo"].get_children() + (mu.sec[k - 1]["nodo"].get_children() if mu.sec.has(k - 1) else []) + (mu.sec[k + 1]["nodo"].get_children() if mu.sec.has(k + 1) else []):
				var q2 := "resto"
				if n is MultiMeshInstance3D:
					q2 = "pecios" if n.material_override == mu._m_pecio else "cosas"
				elif n is MeshInstance3D:
					q2 = "casas" if n.get_surface_override_material(0) == mu._m_casa else "suelo"
				gr[q2].append(n)
			var ant := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
			var antd := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			for g: String in gr:
				for n in gr[g]:
					n.visible = false
				for _f in 3:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var a := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
				var b := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
				print("VISTA   ", g, " ", ant - a, " en ", antd - b)
				ant = a
				antd = b
			for g: String in gr:
				for n in gr[g]:
					n.visible = true
		i += 1
	get_tree().quit()
