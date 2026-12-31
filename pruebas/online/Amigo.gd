extends Node
## Prueba de amigos y buscador: PYC_YO=letra PYC_EL=letra[,letra] PYC_PUB=1 (sala a la vista) PYC_BUSCA=1 PYC_SEG=segundos
const Am := preload("res://scripts/Amigos.gd")
var am: Node
var t := 0.0
var ant := ""


func _ready() -> void:
	Red.servidor = OS.get_environment("PYC_SENAL") if OS.get_environment("PYC_SENAL") != "" else Red.SERVIDOR
	var yo := OS.get_environment("PYC_YO")
	am = Am.new()
	add_child(am)
	am.cod = yo.repeat(4) + "PRUE"
	am.nombre = "Tio " + yo
	am.amigos = []
	am.pedidas = []
	for x in OS.get_environment("PYC_EL").split(",", false):
		var p := [x, yo]
		p.sort()
		am.amigos.append({"cod": x.repeat(4) + "PRUE", "nom": x, "clave": "clave%s%s123" % p, "ok": true})
	if OS.get_environment("PYC_PIDE") != "":
		print("pido: ", am.pedir(OS.get_environment("PYC_PIDE").repeat(4) + "PRUE"))
	var sala := (yo + "SAL").left(4)
	am.yo = func(): return {"sala": sala if OS.get_environment("PYC_PUB") != "" else "", "n": 1, "max": 6, "nom": am.nombre, "est": "esperando", "v": 1}
	am.aviso.connect(func(x): print("%.1f AVISO %s" % [t, x]))
	am.invitado.connect(func(n, s): print("%.1f INVITA %s a %s" % [t, n, s]))
	am.empezar()
	if OS.get_environment("PYC_BUSCA") != "":
		am.buscar(true)


func _process(dt: float) -> void:
	t += dt
	if OS.get_environment("PYC_PUB") != "" and t > 1.0 and not am.es_publica():
		am.publicar(true)
	if OS.get_environment("PYC_ACEPTA") != "" and not am.pedidas.is_empty():
		am.aceptar(am.pedidas[0]["cod"])
	if t > 14.0 and t - dt <= 14.0 and OS.get_environment("PYC_INV") != "":
		am.invitar(OS.get_environment("PYC_INV").repeat(4) + "PRUE", "QWER")
	var s := "sin_red=%s amigos=%s salas=%s tubos=%d/%d/%d ws=%d %d" % [am.sin_red(), am.lista().map(func(a): return "%s:%s:%s" % [a["nom"], "SI" if a["on"] else "no", a["info"].get("sala", "")]), am.salas.keys(), am._guardia._tubos.size(), am._busca._tubos.size(), am._hueco._tubos.size(), am._guardia.ws.get_ready_state(), am._guardia.ws.get_close_code()]
	if s != ant:
		ant = s
		print("%.1f %s" % [t, s])
	if t > float(OS.get_environment("PYC_SEG")):
		get_tree().quit()
