extends Node
## Lee todos los dispositivos por separado: 2 juegos de teclado, 4 mandos y pantalla táctil.
## "bot" es un dispositivo de pruebas que conduce solo (TODO-TESTEO).

const DISPOSITIVOS := ["teclado1", "teclado2", "mando0", "mando1", "mando2", "mando3", "tactil"]
const NOMBRES := {"teclado1": "Teclado WASD", "teclado2": "Teclado flechas", "mando0": "Mando 1",
	"mando1": "Mando 2", "mando2": "Mando 3", "mando3": "Mando 4", "tactil": "Táctil", "bot": "Bot"}

var estado := {}
var previo := {}
var tactil := {}


func _ready() -> void:
	process_priority = -100
	process_mode = Node.PROCESS_MODE_ALWAYS
	tactil = vacio()
	for d in DISPOSITIVOS:
		estado[d] = vacio()
		previo[d] = vacio()


func vacio() -> Dictionary:
	return {"gas": 0.0, "freno": 0.0, "giro": 0.0, "aceptar": false, "atras": false,
		"arriba": false, "abajo": false, "izq": false, "der": false, "motor": false, "repostar": false, "arma": false, "vista": false, "ruedas": false, "nitro": false, "gancho": false, "cacharro": false, "para": false}


func _process(_dt: float) -> void:
	for d in DISPOSITIVOS:
		previo[d] = estado[d]
		estado[d] = _leer(d)


func _k(k: Key) -> bool:
	return Input.is_physical_key_pressed(k)


func _leer(dev: String) -> Dictionary:
	var e := vacio()
	match dev:
		"teclado1":
			e["gas"] = 1.0 if _k(KEY_W) else 0.0
			e["freno"] = 1.0 if _k(KEY_S) else 0.0
			e["giro"] = float(_k(KEY_D)) - float(_k(KEY_A))
			e["aceptar"] = _k(KEY_SPACE) or _k(KEY_E)
			e["atras"] = _k(KEY_Q)
			e["arriba"] = _k(KEY_W)
			e["abajo"] = _k(KEY_S)
			e["izq"] = _k(KEY_A)
			e["der"] = _k(KEY_D)
			e["motor"] = _k(KEY_F)
			e["repostar"] = _k(KEY_R)
			e["arma"] = _k(KEY_G)
			e["ruedas"] = _k(KEY_C)
			e["nitro"] = _k(KEY_N)
			e["gancho"] = _k(KEY_H)
			e["cacharro"] = _k(KEY_V)
			e["para"] = _k(KEY_X) or _k(KEY_B)
			e["vista"] = _k(KEY_T)
		"teclado2":
			e["gas"] = 1.0 if _k(KEY_UP) else 0.0
			e["freno"] = 1.0 if _k(KEY_DOWN) else 0.0
			e["giro"] = float(_k(KEY_RIGHT)) - float(_k(KEY_LEFT))
			e["aceptar"] = _k(KEY_ENTER) or _k(KEY_KP_ENTER)
			e["atras"] = _k(KEY_BACKSPACE)
			e["arriba"] = _k(KEY_UP)
			e["abajo"] = _k(KEY_DOWN)
			e["izq"] = _k(KEY_LEFT)
			e["der"] = _k(KEY_RIGHT)
			e["motor"] = _k(KEY_CTRL)
			e["repostar"] = _k(KEY_SHIFT)
			e["arma"] = _k(KEY_PAGEUP) or _k(KEY_KP_0)
			e["ruedas"] = _k(KEY_PAGEDOWN) or _k(KEY_KP_PERIOD)
			e["nitro"] = _k(KEY_END) or _k(KEY_KP_1)
			e["gancho"] = _k(KEY_HOME) or _k(KEY_KP_2)
			e["cacharro"] = _k(KEY_DELETE) or _k(KEY_KP_3)
			e["para"] = _k(KEY_INSERT) or _k(KEY_KP_5)
			e["vista"] = _k(KEY_KP_4) or _k(KEY_KP_DIVIDE)
		"tactil":
			e = tactil.duplicate()
		_:
			var id := int(dev.substr(5))
			if not Input.get_connected_joypads().has(id):
				return e
			var ax := Input.get_joy_axis(id, JOY_AXIS_LEFT_X)
			if absf(ax) < 0.15:
				ax = 0.0
			var ay := Input.get_joy_axis(id, JOY_AXIS_LEFT_Y)
			var rt := Input.get_joy_axis(id, JOY_AXIS_TRIGGER_RIGHT)
			var lt := Input.get_joy_axis(id, JOY_AXIS_TRIGGER_LEFT)
			var a := Input.is_joy_button_pressed(id, JOY_BUTTON_A)
			var b := Input.is_joy_button_pressed(id, JOY_BUTTON_B)
			var x := Input.is_joy_button_pressed(id, JOY_BUTTON_X)
			var izq := Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_LEFT)
			var der := Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_RIGHT)
			e["gas"] = maxf(maxf(rt, 0.0), 1.0 if a else 0.0)
			e["freno"] = maxf(maxf(lt, 0.0), 1.0 if x else 0.0)
			e["giro"] = clampf(ax + float(der) - float(izq), -1.0, 1.0)
			e["aceptar"] = a or Input.is_joy_button_pressed(id, JOY_BUTTON_START)
			e["atras"] = b
			e["arriba"] = Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_UP) or ay < -0.6
			e["abajo"] = Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_DOWN) or ay > 0.6
			e["izq"] = izq or ax < -0.6
			e["der"] = der or ax > 0.6
			e["motor"] = Input.is_joy_button_pressed(id, JOY_BUTTON_Y)
			e["repostar"] = Input.is_joy_button_pressed(id, JOY_BUTTON_LEFT_SHOULDER)
			e["arma"] = Input.is_joy_button_pressed(id, JOY_BUTTON_RIGHT_SHOULDER)
			e["ruedas"] = Input.is_joy_button_pressed(id, JOY_BUTTON_BACK)
			e["nitro"] = b
			e["cacharro"] = Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_UP) or Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_DOWN)
			e["gancho"] = Input.is_joy_button_pressed(id, JOY_BUTTON_LEFT_STICK)
			e["para"] = Input.is_joy_button_pressed(id, JOY_BUTTON_RIGHT_STICK)
			e["vista"] = Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_DOWN)
	return e


## "todos" = cualquier dispositivo (online: un solo jugador por aparato)
func valor(dev: String, k: String) -> float:
	if dev == "todos":
		var v := 0.0
		for d in DISPOSITIVOS:
			var x := float(estado[d][k])
			if absf(x) > absf(v):
				v = x
		return v
	if not estado.has(dev):
		return 0.0
	return float(estado[dev][k])


func pulsado(dev: String, k: String) -> bool:
	if dev == "todos":
		for d in DISPOSITIVOS:
			if bool(estado[d][k]) and not bool(previo[d][k]):
				return true
		return false
	if not estado.has(dev):
		return false
	return bool(estado[dev][k]) and not bool(previo[dev][k])
