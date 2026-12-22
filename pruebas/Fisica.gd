extends Node
## Banco de pruebas de la conducción sobre un suelo inventado: rampa, círculo y frenada, para varios coches
class Suelo extends Terreno:
	var rampa := false
	func altura(x: float, z: float) -> float:
		if not rampa:
			return 0.0
		if z > 100.0 and z < 118.0:
			return (z - 100.0) * 0.28 * smoothstep(100.0, 106.0, z)
		return 0.0
	func muestra(x: float, z: float) -> Vector4:
		return Vector4(altura(x, z), 0.0, 1.0, 0.0)
	func normal(_x: float, _z: float) -> Vector3:
		return Vector3.UP

class Nada extends Tramos:
	func choca_barrera(_a: float, _b: float, _c: float, _d: float) -> bool:
		return false

const SIM := preload("res://scripts/CocheSim.gd")

func _coche(tipo: String, ruedas := "rally") -> CocheSim:
	var g := Datos.coche_nuevo(tipo)
	g["ruedas"] = ruedas
	g["garrafas"] = []
	var s := preload("res://scripts/Malla.gd").new()
	var info := ModeloCoche._cuerpo(s, g, true)
	var c := CocheSim.new()
	c.es_jugador = true
	c.jugador = 0
	c.configurar(g)
	c.st["top_caja"] = 80.0
	c.st["hp"] = 400.0
	var zs := {}
	for p: Vector3 in info["ruedas"]:
		zs[p.z] = true
	var l: Array = zs.keys()
	l.sort()
	l.reverse()
	c.ejes = PackedFloat32Array(l)
	c.batalla = l[0] - l[-1]
	c.en_linea = (info["ruedas"] as Array).size() == 2
	c.semi = maxf(0.0, float(info["largo"]) * 0.5 - 0.9)
	return c

func _ready() -> void:
	var t := Suelo.new()
	t.tramos = Nada.new()
	var dt := 1.0 / 60.0
	for q in [["moto_engranaje", 25.0], ["utilitario", 15.0], ["utilitario", 30.0], ["utilitario", 50.0], ["ocho_ruedas", 30.0], ["autobus", 30.0], ["camion", 20.0]]:
		t.rampa = true
		var c := _coche(q[0])
		c.pos = Vector3(0, 0, 90)
		c.vel = Vector3(0, 0, q[1])
		c.gas = 0.4
		var linea := ""
		var aire := false
		var mx := 0.0
		var botes := 0
		for i in 400:
			c.vel.z = q[1] if c.pos.z < 117.0 else c.vel.z
			var antes := c.en_suelo
			c.paso(dt, t, Vector2.ZERO, 1.0)
			var morro := rad_to_deg(asin(clampf(c.base.z.y, -1, 1)))
			mx = maxf(mx, c.pos.y)
			if antes and not c.en_suelo:
				botes += 1
				if botes == 1:
					linea += " despega %.0f°" % morro
			if not antes and c.en_suelo:
				linea += " cae %.0f° z=%.0f t=%.2f" % [morro + rad_to_deg(-c.resto_cab), c.pos.z, i * dt]
			if not c.en_suelo and i % 12 == 0 and botes == 1:
				linea += " %.0f" % morro
		print("SALTO %s %d m/s: alto=%.1f botes=%d volcado=%s |%s" % [q[0], q[1], mx, botes, c.vueltas_dadas, linea])
	t.rampa = false
	for tipo in ["moto_engranaje", "utilitario", "prototipo", "ocho_ruedas", "autobus"]:
		for v in [8.0, 20.0, 45.0]:
			var c := _coche(tipo)
			c.vel = Vector3(0, 0, v)
			c.giro = -1.0
			c.gas = 0.0
			var y0 := 0.0
			var der := 0.0
			for i in 120:
				var h := Vector2(c.vel.x, c.vel.z)
				h = h.normalized() * v
				c.vel = Vector3(h.x, c.vel.y, h.y)
				c.paso(dt, t, Vector2.ZERO, 1.0)
				der = maxf(der, c.derrape)
			# frenar girando: ¿se va de atrás?
			var c3 := _coche(tipo)
			c3.vel = Vector3(0, 0, v)
			c3.giro = -1.0
			c3.freno = 1.0
			var d3 := 0.0
			for i in 90:
				c3.paso(dt, t, Vector2.ZERO, 1.0)
				d3 = maxf(d3, c3.derrape)
			var c2 := _coche(tipo)
			c2.vel = Vector3(0, 0, v)
			c2.freno = 1.0
			var n := 0
			while c2.vf > 0.3 and n < 900 or n == 0:
				c2.paso(dt, t, Vector2.ZERO, 1.0)
				n += 1
			print("GIRO %s %d m/s: %.0f°/s radio=%.0f m derrape=%.1f (frenando %.1f, gira %.0f°) vuelco=%.2f(%d) | FRENADA %.0f m en %.1f s" % [tipo, v, rad_to_deg(c.yaw_rate), v / maxf(0.01, absf(c.yaw_rate)), der, d3, rad_to_deg(c3.yaw), c.vuelco, c.vueltas_dadas, c2.pos.z, n * dt])
	get_tree().quit()
