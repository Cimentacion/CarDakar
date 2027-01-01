extends Node
## Catálogo de piezas, progreso, chatarrería y los 96 rivales. Se guarda en user://partida.json
##
## El coche ("cfg") es modular, estilo Racing Lagoon:
##   carrocería + bloque de motor con N slots (turbos, inyectores, admisión...) + piezas por niveles
##   + juego de ruedas (se gastan) + garrafas + piezas quitadas (desguace) + arma.
## Todo pesa, y el peso afecta a la aceleración, al consumo y al viento.

const VERSION_GUARDADO := 4
const RUTA := "user://partida.json"
const DINERO_INICIAL := 80
const N_RIVALES := 96
const MAX_GARRAFAS := 4
const MAX_REPUESTOS := 4
const COLORES := [Color(0.82, 0.24, 0.14), Color(0.18, 0.42, 0.82), Color(0.93, 0.72, 0.12), Color(0.28, 0.66, 0.28),
	Color(0.60, 0.32, 0.80), Color(0.10, 0.68, 0.72)]
const PALETA := ["c83a24", "e8e2d0", "1f4fa8", "f0b818", "2f8f3a", "111215", "8a1c1c", "d86a1a",
	"6a3fa0", "1aa0a8", "b0b4b8", "f06aa0", "5a4630", "9acd32", "283c64", "ffffff"]
const PATRONES := ["Liso", "Degradado", "Franjas", "Dos tonos", "Rayo", "Cuadros", "Llamas", "Desierto"]

## Velocidad máxima (km/h) que permite cada nivel de la caja de cambios
const VEL_CAJA := [15.0, 18.0, 26.0, 38.0, 55.0, 80.0, 115.0, 160.0, 220.0, 300.0, 400.0, 500.0]
## Litros del depósito por nivel
const CAPACIDAD := [6.0, 9.0, 13.0, 18.0, 25.0, 35.0, 48.0, 65.0, 85.0, 110.0, 140.0]

# ------------------------------------------------------------------ catálogo

const CARROCERIAS := [
	{"id": "utilitario", "nombre": "Utilitario de los 80", "precio": 0, "peso": 780, "cda": 0.75, "estab": 0.0,
		"arena": 1.0, "viento": 1.0, "desc": "Pequeño, ligero y oxidado. Lo que hay."},
	{"id": "ranchera", "nombre": "Ranchera familiar", "precio": 0, "peso": 840, "cda": 0.8, "estab": 0.3,
		"arena": 1.0, "viento": 0.95, "desc": "Larga y estable. Cabe la suegra."},
	{"id": "cajon", "nombre": "Cuatro latas", "precio": 0, "peso": 700, "cda": 0.85, "estab": -0.3,
		"arena": 0.95, "viento": 1.15, "desc": "Una caja con ruedas. Ligerísimo, pero el viento lo mueve."},
	{"id": "todoterreno", "nombre": "Todoterreno viejo", "precio": 400, "peso": 1250, "cda": 1.05, "estab": 0.6,
		"arena": 0.8, "viento": 0.75, "desc": "Alto y pesado, pero no se atasca casi nunca."},
	{"id": "buggy", "nombre": "Buggy tubular", "precio": 900, "peso": 520, "cda": 0.85, "estab": -0.4,
		"arena": 0.8, "viento": 1.4, "desc": "Solo tubos. Ligerísimo y ágil, vuela con nada."},
	{"id": "pickup", "nombre": "Pick-up americana", "precio": 1200, "peso": 1400, "cda": 1.0, "estab": 0.5,
		"arena": 0.85, "viento": 0.7, "desc": "Grande y bruta. Aguanta motores enormes."},
	{"id": "prototipo", "nombre": "Prototipo de Dakar", "precio": 4000, "peso": 950, "cda": 0.55, "estab": 1.2,
		"arena": 0.75, "viento": 0.8, "desc": "Bajo, aerodinámico y estable. Para correr de verdad."},
	{"id": "camion", "nombre": "Camión de asistencia", "precio": 6000, "peso": 3200, "cda": 2.2, "estab": 2.2,
		"arena": 0.7, "viento": 0.35, "desc": "Un muro. Ni el viento ni los remolinos lo mueven."},
	{"id": "barchetta", "nombre": "Barchetta italiana", "precio": 1500, "peso": 650, "cda": 0.46, "estab": -0.1,
		"arena": 1.25, "viento": 1.2, "raro": true, "desc": "Rarísima. Cortaviento perfecto, odia la arena."},
	{"id": "berlina31", "nombre": "Berlina clásica de 1931", "precio": 2600, "peso": 1150, "cda": 0.95, "estab": 0.7,
		"arena": 0.7, "viento": 0.85, "agarre_x": 1.5, "consumo_x": 0.45, "raro": true,
		"desc": "Estribos, baúl y un repuesto en cada aleta. Agarra como ninguna y gasta menos de la mitad. Con sus ruedas de radios, un señor coche."},
	{"id": "furgo", "nombre": "Furgoneta de reparto", "precio": 300, "peso": 1500, "cda": 1.2, "estab": 0.1,
		"arena": 1.0, "viento": 0.9, "raro": true, "desc": "Con el logo de una mercería. Pesa, pero aguanta lo que le eches."},
	{"id": "funebre", "nombre": "Coche fúnebre", "precio": 700, "peso": 1600, "cda": 0.7, "estab": 0.8,
		"arena": 0.95, "viento": 0.8, "raro": true, "desc": "Larguísimo y estable. En los saltos se le puede caer el ataúd por detrás… y pesa menos sin él."},
	{"id": "ocho_ruedas", "nombre": "Blindado 8x8 de rally", "precio": 7500, "peso": 1700, "cda": 0.62, "estab": 1.8,
		"arena": 0.7, "viento": 0.55, "agarre_x": 1.15,
		"desc": "Ocho ruedas: +15 % de agarre en todo, bajo y aerodinámico. Peso medio para lo grande que es: corre mucho."},
	{"id": "cisterna", "nombre": "Camión cisterna", "precio": 9000, "peso": 3600, "cda": 1.05, "estab": 1.4, "arena": 1.05, "viento": 1.1,
		"dep_l": 3000.0, "desc": "Cabeza tractora con cisterna de 3000 litros de combustible. Lleno pesa más de 5 toneladas."},
	{"id": "autobus", "nombre": "Autobús de línea", "precio": 6500, "peso": 5200, "cda": 1.35, "estab": 1.3, "arena": 1.25, "viento": 1.4,
		"desc": "Un autobús urbano de 12 metros. Enorme, pesado y con el viento en contra; pero empuja a cualquiera."},
	{"id": "tanque_ligero", "nombre": "Tanque ligero", "precio": 12000, "peso": 2600, "cda": 0.9, "estab": 2.2, "arena": 0.6, "viento": 0.4,
		"orugas_propias": true, "agarre_x": 1.25, "top_x": 0.75, "hp_x": 1.0, "umbral_k": 1.2,
		"desc": "Tanque de reconocimiento con sus orugas: no gasta ruedas, agarre +25 % y punta -25 %."},
	{"id": "tanque_medio", "nombre": "Tanque medio", "precio": 20000, "peso": 5200, "cda": 1.0, "estab": 2.6, "arena": 0.55, "viento": 0.3,
		"orugas_propias": true, "agarre_x": 1.35, "top_x": 0.62, "hp_x": 1.35, "umbral_k": 1.35,
		"desc": "Tanque de batalla: +35 % de fuerza, agarre +35 %, pesa 5 toneladas y la punta baja un 38 %."},
	{"id": "tanque_pesado", "nombre": "Tanque pesado", "precio": 32000, "peso": 9000, "cda": 1.15, "estab": 3.0, "arena": 0.5, "viento": 0.2,
		"orugas_propias": true, "agarre_x": 1.45, "top_x": 0.5, "hp_x": 1.8, "umbral_k": 1.5,
		"desc": "Un monstruo de 9 toneladas: +80 % de fuerza, no vuelca casi nunca y arrolla todo. La punta, a la mitad."},
	{"id": "moto_engranaje", "nombre": "Chasis de moto alta", "precio": 3500, "peso": 380, "cda": 0.45, "estab": 0.35, "arena": 0.85, "viento": 1.2,
		"dos_ruedas": true, "pend_k": 0.55, "umbral_k": 0.55,
		"desc": "Dos ruedas enormes y la cabina arriba del todo. Se cae bastante más que un coche, pero sube cuestas como nadie. Las ruedas engranaje se compran aparte."},
	{"id": "avispon", "nombre": "Moto Avispón 3000", "precio": 14000, "peso": 260, "cda": 0.3, "estab": 1.2, "arena": 0.7, "viento": 0.8, "raro": true,
		"hp_x": 1.25, "top_x": 1.1, "umbral_k": 0.8, "estela": true,
		"desc": "Una moto del futuro con aguijón: larga, bajísima y con dos turbinas. A partir de 25 km/h deja detrás una estela de luz de tu color: al que la cruza le da un calambre y pierde media velocidad."},
	{"id": "transformer", "nombre": "Robot gigante que camina (10 m)", "precio": 60000, "peso": 14000, "cda": 2.0, "estab": 2.5, "arena": 0.5, "viento": 0.2,
		"camina": true, "sin_eje": true, "dep_l": 315.0, "hp_x": 3.2, "top_x": 0.3, "consumo_x": 1.0, "umbral_k": 1.6, "patada": true,
		"desc": "Un robot de 10 metros hecho de camiones que va andando paso a paso y aparta los coches a patadas. No gasta ruedas ni se atasca, y si le pones un remolque se lo echa a la espalda. Lento y tragón."},
	{"id": "cernicalo", "nombre": "Robot volador Cernícalo (9 m)", "precio": 70000, "peso": 6000, "cda": 0.75, "estab": 3.0, "arena": 0.1, "viento": 0.5, "raro": true,
		"camina": true, "sin_eje": true, "vuela": 3.0, "dep_l": 265.0, "hp_x": 2.4, "top_x": 0.95, "consumo_x": 1.25, "umbral_k": 2.0, "pend_k": 0.0,
		"desc": "Un robot con cabeza de halcón y seis cohetes en las alas. Va siempre por el aire: las dunas, la arena blanda y el barro le dan igual. Se bebe el depósito. Si lo cosen a tiros revienta… y de dentro sale quien lo llevaba."},
	# no se vende: es lo que sale del Cernícalo cuando lo revientan
	{"id": "avestruz", "nombre": "La Avestruza de Paco", "precio": 0, "peso": 210, "cda": 0.55, "estab": 1.0, "arena": 0.75, "viento": 1.1, "raro": true, "muy_raro": true, "prob": 0.0, "oculta": true,
		"sin_eje": true, "orugas_propias": true, "agarre_x": 1.3, "hp_x": 0.55, "consumo_x": 0.4, "umbral_k": 1.5, "dep_l": 60.0,
		"desc": "Lo que lleva dentro el Cernícalo: Paco, su mono lleno de grasa y una moto de una rueda hecha con una bombona, un tubo de aspiradora y un cono."},
	{"id": "trasatlantico", "nombre": "Trasatlántico Chatarritánic", "precio": 45000, "peso": 26000, "cda": 2.2, "estab": 9.0, "arena": 0.3, "viento": 0.1, "raro": true,
		"orugas_propias": true, "sin_eje": true, "barco": true, "dep_l": 715.0, "hp_x": 3.8, "top_x": 0.7, "consumo_x": 0.9, "umbral_k": 9.0,
		"desc": "17 metros de barco navegando por la arena, con cuatro chimeneas echando humo a lo bestia. No lleva ruedas, no vuelca jamás y no despega del suelo. Lo que pilla, lo aparta."},
	{"id": "tren_bruja", "nombre": "Tren de la bruja", "precio": 16000, "peso": 2600, "cda": 0.9, "estab": 1.6, "arena": 0.85, "viento": 0.8, "raro": true,
		"escoba": true, "hp_x": 1.3, "desc": "El de la feria, con sus tres vagones llenos de chavales. La bruja va dando escobazos a todo el que se pone a su lado: salen haciendo eses."},
	{"id": "cazacarros", "nombre": "Cazacarros", "precio": 28000, "peso": 6800, "cda": 0.7, "estab": 3.4, "arena": 0.5, "viento": 0.2, "raro": true,
		"orugas_propias": true, "sin_eje": true, "arma": "canon_75", "dep_l": 65.0, "agarre_x": 1.4, "top_x": 0.72, "hp_x": 1.6, "umbral_k": 1.7,
		"desc": "Bajo, ancho y blindado, con un cañón de 75 mm de verdad (botón ARMA): tiro recto y explosión al dar. Orugas propias, casi no vuelca."},
	{"id": "torreon", "nombre": "Tanque Torreón", "precio": 34000, "peso": 9500, "cda": 1.1, "estab": 3.6, "arena": 0.5, "viento": 0.2, "raro": true,
		"orugas_propias": true, "sin_eje": true, "arma": "canon_torre", "dep_l": 95.0, "agarre_x": 1.45, "top_x": 0.62, "hp_x": 1.9, "umbral_k": 1.7,
		"desc": "Tanque pesado de torre cuadrada, verde oliva. La torre gira y apunta sola: mantén ARMA y dispara al que tengas más cerca, esté delante o a un lado."},
	{"id": "obus", "nombre": "Obús pesado sobre orugas", "precio": 38000, "peso": 11000, "cda": 1.2, "estab": 3.4, "arena": 0.5, "viento": 0.2, "raro": true,
		"orugas_propias": true, "sin_eje": true, "arma": "canon_155", "dep_l": 115.0, "agarre_x": 1.45, "top_x": 0.55, "hp_x": 1.9, "umbral_k": 1.6,
		"desc": "Artillería de 155 mm con sus dos artilleros. Botón ARMA: el proyectil sube, cae sobre los de delante y levanta a todo el que haya alrededor. Lento, pero empuja lo que sea."},
	{"id": "tanque_tortuga", "nombre": "Tanque tortuga", "precio": 26000, "peso": 4600, "cda": 0.8, "estab": 3.2, "arena": 0.5, "viento": 0.3, "raro": true,
		"orugas_propias": true, "sin_eje": true, "caparazon": true, "arma": "coles", "agarre_x": 1.35, "top_x": 0.72, "hp_x": 1.4, "umbral_k": 1.5,
		"desc": "El caparazón le rebota los disparos y las bombas. Lleva de serie un cañón que dispara coles (botón ARMA)."},
	{"id": "tanque_tetera", "nombre": "Tanque tetera", "precio": 22000, "peso": 3400, "cda": 1.0, "estab": 1.4, "arena": 0.55, "viento": 0.6, "raro": true,
		"orugas_propias": true, "sin_eje": true, "arma": "te", "agarre_x": 1.25, "top_x": 0.8, "hp_x": 1.3, "umbral_k": 1.2,
		"desc": "Una tetera de porcelana sobre orugas, siempre hirviendo. Mantén ARMA y echa un chorro de té ardiendo al de delante."},
	{"id": "cazatormentas", "nombre": "Furgoneta cazatormentas", "precio": 9500, "peso": 1500, "cda": 0.72, "estab": 1.0, "arena": 0.8, "viento": 0.0, "raro": true,
		"tormenta": 0.35, "arma": "rayo", "agarre_x": 1.1, "hp_x": 1.1,
		"desc": "Radar, globo sonda y una bobina que suelta rayos (botón ARMA). El viento no la mueve, y con mal tiempo se carga: +35 % de potencia."},
	{"id": "record_plata", "nombre": "Coche de récord Flecha de Plata", "precio": 18000, "peso": 1250, "cda": 0.2, "estab": 1.6, "arena": 1.35, "viento": 0.6, "raro": true,
		"hp_x": 1.35, "top_x": 1.45, "giro_x": 0.62, "agarre_x": 0.95,
		"desc": "Aluminio, deriva y catorce escapes. Hecho para ir recto por un lago seco: +45 % de punta y +35 % de potencia, pero gira poquísimo y odia la arena."},
	{"id": "cronomovil", "nombre": "Cronomóvil", "precio": 24000, "peso": 980, "cda": 0.5, "estab": 0.8, "arena": 0.85, "viento": 0.8, "raro": true,
		"cacharro": "rebobinar", "hp_x": 1.15, "agarre_x": 1.1,
		"desc": "Un despertador gigante con ruedas. ¿Te la pegas? Botón CACHARRO: vuelves atrás en el tiempo por tu propia ruta y sigues de pie, con las ruedas sanas y a la velocidad que llevabas. Cada viaje se bebe la quinta parte del depósito."},
	{"id": "jacuzzi", "nombre": "El Jacuzzi", "precio": 7800, "peso": 1350, "cda": 0.95, "estab": 1.6, "arena": 0.85, "viento": 0.7, "raro": true,
		"cacharro": "trago", "jacuzzi": true, "agarre_x": 1.1, "hp_x": 1.1,
		"desc": "Un jacuzzi con ruedas y un señor feliz dentro. Botón CACHARRO: pega un trago y salís disparados (luego vais haciendo eses). En las curvas fuertes se derrama el agua y los de atrás patinan."},
	{"id": "carro_caballos", "nombre": "Coche de caballos con cochero", "precio": 19000, "peso": 1250, "cda": 1.05, "estab": 1.7, "arena": 0.5, "viento": 0.7, "raro": true,
		"sin_eje": true, "animal": true, "cacharro": "latigo", "hp_min": 190.0, "agarre_x": 1.25, "top_x": 0.9, "umbral_k": 1.25,
		"desc": "Un landó de Sevilla con su cochero y dos caballos. No gasta gasolina: gasta la VIDA de los caballos. Al galope se cansan, cada golpe les duele y, si llegan a cero, se tumban a descansar. Si levantas el pie se recuperan. Botón CACHARRO: latigazo y salen disparados."},
	{"id": "bombarda", "nombre": "La Bombarda", "precio": 29000, "peso": 5200, "cda": 1.15, "estab": 3.4, "arena": 0.55, "viento": 0.3, "raro": true,
		"sin_eje": true, "arma": "bombardas", "agarre_x": 1.35, "top_x": 0.78, "hp_x": 1.5, "umbral_k": 1.7,
		"desc": "Un tanque medieval gigante de madera y hierro: doce cañones redondos en todas direcciones, tejado de tablones y torreta con vigía. Botón ARMA: disparan los doce a la vez y las bolas de piedra botan, ruedan y se llevan por delante a quien pillen."},
	{"id": "testudo", "nombre": "Formación tortuga romana", "precio": 24000, "peso": 2100, "cda": 1.25, "estab": 3.2, "arena": 0.45, "viento": 0.4, "raro": true,
		"orugas_propias": true, "sin_eje": true, "caparazon": true, "legion": true, "arma": "pilum", "agarre_x": 1.35, "top_x": 0.82, "hp_x": 1.3, "umbral_k": 1.7,
		"desc": "Veinte legionarios andando a la vez bajo sus escudos, con el portaestandarte encima. No gastan ruedas y los disparos y las bombas les rebotan. Botón ARMA (mantenido): lluvia de lanzas que pinchan ruedas."},
	{"id": "hamburguesa", "nombre": "La Hamburguesa Real", "precio": 21000, "peso": 1900, "cda": 1.0, "estab": 2.2, "arena": 0.75, "viento": 0.6, "raro": true,
		"agarre_x": 1.2, "hp_x": 1.35, "consumo_x": 0.85, "umbral_k": 1.3,
		"desc": "Doble de carne, doble de queso y cuatro ruedas. Arriba, una corona de oro con gemas y cuatro diablillos gordos que no paran de bailar y dar saltos a su alrededor. +35 % de fuerza y se agarra como la mayonesa."},
	{"id": "barco_pirata", "nombre": "Barco pirata", "precio": 36000, "peso": 7200, "cda": 1.5, "estab": 5.0, "arena": 0.35, "viento": 0.2, "raro": true,
		"orugas_propias": true, "sin_eje": true, "barco": true, "arma": "andanada", "dep_l": 420.0, "hp_x": 2.1, "top_x": 0.85, "consumo_x": 0.55, "umbral_k": 9.0,
		"desc": "Un galeón de madera sin ruedas, con su capitán, su loro y la calavera en la vela. No vuelca jamás. Botón ARMA: los cuatro cañones de cada banda disparan a la vez a izquierda y derecha."},
	{"id": "golfista", "nombre": "El golfista", "precio": 27000, "peso": 620, "cda": 0.7, "estab": 2.0, "arena": 0.5, "viento": 0.5, "raro": true,
		"sin_eje": true, "orugas_propias": true, "golf": true, "agarre_x": 1.2, "consumo_x": 0.4, "umbral_k": 1.4,
		"desc": "No es un coche: es un señor con visera jugando al golf. Mantén el GAS, suéltalo y le pega a la bola; cuanto más motor lleves, más lejos llega. Al caer, saca su carrito y va a por ella a toda pastilla."},
	{"id": "mafiosos", "nombre": "El coche de la Familia", "precio": 31000, "peso": 1900, "cda": 0.62, "estab": 1.5, "arena": 0.85, "viento": 0.8, "raro": true,
		"mafia": true, "agarre_x": 1.15, "hp_x": 1.2, "umbral_k": 1.2,
		"desc": "Una berlina negra de los años 40 con cuatro tipos de traje asomados a las ventanillas, cada uno con su metralleta. Disparan solos al que se ponga al lado, y cada bala le quita un 1 % del depósito. Hacia delante y hacia atrás no llegan."},
	{"id": "papamovil", "nombre": "El Papamóvil", "precio": 38000, "peso": 2700, "cda": 0.95, "estab": 2.2, "arena": 0.8, "viento": 0.7, "raro": true,
		"papa": true, "agarre_x": 1.2, "hp_x": 1.25, "umbral_k": 1.5,
		"desc": "Blanco, con la urna de cristal y el papa dentro saludando sin parar. Al que tiene cerca lo mira, lo bendice y lo deja clavado en el sitio 3 segundos; luego busca al siguiente. Funciona solo: tú conduce."},
	{"id": "cuatrolatas", "nombre": "La Tartana de los Mapaches", "precio": 9500, "peso": 640, "cda": 0.8, "estab": 0.6, "arena": 0.95, "viento": 1.1, "raro": true,
		"mapaches": true, "consumo_x": 0.7, "humo_x": 1.8,
		"desc": "Hecho polvo: abollado, a parches y con la bici de segunda mano atada detrás. Dentro va una banda de mapaches con antifaz: al coche que pase cerca le birlan 25 litros de gasolina para ti o una rueda, que te guardas de repuesto."},
	{"id": "moto_oruga", "nombre": "Moto oruga", "precio": 26000, "peso": 1150, "cda": 0.7, "estab": 2.2, "arena": 0.4, "viento": 0.5, "raro": true,
		"orugas_propias": true, "sin_eje": true, "mafia": "frente", "agarre_x": 1.5, "hp_x": 1.35, "umbral_k": 1.6, "pend_k": 0.5,
		"desc": "Media moto y medio tanque: una sola oruga enorme y su piloto agarrada al manillar. Las dos ametralladoras del faro disparan solas al que lleves delante (1 % del depósito por bala). Agarra como un tractor y sube por donde sea."},
	{"id": "torre_andante", "nombre": "La Torre Andante", "precio": 52000, "peso": 8800, "cda": 1.4, "estab": 4.5, "arena": 0.3, "viento": 0.2, "raro": true,
		"orugas_propias": true, "sin_eje": true, "arana": true, "arma": "canon_torre", "mafia": true, "dep_l": 120.0, "agarre_x": 1.6, "top_x": 0.7, "hp_x": 1.9, "umbral_k": 2.4,
		"desc": "Un torreón de planchas remachadas que anda con seis patas acorazadas y trepa por lo que le pongas. Botón ARMA: el cañón de la cúpula apunta solo. Las dos torretas de los costados disparan por su cuenta al que se arrime."},
	{"id": "escarabajo", "nombre": "Escarabajo rinoceronte", "precio": 41000, "peso": 5600, "cda": 0.9, "estab": 3.8, "arena": 0.45, "viento": 0.3, "raro": true,
		"sin_eje": true, "caparazon": true, "arma": "canon_75", "dep_l": 70.0, "agarre_x": 1.5, "top_x": 0.85, "hp_x": 1.6, "umbral_k": 2.0, "pend_k": 0.45,
		"desc": "Un escarabajo de hierro con ruedas en las cuatro patas y un cuerno que es un cañón (botón ARMA). Los disparos y las bombas le rebotan en el caparazón."},
	{"id": "aerotaxi", "nombre": "Aerotaxi", "precio": 24000, "peso": 720, "cda": 0.75, "estab": 1.6, "arena": 0.5, "viento": 1.2, "raro": true,
		"sin_eje": true, "orugas_propias": true, "flota": true, "taxi": true, "agarre_x": 1.15, "consumo_x": 0.85, "umbral_k": 1.4,
		"desc": "Un taxi volador de una plaza, medio desguazado por abajo. Lleva el taxímetro puesto: 300 € por kilómetro, y cada golpe que te den se descuenta. Pasa por encima de la arena y del barro."},
	{"id": "rodadiscos", "nombre": "El Rodadiscos", "precio": 29000, "peso": 1050, "cda": 0.28, "estab": 2.4, "arena": 0.9, "viento": 0.6, "raro": true,
		"sin_eje": true, "agarre_x": 1.25, "top_x": 1.28, "hp_x": 1.25, "umbral_k": 1.8,
		"desc": "Bajo, larguísimo y roñoso, con cuatro ruedas tapadas como discos y las de atrás enormes. Corta el aire como nada: +28 % de punta y no se pincha nunca."},
	{"id": "bolido", "nombre": "El Bólido Flotante", "precio": 46000, "peso": 860, "cda": 0.3, "estab": 2.2, "arena": 0.5, "viento": 0.7, "raro": true,
		"sin_eje": true, "orugas_propias": true, "flota": true, "agarre_x": 1.2, "top_x": 1.4, "hp_x": 1.4, "consumo_x": 1.15, "umbral_k": 1.6,
		"desc": "Un deportivo que no toca el suelo: dos góndolas con faros, boca de tiburón y cuatro toberas debajo. +40 % de punta y de fuerza, y ni la arena blanda ni el barro lo frenan."},
	{"id": "camion_cerdos", "nombre": "Camión de cerdos de Ganados Rosales", "precio": 23000, "peso": 4200, "cda": 1.1, "estab": 1.9, "arena": 0.7, "viento": 0.7, "raro": true,
		"arma": "cerdos", "dep_l": 110.0, "agarre_x": 1.25, "hp_x": 1.35, "umbral_k": 1.5,
		"desc": "Un camión de ganado de los de verdad, con su caja de aluminio de dos pisos, sus churretes y diez cerdos asomando el morro por las rejillas. Botón ARMA: baja la rampa y salen cuatro cerdos corriendo a por los rivales, que se los llevan por delante."},
	{"id": "furgo_noria", "nombre": "La furgoneta de la noria", "precio": 27000, "peso": 2900, "cda": 1.05, "estab": 1.8, "arena": 0.8, "viento": 1.0, "raro": true,
		"arma": "noria", "taxi": true, "agarre_x": 1.2, "hp_x": 1.3, "umbral_k": 1.5,
		"desc": "Una noria de feria girando encima de la furgoneta, con sus diez cestas y todas las bombillas encendidas. Botón ARMA: la noria se suelta y sale rodando por delante aplastándolo todo. A los pocos segundos tienes otra. Los pasajeros pagan 300 € por kilómetro."},
	{"id": "paso_palio", "nombre": "El paso de palio", "precio": 33000, "peso": 2400, "cda": 1.25, "estab": 4.0, "arena": 0.4, "viento": 0.4, "raro": true,
		"orugas_propias": true, "sin_eje": true, "legion": true, "cera": true, "respeto": true, "agarre_x": 1.35, "top_x": 0.9, "hp_x": 1.4, "consumo_x": 0.55, "umbral_k": 2.2,
		"desc": "Una procesión de Sevilla entera: la Virgen bajo palio, la candelería encendida, veinte costaleros debajo y cuatro nazarenos con sus cirios. No gasta gasolina ni ruedas: gasta cera. Al que pasa cerca a toda pastilla le entra el respeto y frena."},
	{"id": "ring_sumo", "nombre": "El ring de sumo", "precio": 30000, "peso": 5400, "cda": 1.3, "estab": 3.2, "arena": 0.7, "viento": 0.5, "raro": true,
		"sumo": true, "dep_l": 100.0, "agarre_x": 1.3, "hp_x": 1.45, "umbral_k": 2.0,
		"desc": "Un camión con un ring de sumo encima y dos luchadores gordísimos dándose empujones. Cada nueve segundos pegan el pisotón y la onda manda por los aires a los coches de alrededor."},
	{"id": "chiquitin", "nombre": "El Chiquitín", "precio": 12000, "peso": 45, "cda": 0.2, "estab": 2.6, "arena": 0.9, "viento": 1.3, "raro": true,
		"mini": true, "cacharro": "cuerda", "agarre_x": 1.3, "consumo_x": 0.5, "umbral_k": 2.0,
		"desc": "Un cochecito de plástico de 80 centímetros. Pasa por debajo de los demás sin tocarlos. Botón CACHARRO: le das cuerda, retrocede un palmo y sale como un tiro."},
	{"id": "motocarro", "nombre": "El Motocarro", "precio": 14500, "peso": 520, "cda": 0.72, "estab": 1.1, "arena": 0.9, "viento": 1.1, "raro": true,
		"taxi": true, "agarre_x": 1.2, "consumo_x": 0.45, "umbral_k": 1.25,
		"desc": "Tres ruedas, cabina para uno y la caja de reparto detrás. Bebe menos que un mechero y además cobra los portes: 300 € por kilómetro."},
	{"id": "bici_abuelo", "nombre": "La bici del abuelo", "precio": 11000, "peso": 145, "cda": 0.42, "estab": 0.9, "arena": 0.85, "viento": 1.1, "raro": true,
		"sin_eje": true, "agarre_x": 1.35, "consumo_x": 0.3, "umbral_k": 1.3,
		"desc": "Una bici de carretera de toda la vida: el pan recién hecho en la cesta, el abuelo dándole a los pedales y el nieto detrás, bien agarrado. No pesa nada y con un depósito cruza el desierto."},
	{"id": "monorrueda", "nombre": "La Monorrueda", "precio": 19000, "peso": 260, "cda": 0.5, "estab": 0.95, "arena": 0.8, "viento": 1.0, "raro": true,
		"sin_eje": true, "orugas_propias": true, "agarre_x": 1.15, "top_x": 1.15, "hp_x": 1.15, "consumo_x": 0.6, "umbral_k": 1.3,
		"desc": "Una rueda enorme de los años 30 y un señor con gorra dentro. Se tumba en las curvas, corre un 15 % más y pasa por cualquier hueco. Si clavas los frenos, el piloto da la vuelta de campana por dentro."},
	{"id": "oruga_1938", "nombre": "La Rastrillo del 38", "precio": 24000, "peso": 780, "cda": 0.6, "estab": 1.9, "arena": 0.35, "viento": 0.6, "raro": true,
		"sin_eje": true, "orugas_propias": true, "agarre_x": 1.5, "hp_x": 1.3, "consumo_x": 0.9, "umbral_k": 1.8, "pend_k": 0.45,
		"desc": "Una moto de antes de la guerra con una oruga en lugar de ruedas, metida en un casco de chapa. La arena blanda y las cuestas le dan igual y no se pincha jamás."},
	{"id": "dresina", "nombre": "Dresina La Manchega", "precio": 18500, "peso": 1150, "cda": 0.95, "estab": 1.9, "arena": 0.5, "viento": 0.8, "raro": true,
		"sin_eje": true, "taxi": true, "agarre_x": 1.35, "top_x": 1.1, "consumo_x": 0.6, "umbral_k": 1.6,
		"desc": "El cajón amarillo con el que revisan las vías. Como aquí no hay, se las va poniendo él solo por delante y las recoge por detrás: ni arena blanda ni pinchazos. +10 % de punta y cobra 300 € por kilómetro."},
	{"id": "tranvia_obras", "nombre": "El Tranvía de Obras", "precio": 32000, "peso": 6800, "cda": 1.15, "estab": 3.0, "arena": 0.45, "viento": 0.3, "raro": true,
		"sin_eje": true, "taxi": true, "dep_l": 140.0, "agarre_x": 1.4, "hp_x": 1.55, "consumo_x": 0.8, "umbral_k": 2.2,
		"desc": "Cabina verde, pantógrafo y una grúa detrás con sus sacos. También se pone la vía él solo. Pesa casi siete toneladas: el que se cruza se aparta. +55 % de fuerza y cobra 300 € por kilómetro."},
	{"id": "vedette", "nombre": "La Vedette de Las Vegas", "precio": 39000, "peso": 2600, "cda": 1.0, "estab": 3.6, "arena": 0.45, "viento": 0.5, "raro": true,
		"sin_eje": true, "orugas_propias": true, "distrae": true, "agarre_x": 1.4, "hp_x": 1.5, "consumo_x": 0.7, "umbral_k": 2.0, "dep_l": 90.0,
		"desc": "Seis metros de vedette con su body de satén negro, su pajarita y sus orejas de gata. No lleva ruedas: va bailando, y de vez en cuando suelta una patada. Los rivales que tiene cerca se quedan mirando y dan bandazos."},
	{"id": "reparto", "nombre": "Reparto El Caracol", "precio": 15500, "peso": 980, "cda": 0.86, "estab": 1.2, "arena": 0.9, "viento": 1.1, "raro": true,
		"arma": "paquetes", "taxi": true, "agarre_x": 1.2, "consumo_x": 0.55, "umbral_k": 1.3,
		"desc": "Un furgón de reparto japonés de los 80 con su repartidor de gorra. Cobra los portes: 300 € por kilómetro. Botón ARMA: deja un paquete en la carretera, y nadie sabe lo que lleva dentro hasta que lo pisa."},
	{"id": "grua", "nombre": "La Grúa de Carmona", "precio": 36000, "peso": 9200, "cda": 1.2, "estab": 3.4, "arena": 0.45, "viento": 0.4, "raro": true,
		"orugas_propias": true, "sin_eje": true, "garra": true, "dep_l": 110.0, "agarre_x": 1.4, "top_x": 0.85, "hp_x": 1.75, "umbral_k": 2.0,
		"desc": "Veinte toneladas de grúa de desguace, roja y oxidada. La torreta gira sola: al rival que se acerca lo engancha con la pinza y lo tira para atrás. Orugas propias, no pincha."},
	{"id": "topo", "nombre": "El Topo", "precio": 48000, "peso": 14500, "cda": 1.35, "estab": 4.0, "arena": 0.4, "viento": 0.2, "raro": true,
		"orugas_propias": true, "sin_eje": true, "taladro": true, "caparazon": true, "dep_l": 150.0, "agarre_x": 1.45, "top_x": 0.8, "hp_x": 2.1, "consumo_x": 1.1, "umbral_k": 2.4,
		"desc": "Una tuneladora con una broca de tres metros dando vueltas y dos operarios en las pasarelas. Lo que se pone delante sale volando con una rueda menos. Pesa catorce toneladas y las balas le rebotan."},
	{"id": "tienda", "nombre": "Ultramarinos Paquita", "precio": 42000, "peso": 8800, "cda": 1.4, "estab": 3.6, "arena": 0.45, "viento": 0.6, "raro": true,
		"orugas_propias": true, "sin_eje": true, "arma": "latas", "dep_l": 120.0, "agarre_x": 1.4, "top_x": 0.82, "hp_x": 1.8, "umbral_k": 2.1,
		"desc": "La tienda del barrio, abierta 24 horas, subida a unas orugas. Paquita atiende dentro y el cañón de latas de tomate dispara por delante. Botón ARMA: tres latazos seguidos al que tengas en el punto de mira."},
	{"id": "triciclo_luna", "nombre": "Mudanzas Lunares", "precio": 34000, "peso": 620, "cda": 0.8, "estab": 1.5, "arena": 0.85, "viento": 1.0, "raro": true,
		"planeo": 0.55, "distrae": true, "agarre_x": 1.25, "hp_x": 1.35, "consumo_x": 0.55, "umbral_k": 1.7, "dep_l": 70.0,
		"desc": "Un señor en pijama lleva la luna de mudanza en su triciclo. Ella va detrás amarrada, contentísima: canta, parpadea y se ríe de los que la siguen, que se despistan mirándola. Con la luna a bordo todo pesa menos: los saltos duran el doble."},
	{"id": "amazona", "nombre": "La Coronela", "precio": 40000, "peso": 640, "cda": 0.55, "estab": 1.5, "arena": 0.3, "viento": 0.6, "raro": true,
		"sin_eje": true, "orugas_propias": true, "animal": true, "arma": "revolver", "hp_min": 420.0, "agarre_x": 1.45, "top_x": 1.1, "umbral_k": 1.9, "pend_k": 0.4,
		"desc": "Una coronela de caballería con muy malas pulgas, de pie en los estribos sobre un caballo negro desbocado. No gasta gasolina: gasta la VIDA del caballo, que se recupera si levantas el pie. Botón ARMA: vacía el revólver, seis tiros seguidos al que tenga más a mano, esté delante o al lado, y recarga."},
	{"id": "choque", "nombre": "El Autochoque", "precio": 21000, "peso": 420, "cda": 0.8, "estab": 2.4, "arena": 0.7, "viento": 0.8, "raro": true,
		"sin_eje": true, "orugas_propias": true, "feria": true, "agarre_x": 1.25, "giro_x": 1.35, "hp_x": 1.2, "consumo_x": 0.55, "umbral_k": 2.0,
		"desc": "Purpurina, bombillas y un faldón de goma. Al que toca lo manda rebotado y a él no se le rompe nada. Lo lleva el dueño de la atracción, y de copiloto, el oso que no ha ganado nadie."},
	{"id": "carrito", "nombre": "El Carrito", "precio": 12500, "peso": 150, "cda": 0.5, "estab": 1.6, "arena": 0.85, "viento": 1.0, "raro": true,
		"arma": "sandias", "agarre_x": 1.45, "giro_x": 1.3, "hp_x": 1.15, "consumo_x": 0.4, "umbral_k": 1.9,
		"desc": "Un carro del súper con asiento de carreras, motor de cortacésped y un colador de casco. No pesa nada y gira como un kart. Botón ARMA: suelta una sandía rodando por detrás."},
	{"id": "burbuja", "nombre": "La Burbuja", "precio": 17500, "peso": 310, "cda": 0.48, "estab": 3.0, "arena": 0.8, "viento": 0.9, "raro": true,
		"caparazon": true, "agarre_x": 1.2, "consumo_x": 0.45, "umbral_k": 8.0,
		"desc": "Un huevo mandarina de tres ruedas con cúpula de cristal. Es un tentetieso: no vuelca ni queriendo, y las balas y las bombas rebotan en el cristal. Bebe menos de la mitad."},
	{"id": "furgochapa", "nombre": "La Ondulada", "precio": 16000, "peso": 1050, "cda": 0.95, "estab": 1.2, "arena": 0.9, "viento": 1.1, "raro": true,
		"arma": "harina", "taxi": true, "agarre_x": 1.2, "consumo_x": 0.6, "umbral_k": 1.35,
		"desc": "La furgoneta de chapa del horno de la Trini, cargada de pan. Cobra el reparto: 300 € por kilómetro. Botón ARMA: abre el portón y suelta un saco de harina que deja a los de detrás sin ver nada."},
	{"id": "grajo", "nombre": "El Grajo", "precio": 23000, "peso": 780, "cda": 0.72, "estab": 1.5, "arena": 0.75, "viento": 0.9, "raro": true,
		"de_repuesto": true, "agarre_x": 1.45, "top_x": 1.1, "hp_x": 1.2, "consumo_x": 0.45, "umbral_k": 1.6,
		"desc": "Un cupé negro de los años treinta con dos ruedas delante y una detrás. El señor del bombín lleva la de repuesto a mano: si revientas una, a los dos segundos la ha cambiado en marcha. +10 % de punta."},
	{"id": "fumiga", "nombre": "La Fumigadora", "precio": 33000, "peso": 3400, "cda": 0.9, "estab": 3.0, "arena": 0.4, "viento": 0.5, "raro": true,
		"arma": "fumiga", "dep_l": 160.0, "agarre_x": 1.45, "hp_x": 1.6, "consumo_x": 0.8, "umbral_k": 2.2, "pend_k": 0.6,
		"desc": "La máquina de fumigar viñas: ruedas de tractor, 160 litros más de depósito y una turbina enorme. Botón ARMA: echa una nube verde por detrás, y al que se la traga le tose el motor."},
	{"id": "bebidas", "nombre": "Refrescos La Gota", "precio": 29000, "peso": 2600, "cda": 1.2, "estab": 1.8, "arena": 0.8, "viento": 1.2, "raro": true,
		"arma": "botellas", "taxi": true, "agarre_x": 1.25, "hp_x": 1.4, "consumo_x": 0.8, "umbral_k": 1.7, "dep_l": 60.0,
		"desc": "El camión de las bebidas con el mostrador abierto y el vendedor dentro. Va despachando: 300 € por kilómetro. Botón ARMA: agita una botella y la dispara; busca ella sola al de delante y revienta en espuma."},
	{"id": "jaula", "nombre": "Granja La Clueca", "precio": 15000, "peso": 560, "cda": 0.8, "estab": 1.2, "arena": 0.9, "viento": 1.0, "raro": true,
		"arma": "cluecas", "taxi": true, "agarre_x": 1.2, "consumo_x": 0.45, "umbral_k": 1.35,
		"desc": "Un motocarro amarillo con la jaula llena de gallinas, que se asustan en cada bache. Vende los huevos por el camino: 300 € por kilómetro. Botón ARMA: suelta dos, y van corriendo a por el que tengan más cerca."},
	{"id": "torito", "nombre": "El Torito", "precio": 24000, "peso": 2900, "cda": 1.0, "estab": 2.0, "arena": 0.75, "viento": 0.4, "raro": true,
		"horquilla": true, "arma": "cajas", "agarre_x": 1.3, "giro_x": 1.35, "hp_x": 1.55, "consumo_x": 0.7, "umbral_k": 1.8,
		"desc": "La carretilla del almacén, con sus cuernos en el mástil y el palé hasta arriba. Al que pillas delante le metes las uñas, lo levantas y te lo echas por encima. Botón ARMA: lanza una caja por delante, y pesan lo que pone."},
	{"id": "lancha", "nombre": "La Goma", "precio": 44000, "peso": 1900, "cda": 0.75, "estab": 4.0, "arena": 0.2, "viento": 0.5, "raro": true,
		"orugas_propias": true, "sin_eje": true, "barco": true, "flota": true, "arma": "fardos", "dep_l": 240.0, "agarre_x": 1.15, "giro_x": 1.1, "hp_x": 2.0, "top_x": 1.35, "consumo_x": 1.3, "umbral_k": 9.0,
		"desc": "Dicen que van de pesca. Una semirrígida negra con cuatro motores de 350 y tres señores con pasamontañas. De lo más rápido que hay, pasa por encima de la arena y del agua y no vuelca, pero bebe como cuatro. Botón ARMA: tira fardos por la popa, y el que se come uno sale haciendo trompos."},
	{"id": "ferry", "nombre": "El Correo de las Dunas", "precio": 58000, "peso": 23000, "cda": 2.1, "estab": 9.0, "arena": 0.3, "viento": 0.15, "raro": true,
		"orugas_propias": true, "sin_eje": true, "barco": true, "taxi": true, "arma": "embarque", "dep_l": 600.0, "hp_x": 3.7, "top_x": 0.74, "consumo_x": 0.85, "umbral_k": 9.0,
		"desc": "Un ferry entero, con el garaje lleno de coches y los pasajeros saludando en cubierta. Cobra los billetes: 300 € por kilómetro. No vuelca jamás. Botón ARMA: levanta la proa, baja la rampa y suelta un coche rodando que atropella a todo el que pilla."},
	{"id": "patera", "nombre": "La Sirena de Paco", "precio": 39000, "peso": 2400, "cda": 1.1, "estab": 5.0, "arena": 0.3, "viento": 0.4, "raro": true,
		"orugas_propias": true, "sin_eje": true, "barco": true, "flota": true, "remos": true, "pasos": "tambor", "dep_l": 40.0, "agarre_x": 1.2, "hp_x": 1.5, "top_x": 1.0, "consumo_x": 0.12, "umbral_k": 9.0,
		"desc": "Trece metros de barca de madera, ocho tíos en tanga remando a la vez y Paco marcando el ritmo con el bombo. Casi no gasta: tiran a base de bocadillos. No vuelca, flota, y al que se arrima por los lados le cae un remazo por palada."},
	{"id": "giganta", "nombre": "La Giganta", "precio": 78000, "peso": 30000, "cda": 2.4, "estab": 8.0, "arena": 0.35, "viento": 0.15, "raro": true,
		"orugas_propias": true, "sin_eje": true, "rodete": true, "caparazon": true, "taxi": true, "dep_l": 480.0, "agarre_x": 1.4, "hp_x": 4.2, "top_x": 0.62, "consumo_x": 0.8, "umbral_k": 6.0,
		"desc": "La excavadora de la mina: veinte metros de hierro, once de alto y una rueda de cangilones por delante. La pluma busca sola al que lleves delante y el rodete lo recoge y lo tira para atrás. Va sacando mineral por el camino: 300 € por kilómetro. Las balas le rebotan. Rápida no es."},
	{"id": "trio", "nombre": "El Trío Tanuki", "precio": 46000, "peso": 1500, "cda": 0.75, "estab": 1.9, "arena": 0.8, "viento": 0.7, "raro": true,
		"sin_eje": true, "orugas_propias": true, "trio": true, "dep_l": 70.0, "agarre_x": 1.3, "giro_x": 1.2, "hp_x": 1.4, "top_x": 1.08, "consumo_x": 0.4, "umbral_k": 1.8,
		"desc": "Tres camioncitos japoneses de los ochenta dibujados a tinta: tú delante y los otros dos en cuña, que te siguen solos. Botón VISTA: conduces desde dentro. El que se estrella, vuelca o se cae revienta y no vuelve. Si revienta el tuyo, sigues con otro, y si te quedas sin ninguno revive uno al azar, parado."},
	{"id": "platano", "nombre": "El Platanazo", "precio": 23000, "peso": 1150, "cda": 0.72, "estab": 1.7, "arena": 0.7, "viento": 0.8, "raro": true,
		"arma": "pieles", "agarre_x": 1.2, "hp_x": 1.15, "top_x": 1.05, "umbral_k": 1.7,
		"desc": "Siete metros de plátano maduro descapotable, con sus manchas, su pegatina y la cuadrilla de fiesta dentro. Botón ARMA: tira una piel por detrás, y el que la pisa se marca unos trompos de dibujos animados."},
	{"id": "garbanzo", "nombre": "El Garbanzo", "precio": 6500, "peso": 90, "cda": 0.44, "estab": 1.15, "arena": 0.7, "viento": 1.1, "raro": true,
		"arma": "brinco", "dep_l": 10.0, "agarre_x": 1.35, "giro_x": 1.6, "hp_x": 0.95, "consumo_x": 0.25, "umbral_k": 1.5,
		"desc": "El coche más pequeño del mundo: tres ruedas, un faro y un señor que no cabe y conduce con la cabeza por fuera. Gira en una baldosa y gasta como un mechero. Botón ARMA: pega un brinco y pasa por encima de los demás."},
	{"id": "batidos", "nombre": "La Batidora", "precio": 34000, "peso": 2300, "cda": 1.15, "estab": 1.7, "arena": 0.55, "viento": 0.6, "raro": true,
		"vende": 20, "arma": "batidos", "dep_l": 60.0, "agarre_x": 1.2, "hp_x": 1.3, "umbral_k": 1.8,
		"desc": "Furgón de batidos de los cincuenta con neón rosa y un batido gigante en el techo. Al que pasa cerca le vende uno: 20 € para ti y él frena a bebérselo. Botón ARMA: batidazo de fresa al parabrisas."},
	{"id": "pizzero", "nombre": "La Volante", "precio": 27000, "peso": 1250, "cda": 1.0, "estab": 1.35, "arena": 0.6, "viento": 0.7, "raro": true,
		"vende": 20, "arma": "pizzas", "dep_l": 40.0, "agarre_x": 1.25, "giro_x": 1.15, "hp_x": 1.1, "consumo_x": 0.6, "umbral_k": 1.7,
		"desc": "Motocarro con horno de leña y el pizzero asomado al techo lanzando la masa. Va vendiendo por la pista a 20 €. Botón ARMA: una pizza que vuela como un disco y rebota de un coche a otro, hasta cuatro seguidos."},
	{"id": "teteria", "nombre": "La Tetería", "precio": 12500, "peso": 240, "cda": 0.75, "estab": 1.5, "arena": 0.8, "viento": 1.0, "raro": true,
		"sin_eje": true, "orugas_propias": true, "vende": 20, "arma": "farolillos", "agarre_x": 1.35, "giro_x": 1.15, "hp_x": 0.92, "consumo_x": 0.0, "umbral_k": 1.6,
		"desc": "Triciclo de té azul con su toldo, su tetera de cobre y una abuela con unas piernas de acero. No gasta gasolina y va vendiendo té a 20 € el vaso. Botón ARMA: suelta un farolillo que flota solo hasta el que tengas delante y revienta."},
	{"id": "heladero", "nombre": "El Polo Norte", "precio": 10500, "peso": 210, "cda": 0.7, "estab": 1.6, "arena": 0.75, "viento": 1.1, "raro": true,
		"sin_eje": true, "orugas_propias": true, "planeo": 0.55, "vende": 20, "arma": "cubitos", "agarre_x": 1.35, "giro_x": 1.3, "consumo_x": 0.35, "umbral_k": 1.6,
		"desc": "Carrito de helados con un pingüino en la nevera y el heladero corriendo detrás. Vende a 20 € y con la sombrilla planea en los saltos. Botón ARMA: un cubito de hielo que congela tres segundos al que le da."},
	{"id": "mototaxi", "nombre": "El Tuk", "precio": 14000, "peso": 520, "cda": 0.62, "estab": 1.3, "arena": 0.8, "viento": 0.9, "raro": true,
		"taxi": true, "arma": "bocinazo", "agarre_x": 1.2, "giro_x": 1.4, "consumo_x": 0.45, "umbral_k": 1.5,
		"desc": "Moto-taxi de tres ruedas con la capota negra, flores en el parabrisas y dos clientes detrás. Gasta como un mechero y cobra la carrera: 300 € por kilómetro. Botón ARMA: bocinazo, y todo el que tengas delante se aparta por las buenas o por las malas."},
	{"id": "castanas", "nombre": "El Castañero", "precio": 9000, "peso": 260, "cda": 0.6, "estab": 1.6, "arena": 0.85, "viento": 0.7, "raro": true,
		"orugas_propias": true, "sin_eje": true, "arma": "castanazos", "agarre_x": 1.35, "giro_x": 1.3, "consumo_x": 0.35, "umbral_k": 1.6,
		"desc": "¡Calentitas! El puesto con el bidón echando humo y el castañero corriendo detrás a toda pastilla. Botón ARMA (mantenido): ráfaga de castañas ardiendo, que le suben la temperatura al motor del que las pilla."},
	{"id": "pedales", "nombre": "El Pedalín", "precio": 7000, "peso": 150, "cda": 0.42, "estab": 1.5, "arena": 0.85, "viento": 0.9, "raro": true,
		"sin_eje": true, "arma": "piernas", "agarre_x": 1.3, "giro_x": 1.25, "hp_x": 0.9, "consumo_x": 0.0, "umbral_k": 1.4,
		"desc": "Un utilitario de los sesenta sin motor: lo mueve un señor de peto a base de pedal. No gasta ni una gota de gasolina, nunca. Botón ARMA: aprieta los dientes y pega un acelerón de los buenos."},
	{"id": "burros", "nombre": "Garrafas Express", "precio": 17000, "peso": 1100, "cda": 1.0, "estab": 2.2, "arena": 0.95, "viento": 0.5, "raro": true,
		"orugas_propias": true, "sin_eje": true, "pasos": "caballos", "arma": "garrafas", "dep_l": 420.0, "agarre_x": 1.3, "consumo_x": 0.6, "umbral_k": 1.9,
		"desc": "Dos burros, un carro y un muro de garrafas atado con cuerdas: 420 litros de reserva. Por la arena van como nadie. Botón ARMA: suelta una garrafa por detrás, y al que la pisa se le va el coche."},
	{"id": "hinchable", "nombre": "Tiburón 2000", "precio": 12000, "peso": 180, "cda": 0.5, "estab": 3.0, "arena": 0.3, "viento": 1.2, "raro": true,
		"orugas_propias": true, "sin_eje": true, "barco": true, "flota": true, "feria": true, "arma": "valvula", "agarre_x": 1.05, "giro_x": 1.25, "consumo_x": 0.4, "umbral_k": 9.0,
		"desc": "Moto de agua hinchable con un padre de familia, sus manguitos y la suegra remando. Flota, no vuelca y es de goma: el que la toca sale rebotado. Botón ARMA: abre la válvula y sale disparada culebreando."},
	{"id": "scooter", "nombre": "Cometa 88", "precio": 21000, "peso": 170, "cda": 0.36, "estab": 0.95, "arena": 0.6, "viento": 0.9, "raro": true,
		"sin_eje": true, "arma": "pulso", "agarre_x": 1.4, "giro_x": 1.3, "hp_x": 1.1, "top_x": 1.1, "consumo_x": 0.4, "umbral_k": 1.4,
		"desc": "El scooter del futuro, según 1988: granate y crema, con visera negra y llantas doradas. Finísimo en las curvas. Botón ARMA: pulso eléctrico, y a los de delante se les apaga el motor."},
	{"id": "caseta", "nombre": "La Caseta", "precio": 11000, "peso": 480, "cda": 1.05, "estab": 1.6, "arena": 0.95, "viento": 1.1, "raro": true,
		"portazo": true, "agarre_x": 1.3, "giro_x": 1.15, "consumo_x": 0.6, "umbral_k": 1.8,
		"desc": "Un quad con un cobertizo de chapa atornillado encima, su farolillo y los calcetines tendidos. Sube por donde sea. La puerta no cierra bien: al que se te arrima por la izquierda se la come entera."},
	{"id": "chapero", "nombre": "El Tejado", "precio": 19000, "peso": 1500, "cda": 0.8, "estab": 1.7, "arena": 0.7, "viento": 0.7, "raro": true,
		"caparazon": true, "arma": "chapas", "agarre_x": 1.15, "hp_x": 1.15, "umbral_k": 1.8,
		"desc": "Una camioneta en punta hecha con las chapas de un cobertizo, con su chimenea de ladrillo, su ventana con cortinas y la parabólica. Las balas le rebotan. Botón ARMA: lanza una chapa girando a ras de suelo."},
	{"id": "templo", "nombre": "El Templo de las Mil Campanas", "precio": 42000, "peso": 9000, "cda": 1.9, "estab": 4.0, "arena": 0.85, "viento": 0.3, "raro": true,
		"sin_eje": true, "arma": "campanazo", "dep_l": 300.0, "agarre_x": 1.35, "hp_x": 2.3, "top_x": 0.8, "consumo_x": 0.8, "umbral_k": 3.6,
		"desc": "Tres pisos de madera tallada sobre cuatro ruedas macizas más altas que un coche, con su parasol, sus flores y dos músicos. Botón ARMA: suenan todas las campanas a la vez y los de alrededor se quedan aturdidos."},
	{"id": "cacharro", "nombre": "El Palacio de Chatarra", "precio": 47000, "peso": 8200, "cda": 1.7, "estab": 2.8, "arena": 0.6, "viento": 0.5, "raro": true,
		"arma": "vendaval", "dep_l": 260.0, "agarre_x": 1.2, "hp_x": 2.4, "top_x": 0.9, "consumo_x": 0.3, "umbral_k": 2.8,
		"desc": "Un autobús de dos pisos forrado de ventiladores, bombonas, tubos y relojes, con molinos en el palo y su capitán al timón. Los molinos le cargan las baterías y casi no gasta. Botón ARMA: enchufa la turbina de delante y barre la pista."},
	{"id": "elefante", "nombre": "La Torre de Aníbal", "precio": 46000, "peso": 5200, "cda": 1.35, "estab": 4.0, "arena": 0.35, "viento": 0.3, "raro": true,
		"sin_eje": true, "orugas_propias": true, "animal": true, "pasos": "tambor", "trompa": true, "arma": "flechas", "hp_min": 1650.0, "agarre_x": 1.5, "top_x": 0.95, "umbral_k": 4.0, "pend_k": 0.4,
		"desc": "Un elefante de guerra con una torre de piedra encima, dos arqueros y un lancero. No gasta gasolina: gasta la VIDA del elefante, que se recupera si levantas el pie. Al que pilla delante le suelta un trompazo y lo manda a la cuneta. Botón ARMA: flechas desde las almenas, que revientan ruedas."},
	{"id": "elefante_acero", "nombre": "El Elefante de Lata", "precio": 64000, "peso": 7600, "cda": 1.5, "estab": 4.6, "arena": 0.3, "viento": 0.25, "raro": true,
		"sin_eje": true, "orugas_propias": true, "animal": true, "pasos": "tambor", "trompa": true, "caparazon": true, "arma": "flechas", "hp_min": 2000.0, "agarre_x": 1.5, "top_x": 0.90, "umbral_k": 5.0, "pend_k": 0.4,
		"desc": "El mismo bicho forrado de plancha de los pies a la trompa, con un castillo de madera techado. Las balas y las bombas le rebotan. Al que tiene delante le mete los colmillos por debajo y se lo echa por encima. Botón ARMA: flechas. Más lento que el otro, pero no hay quien lo pare."},
	{"id": "carroza", "nombre": "La Carroza de los Mil Toldos", "precio": 56000, "peso": 14000, "cda": 2.0, "estab": 6.0, "arena": 0.35, "viento": 0.4, "raro": true,
		"sin_eje": true, "orugas_propias": true, "apisona": true, "taxi": true, "dep_l": 380.0, "agarre_x": 1.35, "hp_x": 3.0, "top_x": 0.78, "consumo_x": 0.75, "umbral_k": 7.0,
		"desc": "Nueve metros de madera tallada, cinco toldos de colores que se mecen en las curvas y todo el pueblo encima. Cobra el viaje: 300 € por kilómetro. Va sobre cuatro ruedas de dos metros y medio, y al que se mete debajo lo plancha."},
	{"id": "altavoces", "nombre": "La Verbena", "precio": 50000, "peso": 15500, "cda": 1.6, "estab": 4.2, "arena": 0.55, "viento": 0.35, "raro": true,
		"sin_eje": true, "arma": "musicazo", "dep_l": 400.0, "agarre_x": 1.35, "hp_x": 3.1, "top_x": 0.88, "consumo_x": 0.8, "umbral_k": 4.0,
		"desc": "Un camión militar de ocho ruedas con ciento y pico altavoces, veinte bocinas de latón y el pinchadiscos en el techo. Botón ARMA: suelta el temazo, y la onda manda por los aires a todo el que esté cerca, por delante y por detrás."},
	{"id": "cuna", "nombre": "La Cuña", "precio": 31000, "peso": 980, "cda": 0.5, "estab": 2.4, "arena": 0.95, "viento": 0.5, "raro": true,
		"cuna": true, "dep_l": 45.0, "agarre_x": 1.35, "hp_x": 1.45, "top_x": 1.12, "umbral_k": 2.4,
		"desc": "Cuatro tubos, un V8 al aire y una rampa de chapa por delante. Al que venga de cara, o al que alcances por detrás, lo levanta y sale volando por encima de ti. Funciona sola: tú apunta y no levantes el pie."},
	{"id": "cuadriga", "nombre": "El Auriga", "precio": 17500, "peso": 190, "cda": 0.6, "estab": 1.4, "arena": 0.7, "viento": 0.9, "raro": true,
		"sin_eje": true, "orugas_propias": true, "arma": "jabalinas", "dep_l": 25.0, "agarre_x": 1.45, "giro_x": 1.35, "hp_x": 0.95, "consumo_x": 0.35, "umbral_k": 1.9,
		"desc": "Un patinete de dos ruedas disfrazado de carro del circo, con su romano, su capa y sus gafas de sol. Se echa hacia delante para correr y hacia atrás para frenar, y gira en un palmo. Botón ARMA: jabalinas, que revientan ruedas."},
	{"id": "acorazado", "nombre": "El Tremendo", "precio": 37000, "peso": 620, "cda": 0.6, "estab": 4.0, "arena": 0.3, "viento": 0.4, "raro": true,
		"sin_eje": true, "orugas_propias": true, "barco": true, "flota": true, "arma": "torretas", "dep_l": 30.0, "agarre_x": 1.2, "hp_x": 1.2, "top_x": 1.02, "consumo_x": 0.2, "umbral_k": 6.0,
		"desc": "El acorazado más pequeño de la flota: una piragua con su puente, su chimenea y tres torretas triples de verdad. Lo lleva un jubilado a remo, así que casi no gasta, y flota. Botón ARMA: tres cañonazos seguidos al que tengas más cerca, esté donde esté."},
	{"id": "bote", "nombre": "El Bocata", "precio": 12500, "peso": 540, "cda": 0.75, "estab": 3.4, "arena": 0.35, "viento": 0.6, "raro": true,
		"sin_eje": true, "orugas_propias": true, "barco": true, "flota": true, "arma": "bocatas", "dep_l": 25.0, "agarre_x": 1.2, "hp_x": 1.05, "consumo_x": 0.3, "umbral_k": 5.0,
		"desc": "Una barquita con el patrón sentado a popa, merendando, y la proa mirando al cielo. No vuelca, flota y gasta poquísimo. Botón ARMA: lanza un bocata de mortadela. El que lo recibe frena, porque está bueno."},
	{"id": "salchicha", "nombre": "El Salchicha", "precio": 6500, "peso": 1500, "cda": 0.7, "estab": 1.3, "arena": 0.85, "viento": 0.9, "raro": true,
		"olfato": true, "agarre_x": 1.15, "consumo_x": 0.75,
		"desc": "Una limusina con forma de perro salchicha. Las orejas vuelan con el viento y mueve el rabo cuando adelanta. Huele a los de delante: a rebufo corre un 25 % más."},
	{"id": "cosechadora", "nombre": "Cosechadora", "precio": 11000, "peso": 6500, "cda": 1.5, "estab": 2.0, "arena": 0.8, "viento": 0.9,
		"hp_x": 1.3, "top_x": 0.6, "desc": "Una cosechadora con su barra de corte de 6 m delante. Lenta, enorme y nadie quiere ponerse delante."},
	{"id": "furgoneta_helados", "nombre": "Furgoneta de helados", "precio": 2400, "peso": 1500, "cda": 0.85, "estab": 1.0, "arena": 1.05, "viento": 1.1,
		"distrae": true, "desc": "Con su cucurucho gigante y la musiquita: los rivales que llevas cerca se despistan y dan bandazos."},
	{"id": "camion_minero", "nombre": "Camión minero", "precio": 45000, "peso": 30000, "cda": 2.2, "estab": 3.2, "arena": 0.45, "viento": 0.15,
		"hp_x": 2.6, "top_x": 0.5, "umbral_k": 1.7, "desc": "Un camión de mina del tamaño de una casa, con ruedas de 3 m. Pasa por encima de todo; lento y tragón."},
	# trenes: rarísimos en la chatarrería. De lo más rápido que hay, pero beben muchísimo
	{"id": "locomotora", "nombre": "Locomotora de vapor", "precio": 8000, "peso": 3800, "cda": 0.65, "hp_x": 1.6, "estab": 2.6,
		"arena": 1.15, "viento": 0.3, "raro": true, "muy_raro": true, "prob": 0.015, "top_x": 1.25, "consumo_x": 2.2,
		"desc": "Caldera, cabina y quitapiedras. La caldera empuja: +60 % de potencia y +25 % de punta, pero gasta más del doble. Con ruedas de tren y carbón es una bestia."},
	{"id": "tren_bala", "nombre": "Tren bala eléctrico", "precio": 14000, "peso": 2400, "cda": 0.28, "estab": 2.0,
		"arena": 1.2, "viento": 0.5, "raro": true, "muy_raro": true, "prob": 0.01, "top_x": 1.35, "electrico": true,
		"desc": "Morro de tren bala con pantógrafo. Eléctrico de serie: va con baterías. +35 % de punta y cortaviento perfecto."},
]

const MOTORES := [
	{"id": "mono50", "nombre": "Monocilíndrico 50 cc", "hp": 4.0, "slots": 2, "peso": 18, "consumo": 1.0,
		"tono": 1.4, "precio": 0, "desc": "Tose más que anda. 4 CV."},
	{"id": "bici125", "nombre": "Bicilíndrico 125 cc", "hp": 9.0, "slots": 3, "peso": 30, "consumo": 1.0,
		"tono": 1.2, "precio": 80, "desc": "9 CV. Ya es algo."},
	{"id": "tres600", "nombre": "Tres cilindros 600 cc", "hp": 30.0, "slots": 4, "peso": 60, "consumo": 1.0,
		"tono": 1.0, "precio": 320, "desc": "30 CV. Ya se puede subir una duna."},
	{"id": "cuatro16", "nombre": "Cuatro cilindros 1.6", "hp": 90.0, "slots": 5, "peso": 110, "consumo": 1.0,
		"tono": 1.15, "precio": 1150, "desc": "90 CV de berlina."},
	{"id": "diesel25", "nombre": "Turbodiésel 2.5", "hp": 120.0, "slots": 5, "peso": 190, "consumo": 0.75,
		"tono": 0.75, "precio": 1600, "aire": 0.5, "desc": "120 CV, sobrio y con turbo de serie. Pesa."},
	{"id": "seis30", "nombre": "Seis en línea 3.0", "hp": 220.0, "slots": 6, "peso": 200, "consumo": 1.0,
		"tono": 1.0, "precio": 4200, "desc": "220 CV muy finos."},
	{"id": "v8", "nombre": "V8 5.0", "hp": 400.0, "slots": 7, "peso": 260, "consumo": 1.15, "tono": 0.8,
		"precio": 9500, "desc": "400 CV de los que retumban."},
	{"id": "v10", "nombre": "V10 de competición", "hp": 650.0, "slots": 8, "peso": 230, "consumo": 1.1,
		"tono": 1.3, "precio": 19000, "desc": "650 CV que gritan."},
	{"id": "cortacesped", "nombre": "Motor de cortacésped", "hp": 7.0, "slots": 1, "peso": 6, "consumo": 0.25,
		"tono": 1.7, "precio": 15, "desc": "Arranca tirando de una cuerda. 7 CV, pesa como un gato y no gasta casi nada."},
	{"id": "tanque", "nombre": "V12 diésel de tanque", "hp": 1300.0, "slots": 6, "peso": 1100, "consumo": 2.8,
		"tono": 0.5, "precio": 9000, "raro": true, "desc": "Sacado de un carro de combate. 1300 CV, una tonelada de hierro y humo para tapar el sol."},
	{"id": "w16", "nombre": "W16 cuatriturbo", "hp": 1000.0, "slots": 9, "peso": 300, "consumo": 1.2,
		"tono": 0.95, "precio": 40000, "aire": 1.5, "desc": "1000 CV. Para pasar de 400 km/h."},
	{"id": "boxer12", "nombre": "Bóxer 12 refrigerado por aire", "hp": 820.0, "slots": 8, "peso": 215, "consumo": 1.05, "calor": 0.7,
		"tono": 1.15, "precio": 28000, "aire": 0.5, "desc": "820 CV. Doce cilindros tumbados y una turbina de aire encima: va fresco aunque lo exprimas y pesa poco."},
	# raros: solo salen en la chatarrería (luego quedan desbloqueados en la tienda)
	{"id": "micro74", "nombre": "74 cc con micro turbo", "hp": 12.0, "slots": 3, "peso": 16, "consumo": 0.9,
		"tono": 1.7, "precio": 140, "aire": 0.6, "raro": true, "desc": "De una moto de carreras. Chillón y ligero."},
	{"id": "bloque7", "nombre": "Bloque de 7 slots", "hp": 60.0, "slots": 7, "peso": 340, "consumo": 1.1,
		"tono": 0.7, "precio": 450, "raro": true, "desc": "Un slot más que los de su clase, pero pesadísimo."},
	{"id": "rotativo", "nombre": "Rotativo japonés", "hp": 180.0, "slots": 5, "peso": 90, "consumo": 1.6,
		"tono": 1.8, "precio": 1300, "raro": true, "desc": "Ligero y gira a lo loco. Se bebe la gasolina."},
	{"id": "radial", "nombre": "Radial de avioneta", "hp": 300.0, "slots": 9, "peso": 280, "consumo": 1.3,
		"tono": 0.65, "precio": 2600, "raro": true, "desc": "Nueve cilindros en estrella. Nueve slots."},
	{"id": "v12lancha", "nombre": "V12 de lancha", "hp": 800.0, "slots": 10, "peso": 520, "consumo": 1.8,
		"tono": 0.7, "precio": 9000, "raro": true, "desc": "800 CV y diez slots. Pesa como un piano."},
	{"id": "petrolero", "nombre": "Cilindro de petrolero", "hp": 1750.0, "slots": 5, "peso": 1700, "consumo": 0.6, "calor": 0.8,
		"tono": 0.25, "precio": 17500, "raro": true, "desc": "Un solo cilindro del tamaño de un bidón, sacado de un barco. 1750 CV a cuatro explosiones por minuto. Pesa casi dos toneladas, pero gasta poquísimo para lo que empuja."},
	{"id": "hidrogeno", "nombre": "Pila de hidrógeno", "hp": 1150.0, "slots": 5, "peso": 310, "consumo": 0.45, "calor": 0.4,
		"tono": 2.3, "precio": 31000, "raro": true, "top_x": 1.05, "electrico": true,
		"desc": "Dos botellas de hidrógeno, un paquete de placas y un motor eléctrico. 1150 CV sin ruido, casi sin calentarse y con la mitad de gasto. Va con batería."},
	# devoradores de combustible de récord: punta máxima, control mínimo (hay que comprar mucho para domarlos)
	{"id": "v24", "nombre": "V24 de récord del salar", "hp": 1600.0, "slots": 6, "peso": 600, "consumo": 2.6,
		"tono": 0.6, "precio": 14000, "raro": true, "top_x": 1.1, "control": 0.65,
		"desc": "1600 CV y +10 % de punta. Gasta como cuatro motores y el coche se va de lado con nada."},
	{"id": "turbina_salar", "nombre": "Turbina de coche récord", "hp": 2200.0, "slots": 4, "peso": 420, "consumo": 3.0,
		"tono": 2.0, "precio": 18000, "raro": true, "top_x": 1.15, "control": 0.55,
		"desc": "Una turbina de helicóptero. 2200 CV y +15 % de punta. Gira fatal: necesita dirección y suspensión a tope."},
	{"id": "cohete_hibrido", "nombre": "Motor cohete híbrido", "hp": 3200.0, "slots": 2, "peso": 260, "consumo": 4.0,
		"tono": 2.3, "precio": 22000, "raro": true, "top_x": 1.2, "control": 0.4,
		"desc": "3200 CV y +20 % de punta. Se bebe el depósito en segundos y es casi imposible de girar."},
	{"id": "motor_tren_bala", "nombre": "Motor de tren bala", "hp": 1400.0, "slots": 4, "peso": 500, "consumo": 1.0,
		"tono": 2.5, "precio": 12000, "raro": true, "top_x": 1.1, "control": 0.85, "electrico": true,
		"desc": "Eléctrico: va con baterías. 1400 CV, +10 % de punta y casi silencioso."},
	# rarezas de laboratorio: muchísima fuerza y casi no gastan, pero se ponen al rojo (calor = cuánto calientan)
	{"id": "cafetera_nuclear", "nombre": "Cafetera nuclear", "hp": 1500.0, "slots": 5, "peso": 240, "consumo": 0.2, "calor": 2.5,
		"tono": 0.9, "precio": 26000, "raro": true,
		"desc": "Una cafetera italiana de medio metro con uranio en vez de café. 1500 CV y gasta menos que un utilitario, pero silba a 200 grados: ponle radiador o levanta el pie."},
	{"id": "volcan_bolsillo", "nombre": "Volcán de bolsillo", "hp": 2000.0, "slots": 4, "peso": 900, "consumo": 0.24, "calor": 2.9,
		"tono": 0.45, "precio": 32000, "raro": true, "top_x": 1.05,
		"desc": "Un volcán de verdad metido en una jaula de hierro. 2000 CV de lava, casi sin gastar. Pesa casi una tonelada y calienta como lo que es."},
	{"id": "corazon_dragon", "nombre": "Corazón de dragón", "hp": 2700.0, "slots": 3, "peso": 380, "consumo": 0.28, "calor": 3.2,
		"tono": 0.6, "precio": 44000, "raro": true, "top_x": 1.1, "control": 0.85,
		"desc": "Todavía late. 2700 CV y +10 % de punta con cuatro gotas de gasolina. Si no lo refrigeras, revienta del berrinche."},
	{"id": "sol_enlatado", "nombre": "Sol enlatado", "hp": 3800.0, "slots": 3, "peso": 520, "consumo": 0.15, "calor": 3.7,
		"tono": 1.9, "precio": 65000, "raro": true, "top_x": 1.16, "control": 0.75,
		"desc": "Fusión casera: un sol del tamaño de una sandía dentro de un anillo de imanes. 3800 CV y +16 % de punta gastando menos que nadie. Es el motor que más calienta del juego: sin el mejor radiador dura segundos."},
]

## Piezas que van en los slots del motor. Se pueden repetir.
## aire/gasolina: la mezcla manda. Si metes mucho aire (turbos) sin gasolina (inyectores), no rinde y se rompe.
const PIEZAS := [
	{"id": "filtro", "nombre": "Filtro deportivo", "icono": "filtro", "aire": 0.35, "gas": 0.0, "pct": 3.0,
		"peso": 2, "precio": 30, "desc": "Algo más de aire."},
	{"id": "admision", "nombre": "Admisión directa", "icono": "admision", "aire": 0.6, "gas": 0.0, "pct": 5.0,
		"peso": 4, "precio": 80, "desc": "Bastante más aire."},
	{"id": "inyector", "nombre": "Inyector extra", "icono": "inyector", "aire": 0.0, "gas": 0.5, "pct": 4.0,
		"peso": 1.5, "precio": 60, "desc": "Más gasolina: necesario para aprovechar turbos y admisiones."},
	{"id": "carburador", "nombre": "Carburador doble", "icono": "carburador", "aire": 0.2, "gas": 0.8, "pct": 6.0,
		"peso": 6, "precio": 120, "consumo": 1.08, "desc": "Mucha gasolina de golpe. Gasta algo más."},
	{"id": "bomba", "nombre": "Bomba de alto caudal", "icono": "bomba", "aire": 0.0, "gas": 0.6, "pct": 0.0,
		"peso": 3, "precio": 150, "desc": "Solo más gasolina, para equilibrar la mezcla."},
	{"id": "turbo", "nombre": "Turbo", "icono": "turbo", "aire": 1.0, "gas": 0.0, "pct": 25.0, "peso": 12,
		"precio": 300, "fiab": -0.02, "desc": "+25 % si tiene gasolina para quemar ese aire."},
	{"id": "turbo_g", "nombre": "Turbo grande", "icono": "turbo", "aire": 1.6, "gas": 0.0, "pct": 40.0, "peso": 18,
		"precio": 900, "fiab": -0.04, "desc": "+40 %. Necesita muchos inyectores."},
	{"id": "compresor", "nombre": "Compresor volumétrico", "icono": "compresor", "aire": 0.9, "gas": 0.0,
		"pct": 20.0, "peso": 15, "precio": 650, "desc": "Como un turbo pero sin retraso y sin riesgos."},
	{"id": "intercooler", "nombre": "Intercooler", "icono": "intercooler", "aire": 0.3, "gas": 0.0, "pct": 4.0,
		"peso": 8, "precio": 200, "fiab": 0.05, "fx": {"frio": 1.12}, "desc": "Enfría el aire: más fiable con turbos."},
	{"id": "bujias", "nombre": "Bujías de iridio", "icono": "bujia", "aire": 0.0, "gas": 0.0, "pct": 3.0,
		"peso": 0.3, "precio": 40, "fiab": 0.01, "desc": "Chispa buena."},
	{"id": "levas", "nombre": "Árbol de levas afilado", "icono": "levas", "aire": 0.0, "gas": 0.0, "pct": 8.0,
		"peso": 3, "precio": 250, "desc": "+8 % a altas vueltas."},
	{"id": "culata", "nombre": "Culata pulida", "icono": "culata", "aire": 0.1, "gas": 0.1, "pct": 10.0,
		"peso": 5, "precio": 400, "desc": "+10 % y respira mejor."},
	{"id": "radiador", "nombre": "Radiador grande", "icono": "radiador", "aire": 0.0, "gas": 0.0, "pct": 0.0,
		"peso": 7, "precio": 150, "fiab": 0.07, "fx": {"frio": 1.25}, "desc": "Mucho menos riesgo de romper el motor trucado."},
	{"id": "escape", "nombre": "Escape libre", "icono": "escape", "aire": 0.15, "gas": 0.0, "pct": 4.0, "peso": 6,
		"precio": 70, "humo": 1.8, "desc": "Más humo. Muchísimo más humo. Y algo de empuje."},
	# raras de la chatarrería
	{"id": "microturbo", "nombre": "Micro turbo de moto", "icono": "turbo", "aire": 0.6, "gas": 0.0, "pct": 15.0,
		"peso": 4, "precio": 180, "raro": true, "desc": "Pequeñito y ligero."},
	{"id": "turbo_camion", "nombre": "Turbo de camión", "icono": "turbo", "aire": 2.4, "gas": 0.0, "pct": 55.0,
		"peso": 30, "precio": 1400, "fiab": -0.08, "raro": true, "desc": "+55 %. Enorme y peligroso."},
	{"id": "nitro", "nombre": "Nitro casero", "icono": "nitro", "aire": 0.5, "gas": 0.5, "pct": 35.0, "peso": 10,
		"precio": 800, "fiab": -0.1, "raro": true, "desc": "+35 %. Puede reventar el motor."},
	{"id": "iny_avion", "nombre": "Inyector de avioneta", "icono": "inyector", "aire": 0.0, "gas": 1.3, "pct": 6.0,
		"peso": 2, "precio": 500, "raro": true, "desc": "Un caudal de gasolina absurdo."},
	{"id": "cohete", "nombre": "Tobera de cohete", "icono": "cohete", "aire": 0.0, "gas": 0.0, "pct": 0.0,
		"add": 150.0, "peso": 25, "precio": 3000, "fiab": -0.12, "consumo": 1.4, "raro": true,
		"desc": "+150 CV directos. No preguntes de dónde ha salido."},
	{"id": "carb_doble", "nombre": "Carburador doble", "icono": "carburador", "aire": 0.0, "gas": 0.6, "pct": 4.0,
		"peso": 4, "precio": 70, "desc": "Mucha más gasolina al motor."},
	{"id": "filtro_esponja", "nombre": "Filtro de estropajo", "icono": "filtro", "aire": 0.2, "gas": 0.0, "pct": 1.0,
		"peso": 0, "precio": 5, "fiab": 0.05, "desc": "Un estropajo de fregar. Algo de aire y más fiable que no llevar nada."},
	{"id": "colector", "nombre": "Colector 4 en 1", "icono": "escape", "aire": 0.25, "gas": 0.0, "pct": 6.0,
		"peso": 3, "precio": 130, "desc": "El motor saca los gases mejor."},
	{"id": "radiador_camion", "nombre": "Radiador de camión", "icono": "radiador", "aire": 0.0, "gas": 0.0, "pct": 0.0,
		"peso": 14, "precio": 90, "fx": {"frio": 1.5}, "desc": "No da potencia, pero el motor casi no se calienta."},
	{"id": "turbo_moto", "nombre": "Turbo de moto", "icono": "turbo", "aire": 0.5, "gas": 0.0, "pct": 7.0,
		"peso": 3, "precio": 150, "fiab": -0.05, "desc": "Pequeño y nervioso."},
	{"id": "biturbo", "nombre": "Biturbo secuencial", "icono": "turbo", "aire": 1.6, "gas": 0.0, "pct": 22.0,
		"peso": 14, "precio": 1400, "raro": true, "desc": "Dos turbos que soplan uno tras otro. +22 % con buena mezcla."},
	{"id": "encendido", "nombre": "Encendido de competición", "icono": "bujia", "aire": 0.0, "gas": 0.0, "pct": 8.0,
		"peso": 1, "precio": 600, "raro": true, "fiab": 0.05, "desc": "Chispa perfecta: +8 % y más fiable."},
	{"id": "culata_alu", "nombre": "Culata de aluminio", "icono": "culata", "aire": 0.0, "gas": 0.0, "pct": 4.0,
		"peso": -10, "precio": 260, "desc": "Más ligera y algo más de compresión."},
	{"id": "ciguenal", "nombre": "Cigüeñal aligerado", "icono": "levas", "aire": 0.0, "gas": 0.0, "pct": 6.0,
		"peso": -4, "precio": 220, "fiab": -0.08, "desc": "Sube de vueltas como loco. Se rompe más."},
	{"id": "nitro_doble", "nombre": "Nitro doble", "icono": "nitro", "aire": 0.0, "gas": 0.4, "pct": 25.0,
		"peso": 12, "precio": 1600, "raro": true, "consumo": 1.4, "desc": "Dos botellas de óxido nitroso. +25 % y bebe mucho."},
	{"id": "metanol", "nombre": "Inyección de metanol", "icono": "inyector", "aire": 0.0, "gas": 0.5, "pct": 10.0,
		"peso": 6, "precio": 480, "consumo": 1.3, "fx": {"frio": 1.3}, "desc": "Más potencia y enfría la admisión."},
	{"id": "silenciador", "nombre": "Silenciador de abuela", "icono": "escape", "aire": 0.0, "gas": 0.0, "pct": -3.0,
		"peso": 5, "precio": 20, "consumo": 0.95, "humo": 0.4, "desc": "Apenas echa humo y gasta un poco menos. Anda un poco menos."},
]

## Piezas por niveles, por sección. peso = kg por nivel.
const NIVELES := [
	{"id": "caja", "sec": "TRANSMISIÓN", "nombre": "Caja de cambios", "icono": "caja", "max": 11, "base": 40, "peso": 5,
		"desc": "Una marcha más: sube la velocidad máxima (hasta 500 km/h)."},
	{"id": "embrague", "sec": "TRANSMISIÓN", "nombre": "Embrague reforzado", "icono": "embrague", "max": 5, "base": 35,
		"peso": 2, "desc": "Mejor salida y menos patinazos."},
	{"id": "diferencial", "sec": "TRANSMISIÓN", "nombre": "Bloqueo de diferencial", "icono": "diferencial", "max": 5,
		"base": 40, "peso": 4, "desc": "Te atascas menos en la arena blanda."},
	{"id": "suspension", "sec": "CHASIS", "nombre": "Suspensión", "icono": "muelle", "max": 8, "base": 50, "peso": 6,
		"desc": "Aguanta los saltos y pierde menos en las dunas."},
	{"id": "direccion", "sec": "CHASIS", "nombre": "Dirección", "icono": "volante", "max": 6, "base": 35, "peso": 2,
		"desc": "Gira más rápido y deja de bailar sola."},
	{"id": "antivuelco", "sec": "CHASIS", "nombre": "Antivuelco", "icono": "jaula", "max": 6, "base": 55, "peso": 9,
		"desc": "Cuesta mucho más volcar y el viento te levanta menos."},
	{"id": "bajos", "sec": "CHASIS", "nombre": "Protección de bajos", "icono": "bajos", "max": 5, "base": 35, "peso": 10,
		"desc": "Los aterrizajes te frenan menos."},
	{"id": "lastre", "sec": "CHASIS", "nombre": "Lastre", "icono": "lastre", "max": 5, "base": 30, "peso": 40,
		"desc": "40 kg por saco: el viento te mueve menos."},
	{"id": "gato", "sec": "RUEDAS", "nombre": "Gato hidráulico", "icono": "reparar", "max": 1, "base": 90, "peso": 15,
		"desc": "Sin gato no puedes cambiar una rueda en carrera. Con él: apaga el motor y pulsa RUEDAS (o el botón)."},
	{"id": "llantas", "sec": "RUEDAS", "nombre": "Llantas ligeras", "icono": "llanta", "max": 5, "base": 60, "peso": -8,
		"desc": "Quitan peso de donde más se nota."},
	{"id": "aleron", "sec": "AERO", "nombre": "Alerón trasero", "icono": "aleron", "max": 6, "base": 70, "peso": 6,
		"desc": "Más agarre y estabilidad a mucha velocidad. Frena un poco."},
	{"id": "carenado", "sec": "AERO", "nombre": "Carenado aerodinámico", "icono": "carenado", "max": 5, "base": 90,
		"peso": 6, "desc": "Corta el aire: −7 % de resistencia por nivel."},
	{"id": "difusor", "sec": "AERO", "nombre": "Difusor", "icono": "difusor", "max": 4, "base": 120, "peso": 5,
		"desc": "Agarre a mucha velocidad sin frenar."},
	{"id": "deposito", "sec": "GASOLINA", "nombre": "Depósito", "icono": "deposito", "max": 10, "base": 35, "peso": 3,
		"desc": "Más litros dentro del coche. La gasolina pesa."},
	# ---- LOCURAS: mejoras absurdas (una de cada, se ven en el coche). "fx" son sus efectos.
	{"id": "monster", "sec": "LOCURAS", "nombre": "Suspensión de monster truck", "icono": "rueda", "max": 1, "base": 520, "peso": 260, "ia": 0.12, "raro": true,
		"fx": {"susp": 6.0, "arena_x": 1.3, "umbral": -2.2, "cda_x": 1.3},
		"desc": "Ruedas gigantes y el coche medio metro más alto. Pasas por encima de las dunas... y vuelcas más."},
	{"id": "chimenea", "sec": "LOCURAS", "nombre": "Chimeneas de tractor", "icono": "escape", "max": 1, "base": 70, "peso": 25, "ia": 0.15, "raro": true,
		"fx": {"hp": 0.12, "consumo": 1.35, "humo": 5.0},
		"desc": "Dos tubos al cielo que echan humo negro como una central térmica. +12 % de potencia, +35 % de gasolina."},
	{"id": "turbo_gigante", "sec": "LOCURAS", "nombre": "Turbo de camión", "icono": "turbo", "max": 1, "base": 300, "peso": 70, "ia": 0.12, "raro": true,
		"fx": {"hp": 0.45, "consumo": 1.7, "humo": 2.5, "calor": 1.4},
		"desc": "Un caracol del tamaño de una lavadora asomando del capó. +45 % de potencia, bebe como un cosaco y se calienta."},
	{"id": "cohete_feria", "sec": "LOCURAS", "nombre": "Cohete de feria", "icono": "cohete", "max": 1, "base": 800, "peso": 90, "ia": 0.08, "raro": true,
		"fx": {"hp": 0.7, "consumo": 2.2, "humo": 3.0, "calor": 1.25},
		"desc": "Un cohete atado a la baca. +70 % de potencia y el doble de gasolina. Nadie sabe de dónde lo sacó Paco."},
	{"id": "helice", "sec": "LOCURAS", "nombre": "Hélice de avioneta", "icono": "aleron", "max": 1, "base": 380, "peso": 80, "ia": 0.08, "raro": true,
		"fx": {"hp": 0.25, "consumo": 1.3, "cda_x": 1.15, "planeo": 0.15},
		"desc": "Empuja desde atrás: +25 % de potencia y en el aire caes un poco más despacio."},
	{"id": "butano", "sec": "LOCURAS", "nombre": "Bombona gigante en el techo", "icono": "deposito", "max": 1, "base": 140, "peso": 55, "ia": 0.15, "raro": true,
		"fx": {"dep_l": 60.0, "cda_x": 1.1, "umbral": -0.6},
		"desc": "60 litros más de gasolina en una bombona naranja enorme. El coche se tambalea."},
	{"id": "pala", "sec": "LOCURAS", "nombre": "Pala quitanieves", "icono": "bajos", "max": 1, "base": 200, "peso": 150, "ia": 0.12, "raro": true,
		"fx": {"choque": 2.5, "cda_x": 1.25},
		"desc": "En el desierto no hay nieve, pero hay rivales. Los apartas de un empujón (y frena con el aire)."},
	{"id": "alas", "sec": "LOCURAS", "nombre": "Alas de avioneta", "icono": "aleron", "max": 1, "base": 480, "peso": 60, "ia": 0.08, "raro": true,
		"fx": {"carga": 0.45, "cda_x": 1.4, "planeo": 0.45, "viento_x": 1.6},
		"desc": "Agarre a mucha velocidad, saltos larguísimos planeando... y el viento te zarandea."},
	{"id": "sofa", "sec": "LOCURAS", "nombre": "Sofá en la baca", "icono": "carroceria", "max": 1, "base": 45, "peso": 45, "ia": 0.2, "raro": true,
		"fx": {"cda_x": 1.12, "viento_x": 0.75, "susp": 0.5},
		"desc": "Un sofá de tres plazas bien atado. Pesa, frena con el aire... y el viento te mueve menos. Muy cómodo."},
	{"id": "nitro_lejia", "sec": "LOCURAS", "nombre": "Nitro de garrafa de lejía", "icono": "nitro", "max": 1, "base": 160, "peso": 10, "ia": 0.12, "raro": true,
		"fx": {"hp": 0.3, "consumo": 1.5, "humo": 1.5, "calor": 1.8},
		"desc": "No preguntes qué lleva. +30 % de potencia, el motor se pone al rojo."},
	{"id": "cuernos", "sec": "LOCURAS", "nombre": "Cuernos de toro en el morro", "icono": "torreta", "max": 1, "base": 95, "peso": 20, "ia": 0.15, "raro": true,
		"fx": {"choque": 1.6, "dano": 2.0},
		"desc": "Embistes más fuerte y al que le das se le pinchan las ruedas con más facilidad."},
	{"id": "grupo_corto", "sec": "TRANSMISIÓN", "nombre": "Grupo corto", "icono": "caja", "max": 1, "base": 120, "peso": 4, "ia": 0.3, "raro": false,
		"fx": {"hp": 0.15, "top_x": 0.88},
		"desc": "Acelera como un demonio, pero se queda corto de punta."},
	{"id": "grupo_largo", "sec": "TRANSMISIÓN", "nombre": "Grupo largo", "icono": "caja", "max": 1, "base": 140, "peso": 4, "ia": 0.3, "raro": false,
		"fx": {"hp": -0.08, "top_x": 1.12},
		"desc": "Le cuesta arrancar, pero llega más lejos de velocidad."},
	{"id": "secuencial", "sec": "TRANSMISIÓN", "nombre": "Cambio secuencial de rally", "icono": "caja", "max": 1, "base": 260, "peso": 6, "ia": 0.3, "raro": false,
		"fx": {"hp": 0.05, "fiab": 0.05},
		"desc": "Cambios de golpe, sin perder empuje. Algo más fiable."},
	{"id": "dif_soldado", "sec": "TRANSMISIÓN", "nombre": "Diferencial soldado", "icono": "diferencial", "max": 1, "base": 90, "peso": 2, "ia": 0.3, "raro": false,
		"fx": {"atasco_x": 0.6, "giro": -0.4, "desgaste_x": 1.3},
		"desc": "Las dos ruedas giran a la vez: no te atascas, pero gira fatal y gasta goma."},
	{"id": "embrague_ceramico", "sec": "TRANSMISIÓN", "nombre": "Embrague cerámico", "icono": "embrague", "max": 1, "base": 200, "peso": 2, "ia": 0.3, "raro": false,
		"fx": {"salida": 0.4},
		"desc": "Los primeros 4 segundos de carrera, +40 % de potencia. Salidas de cohete."},
	{"id": "reductora", "sec": "TRANSMISIÓN", "nombre": "Reductora de tractor", "icono": "caja", "max": 1, "base": 330, "peso": 30, "ia": 0.06, "raro": true,
		"fx": {"atasco_x": 0.4, "arena_x": 1.15, "top_x": 0.75},
		"desc": "Subes por donde sea a paso de burro."},
	{"id": "volante_ligero", "sec": "TRANSMISIÓN", "nombre": "Volante motor aligerado", "icono": "embrague", "max": 1, "base": 110, "peso": -6, "ia": 0.3, "raro": false,
		"fx": {"hp": 0.06, "calor": 1.1},
		"desc": "Sube de vueltas más rápido. Se calienta un poco más."},
	{"id": "cadena_bici", "sec": "TRANSMISIÓN", "nombre": "Transmisión de cadena de bici", "icono": "caja", "max": 1, "base": 25, "peso": -15, "ia": 0.06, "raro": true,
		"fx": {"hp": -0.1, "consumo": 0.8, "fiab": -0.1},
		"desc": "Ligera y barata. Pierde potencia y salta la cadena (más riesgo de romper)."},
	{"id": "doble_embrague", "sec": "TRANSMISIÓN", "nombre": "Doble embrague de 9 marchas", "icono": "caja", "max": 1, "base": 6800, "peso": 22, "ia": 0.03, "raro": false,
		"excluye": ["variador", "secuencial"], "fx": {"hp": 0.12, "salida": 0.3},
		"desc": "Mientras una marcha empuja la siguiente ya está metida: +12 % de potencia y otro 30 % en los primeros 4 segundos."},
	{"id": "variador", "sec": "TRANSMISIÓN", "nombre": "Variador de titanio", "icono": "caja", "max": 1, "base": 9500, "peso": 14, "ia": 0.02, "raro": true,
		"excluye": ["doble_embrague", "secuencial"], "fx": {"hp": 0.2, "consumo": 0.85, "calor": 1.1},
		"desc": "Sin marchas: dos poleas que se abren y se cierran para que el motor vaya siempre en su punto. +20 % de potencia y gasta un 15 % menos, aunque se calienta algo más."},
	{"id": "superdirecta", "sec": "TRANSMISIÓN", "nombre": "Superdirecta planetaria", "icono": "caja", "max": 1, "base": 14000, "peso": 36, "ia": 0.02, "raro": true,
		"excluye": ["grupo_corto", "reductora"], "fx": {"top_x": 1.18, "consumo": 0.88, "hp": -0.05},
		"desc": "Un tren de engranajes de avión detrás de la caja: +18 % de punta y menos gasto, a cambio de un poco de tirón."},
	{"id": "cardan", "sec": "TRANSMISIÓN", "nombre": "Cardán reforzado", "icono": "caja", "max": 1, "base": 150, "peso": 12, "ia": 0.3, "raro": false,
		"fx": {"blindaje": 0.85, "choque": 1.1},
		"desc": "Los golpes te rompen menos cosas."},
	{"id": "inflado", "sec": "RUEDAS", "nombre": "Compresor de inflado", "icono": "rueda", "max": 1, "base": 160, "peso": 8, "ia": 0.3, "raro": false,
		"fx": {"arena_x": 1.12},
		"desc": "Desinflas para la arena y vuelves a inflar: más agarre en blando."},
	{"id": "antipinchazos", "sec": "RUEDAS", "nombre": "Líquido antipinchazos", "icono": "rueda", "max": 1, "base": 70, "peso": 3, "ia": 0.3, "raro": false,
		"fx": {"blindaje": 0.6},
		"desc": "Las ruedas aguantan mucho más los golpes y los clavos."},
	{"id": "beadlock", "sec": "RUEDAS", "nombre": "Llantas beadlock", "icono": "llanta", "max": 1, "base": 240, "peso": 10, "ia": 0.3, "raro": false,
		"fx": {"blindaje": 0.8, "arena_x": 1.05},
		"desc": "La goma no se sale aunque vayas desinflado."},
	{"id": "autorreparables", "sec": "RUEDAS", "nombre": "Ruedas que se reparan solas", "icono": "rueda", "max": 1, "base": 900, "peso": 6, "ia": 0.06, "raro": true,
		"fx": {"regen": 0.03},
		"desc": "Tecnología militar robada: los pinchazos se cierran solos poco a poco."},
	{"id": "gato_boxes", "sec": "RUEDAS", "nombre": "Gato neumático de boxes", "icono": "reparar", "max": 1, "base": 280, "peso": 10, "ia": 0.3, "raro": false,
		"fx": {"cambio_x": 0.4},
		"desc": "Cambias una rueda en menos de la mitad de tiempo (sigue haciendo falta el gato)."},
	{"id": "muelles_salto", "sec": "CHASIS", "nombre": "Muelles de saltador", "icono": "muelle", "max": 1, "base": 220, "peso": 8, "ia": 0.3, "raro": false,
		"fx": {"salto": 0.35, "susp": 1.0},
		"desc": "Sales despedido de las rampas un 35 % más alto."},
	{"id": "amort_aceite", "sec": "CHASIS", "nombre": "Amortiguadores de aceite", "icono": "muelle", "max": 1, "base": 180, "peso": 10, "ia": 0.3, "raro": false,
		"fx": {"bajos": 1.5, "baile_x": 0.7},
		"desc": "Aterrizas sin perder tanto y el coche baila menos."},
	{"id": "chasis_tubular", "sec": "CHASIS", "nombre": "Chasis tubular", "icono": "jaula", "max": 1, "base": 1100, "peso": -120, "ia": 0.06, "raro": true,
		"fx": {"umbral": -0.5, "blindaje": 1.2},
		"desc": "120 kg menos. Más frágil y algo más volcable."},
	{"id": "bajos_trineo", "sec": "CHASIS", "nombre": "Bajos de trineo", "icono": "bajos", "max": 1, "base": 150, "peso": 20, "ia": 0.3, "raro": false,
		"fx": {"atasco_x": 0.7, "bajos": 1.0},
		"desc": "Te deslizas por la arena blanda en vez de hundirte."},
	{"id": "barra_torreta", "sec": "CHASIS", "nombre": "Barra de torretas", "icono": "jaula", "max": 1, "base": 130, "peso": 14, "ia": 0.3, "raro": false,
		"fx": {"umbral": 1.2},
		"desc": "Cuesta más volcar en las curvas."},
	{"id": "airbag_techo", "sec": "CHASIS", "nombre": "Airbag de techo", "icono": "jaula", "max": 1, "base": 420, "peso": 9, "ia": 0.06, "raro": true,
		"fx": {"vuelco_x": 0.4},
		"desc": "Si vuelcas, el airbag te da la vuelta en un momento."},
	{"id": "contrapeso", "sec": "CHASIS", "nombre": "Contrapeso de grúa", "icono": "lastre", "max": 1, "base": 90, "peso": 180, "ia": 0.3, "raro": false,
		"fx": {"umbral": 2.0},
		"desc": "180 kg de hierro bien bajo: casi imposible volcar."},
	{"id": "lowrider", "sec": "CHASIS", "nombre": "Suspensión hidráulica de lowrider", "icono": "muelle", "max": 1, "base": 650, "peso": 40, "ia": 0.06, "raro": true,
		"fx": {"susp": 3.0, "salto": 0.5, "umbral": -1.0, "baile_x": 1.3},
		"desc": "El coche bota solo. Saltas mucho y vas como un flan."},
	{"id": "dir_asistida", "sec": "CHASIS", "nombre": "Dirección asistida", "icono": "volante", "max": 1, "base": 160, "peso": 6, "ia": 0.3, "raro": false,
		"fx": {"giro": 0.8},
		"desc": "Gira mucho más rápido."},
	{"id": "volante_carreras", "sec": "CHASIS", "nombre": "Volante de carreras", "icono": "volante", "max": 1, "base": 130, "peso": -1, "ia": 0.3, "raro": false,
		"fx": {"giro": 0.5, "baile_x": 0.6},
		"desc": "Más preciso y el coche no se va solo."},
	{"id": "frenos_disco", "sec": "CHASIS", "nombre": "Frenos de disco ventilados", "icono": "embrague", "max": 1, "base": 170, "peso": 6, "ia": 0.3, "raro": false,
		"fx": {"freno_x": 1.5},
		"desc": "Frena un 50 % más."},
	{"id": "paracaidas", "sec": "CHASIS", "nombre": "Paracaídas de frenado", "icono": "aleron", "max": 1, "base": 700, "peso": 12, "ia": 0.05, "raro": true,
		"excluye": ["paracaidas_techo"], "fx": {"para": 1.0},
		"desc": "Botón PARACAÍDAS: se abre detrás de golpe y te clava, como en los dragsters: de 200 a 60 km/h en un par de segundos. Un solo uso por carrera (en el taller se vuelve a plegar)."},
	{"id": "paracaidas_techo", "sec": "CHASIS", "nombre": "Paracaídas de techo (tres copas)", "icono": "aleron", "max": 1, "base": 1600, "peso": 26, "ia": 0.02, "raro": true,
		"excluye": ["paracaidas"], "fx": {"para": 2.0},
		"desc": "Botón PARACAÍDAS: tres copas salen del techo. En el suelo frena algo menos que el trasero, pero en un salto te baja despacio, recto y sin un rasguño. Un solo uso por carrera."},
	{"id": "estela_luz", "sec": "LOCURAS", "nombre": "Estela de luz", "icono": "tecnico", "max": 1, "base": 4200, "peso": 20, "ia": 0.03, "raro": true,
		"fx": {"estela": 1.0},
		"desc": "Dejas una cinta de luz de tu color detrás. El que la cruza se lleva un calambre: pierde media velocidad y se le va el coche. De noche es una locura."},
	{"id": "splitter", "sec": "AERO", "nombre": "Labio delantero", "icono": "difusor", "max": 1, "base": 110, "peso": 4, "ia": 0.3, "raro": false,
		"fx": {"carga": 0.12, "cda_x": 1.02},
		"desc": "Pega el morro al suelo a mucha velocidad."},
	{"id": "toma_techo", "sec": "AERO", "nombre": "Toma de aire en el techo", "icono": "carenado", "max": 1, "base": 140, "peso": 5, "ia": 0.3, "raro": false,
		"fx": {"frio": 1.3, "hp": 0.04},
		"desc": "El motor respira mejor y se enfría antes."},
	{"id": "faldones", "sec": "AERO", "nombre": "Faldones laterales", "icono": "carenado", "max": 1, "base": 160, "peso": 6, "ia": 0.3, "raro": false,
		"fx": {"carga": 0.15},
		"desc": "Agarre a velocidad sin frenar con el aire."},
	{"id": "cola_larga", "sec": "AERO", "nombre": "Cola larga de récord", "icono": "carenado", "max": 1, "base": 950, "peso": 15, "ia": 0.06, "raro": true,
		"fx": {"cda_x": 0.82, "umbral": -0.4},
		"desc": "Corta el aire como una bala (−18 %). En las curvas se va."},
	{"id": "deflector", "sec": "AERO", "nombre": "Deflector de arena", "icono": "aleron", "max": 1, "base": 90, "peso": 4, "ia": 0.3, "raro": false,
		"fx": {"viento_x": 0.8, "cda_x": 1.03},
		"desc": "El viento te mueve menos."},
	{"id": "drs", "sec": "AERO", "nombre": "Alerón móvil (DRS)", "icono": "aleron", "max": 1, "base": 700, "peso": 8, "ia": 0.06, "raro": true,
		"fx": {"rebufo": 0.4, "carga": 0.2},
		"desc": "Detrás de otro coche abres el alerón: mucho menos aire."},
	{"id": "morro_rebufo", "sec": "AERO", "nombre": "Morro de rebufo", "icono": "difusor", "max": 1, "base": 240, "peso": 5, "ia": 0.3, "raro": false,
		"fx": {"rebufo": 0.5},
		"desc": "Pegado detrás de un rival, gastas la mitad de aire."},
	{"id": "cometa", "sec": "AERO", "nombre": "Cometa remolcada", "icono": "aleron", "max": 1, "base": 300, "peso": 6, "ia": 0.06, "raro": true,
		"fx": {"planeo": 0.3, "aire_giro": 1.0},
		"desc": "En el aire planeas y puedes girar el coche."},
	{"id": "dep_blindado", "sec": "GASOLINA", "nombre": "Depósito blindado", "icono": "deposito", "max": 1, "base": 260, "peso": 25, "ia": 0.3, "raro": false,
		"fx": {"fuga_x": 0.3},
		"desc": "Casi imposible que te lo agujereen."},
	{"id": "bomba_trasvase", "sec": "GASOLINA", "nombre": "Bomba de trasvase rápida", "icono": "garrafa", "max": 1, "base": 190, "peso": 5, "ia": 0.3, "raro": false,
		"fx": {"repostar_x": 2.5},
		"desc": "Vacías las garrafas dos veces y media más rápido."},
	{"id": "embudo", "sec": "GASOLINA", "nombre": "Embudo gigante", "icono": "garrafa", "max": 1, "base": 30, "peso": 1, "ia": 0.3, "raro": false,
		"fx": {"repostar_x": 1.6},
		"desc": "Un embudo de los de verdad. Repostas un 60 % más rápido."},
	{"id": "panel_solar", "sec": "GASOLINA", "nombre": "Panel solar", "icono": "deposito", "max": 1, "base": 800, "peso": 20, "ia": 0.06, "raro": true,
		"fx": {"solar": 0.04},
		"desc": "Va metiendo gasolina... del sol. No preguntes cómo."},
	{"id": "dep_auxiliar", "sec": "GASOLINA", "nombre": "Depósito auxiliar", "icono": "deposito", "max": 1, "base": 220, "peso": 15, "ia": 0.3, "raro": false,
		"fx": {"dep_l": 25.0},
		"desc": "25 litros más."},
	{"id": "aditivo", "sec": "GASOLINA", "nombre": "Aditivo ahorrador", "icono": "garrafa", "max": 1, "base": 80, "peso": 0, "ia": 0.3, "raro": false,
		"fx": {"consumo": 0.85, "hp": -0.05},
		"desc": "Gasta un 15 % menos y anda un poco menos."},
	{"id": "gasolina_avion", "sec": "GASOLINA", "nombre": "Gasolina de avión", "icono": "garrafa", "max": 1, "base": 450, "peso": 0, "ia": 0.06, "raro": true,
		"fx": {"hp": 0.15, "consumo": 1.15, "calor": 1.2},
		"desc": "+15 % de potencia. Huele a aeropuerto."},
	{"id": "corte_inyeccion", "sec": "GASOLINA", "nombre": "Corte de inyección", "icono": "deposito", "max": 1, "base": 120, "peso": 1, "ia": 0.3, "raro": false,
		"fx": {"consumo": 0.9},
		"desc": "Sin gas no gasta nada: −10 % de consumo."},
	{"id": "dinamo", "sec": "GASOLINA", "nombre": "Dinamo de rueda", "icono": "deposito", "max": 1, "base": 350, "peso": 12, "ia": 0.06, "raro": true,
		"fx": {"solar": 0.02, "hp": -0.03},
		"desc": "Genera un poco de gasolina mientras ruedas. Física de bar."},
	{"id": "defensa", "sec": "CARROCERÍA", "nombre": "Defensa de tubo", "icono": "carroceria", "max": 1, "base": 140, "peso": 22, "ia": 0.3, "raro": false,
		"fx": {"choque": 1.3, "blindaje": 0.9},
		"desc": "Empujas más fuerte y los golpes te hacen menos."},
	{"id": "faros_rally", "sec": "CARROCERÍA", "nombre": "Faros de rally", "icono": "carroceria", "max": 1, "base": 110, "peso": 6, "ia": 0.3, "raro": false,
		"fx": {"premio_x": 1.05, "luz": 2.2, "luz_ancha": 0.3},
		"desc": "Cuatro focos en el techo: de noche ves lejos y los patrocinadores te dan un 5 % más."},
	{"id": "pegatinas", "sec": "CARROCERÍA", "nombre": "Pegatinas de patrocinador", "icono": "pintura", "max": 1, "base": 120, "peso": 0, "ia": 0.3, "raro": false,
		"fx": {"premio_x": 1.15},
		"desc": "+15 % de premio. La aseguradora de tu cuñado paga bien."},
	{"id": "chapa_aluminio", "sec": "CARROCERÍA", "nombre": "Chapa de aluminio", "icono": "carroceria", "max": 1, "base": 1200, "peso": -90, "ia": 0.06, "raro": true,
		"fx": {"blindaje": 1.25},
		"desc": "90 kg menos. Se abolla con mirarla."},
	{"id": "blindado", "sec": "CARROCERÍA", "nombre": "Chapa de blindado", "icono": "carroceria", "max": 1, "base": 600, "peso": 160, "ia": 0.3, "raro": false,
		"fx": {"blindaje": 0.5, "choque": 1.4},
		"desc": "Planchas de acero: los golpes casi no te hacen nada."},
	{"id": "retrovisores", "sec": "CARROCERÍA", "nombre": "Retrovisores de carreras", "icono": "carroceria", "max": 1, "base": 60, "peso": -2, "ia": 0.3, "raro": false,
		"fx": {"cda_x": 0.97},
		"desc": "Pequeñitos: −3 % de aire."},
	{"id": "lona", "sec": "CARROCERÍA", "nombre": "Lona en vez de techo", "icono": "carroceria", "max": 1, "base": 40, "peso": -30, "ia": 0.3, "raro": false,
		"fx": {"umbral": -0.3},
		"desc": "30 kg menos. Si vuelcas, mejor no pensarlo."},
	{"id": "guardabarros", "sec": "CARROCERÍA", "nombre": "Guardabarros anchos", "icono": "carroceria", "max": 1, "base": 80, "peso": 6, "ia": 0.3, "raro": false,
		"fx": {"desgaste_x": 0.85, "cda_x": 1.02},
		"desc": "Las ruedas se gastan menos."},
	{"id": "pintura_reflectante", "sec": "CARROCERÍA", "nombre": "Pintura reflectante", "icono": "pintura", "max": 1, "base": 150, "peso": 1, "ia": 0.3, "raro": false,
		"fx": {"frio": 1.2},
		"desc": "Rebota el sol: el motor se calienta menos."},
	{"id": "calavera", "sec": "CARROCERÍA", "nombre": "Calavera en el capó", "icono": "carroceria", "max": 1, "base": 333, "peso": 4, "ia": 0.06, "raro": true,
		"fx": {"dano": 1.3, "premio_x": 1.1},
		"desc": "Das miedo: haces más daño al chocar y el público paga más."},
	{"id": "lavadora", "sec": "LOCURAS", "nombre": "Tambor de lavadora de turbo", "icono": "turbo", "max": 1, "base": 180, "peso": 45, "ia": 0.06, "raro": true,
		"fx": {"hp": 0.2, "baile_x": 1.5},
		"desc": "Centrifuga el aire. +20 % de potencia y el coche tiembla entero."},
	{"id": "vela", "sec": "LOCURAS", "nombre": "Vela de barco", "icono": "aleron", "max": 1, "base": 260, "peso": 35, "ia": 0.06, "raro": true,
		"fx": {"viento_x": 2.5, "top_x": 1.05, "planeo": 0.2},
		"desc": "Con viento a favor eres un velero. Con viento en contra, un drama."},
	{"id": "altavoces", "sec": "LOCURAS", "nombre": "Altavoces de feria", "icono": "carroceria", "max": 1, "base": 210, "peso": 30, "ia": 0.06, "raro": true,
		"fx": {"premio_x": 1.2, "distrae": 1.0},
		"desc": "Paquito el chocolatero a todo volumen. El público te da propinas: +20 %."},
	{"id": "cabra", "sec": "LOCURAS", "nombre": "Cabra de copiloto", "icono": "carroceria", "max": 1, "base": 66, "peso": 40, "ia": 0.06, "raro": true,
		"fx": {"baile_x": 0.5, "giro": 0.3},
		"desc": "Conoce el desierto mejor que tú. El coche va más recto."},
	{"id": "kebab", "sec": "LOCURAS", "nombre": "Kebab en el techo", "icono": "deposito", "max": 1, "base": 6800, "peso": 120, "ia": 0.0, "raro": true,
		"fx": {"cda_x": 1.06, "premio_x": 1.08},
		"desc": "Un asador entero dando vueltas en el techo. Él solo va cortando lonchas con salsa blanca y se las tira al que lleves detrás: se le pegan en el parabrisas y no ve nada."},
	{"id": "jacuzzi", "sec": "LOCURAS", "nombre": "Jacuzzi en la caja", "icono": "deposito", "max": 1, "base": 500, "peso": 300, "ia": 0.06, "raro": true,
		"fx": {"umbral": 1.5, "premio_x": 1.1},
		"desc": "300 kg de agua caliente bien abajo. No vuelcas y das envidia."},
	{"id": "reaccion", "sec": "LOCURAS", "nombre": "Motor a reacción de caza", "icono": "cohete", "max": 1, "base": 2500, "peso": 220, "ia": 0.06, "raro": true,
		"fx": {"hp": 1.2, "consumo": 3.0, "calor": 1.6, "humo": 2.0},
		"desc": "+120 % de potencia. Bebe gasolina como si no hubiera mañana."},
	{"id": "trampolin", "sec": "LOCURAS", "nombre": "Trampolín delantero", "icono": "bajos", "max": 1, "base": 150, "peso": 30, "ia": 0.06, "raro": true,
		"fx": {"salto": 1.0},
		"desc": "En cada rampa sales volando el doble de alto."},
	{"id": "pinchos", "sec": "LOCURAS", "nombre": "Pinchos de cuadriga", "icono": "torreta", "max": 1, "base": 240, "peso": 15, "ia": 0.06, "raro": true,
		"fx": {"dano": 2.5, "choque": 1.2},
		"desc": "Como en Ben-Hur: al que rozas le revientan las ruedas."},
	{"id": "muelle_gigante", "sec": "LOCURAS", "nombre": "Muelle de dibujos animados", "icono": "muelle", "max": 1, "base": 300, "peso": 25, "ia": 0.06, "raro": true,
		"fx": {"salto": 0.8, "susp": 2.0, "bajos": 2.0},
		"desc": "Boing. Saltas muchísimo y aterrizas sin enterarte."},
	# ---- LUCES (para la noche y las tormentas): "luz" = alcance de los faros (se queda el mejor que lleves)
	{"id": "faros_serie", "sec": "CARROCERÍA", "nombre": "Faros nuevos", "icono": "carroceria", "max": 1, "base": 30, "peso": 2, "ia": 0.3,
		"fx": {"luz": 1.0}, "desc": "Los de serie están fundidos. Con estos ves unos 30 m de noche."},
	{"id": "luces_largas", "sec": "CARROCERÍA", "nombre": "Luces largas", "icono": "carroceria", "max": 1, "base": 130, "peso": 3, "ia": 0.25,
		"fx": {"luz": 2.0}, "desc": "Ves el doble de lejos de noche (unos 60 m). Ideal para ir rápido a oscuras."},
	{"id": "barra_led", "sec": "CARROCERÍA", "nombre": "Barra LED devoragasolina", "icono": "carroceria", "max": 1, "base": 380, "peso": 9, "ia": 0.15,
		"fx": {"luz": 3.2, "luz_gasto": 0.15}, "desc": "Convierte la noche en día (más de 100 m)... y chupa gasolina mientras está encendida."},
	{"id": "antinieblas", "sec": "CARROCERÍA", "nombre": "Antinieblas amarillos", "icono": "carroceria", "max": 1, "base": 90, "peso": 3, "ia": 0.2,
		"fx": {"luz": 1.3, "luz_ancha": 1.0}, "desc": "Luz baja y muy abierta: ves bien las curvas, aunque no tan lejos."},
	{"id": "faro_buscador", "sec": "CARROCERÍA", "nombre": "Faro buscador de tejado", "icono": "carroceria", "max": 1, "base": 260, "peso": 12, "ia": 0.06, "raro": true,
		"fx": {"luz": 2.4, "luz_ancha": 0.6}, "desc": "Un foco de helicóptero en el techo: lejos y ancho."},
	{"id": "luces_feria", "sec": "CARROCERÍA", "nombre": "Luces de feria", "icono": "carroceria", "max": 1, "base": 150, "peso": 6, "ia": 0.06, "raro": true,
		"fx": {"luz": 1.0, "premio_x": 1.1}, "desc": "Bombillas de colores por todo el coche. Alumbran poco, pero el público lo flipa (+10 % de premio)."},
	# ---- ENERGÍAS ALTERNATIVAS (chatarrería): cambian la gasolina por otra cosa
	{"id": "pack_carbon", "sec": "GASOLINA", "nombre": "Pack Carbón", "icono": "deposito", "max": 1, "base": 900, "peso": 380, "ia": 0.04, "raro": true,
		"excluye": ["pack_vapor", "pack_electrico"], "fx": {"carbon": 1.0, "hp": 0.35, "calor": 1.5, "humo": 6.0},
		"desc": "Remolque de carbón y un fogonero echando paladas sin parar. Pesa una barbaridad pero empuja más. Usa sacos de carbón en vez de gasolina, calienta el motor y de noche alumbra alrededor."},
	{"id": "pack_vapor", "sec": "GASOLINA", "nombre": "Pack Vapor", "icono": "deposito", "max": 1, "base": 1300, "peso": 160, "ia": 0.04, "raro": true,
		"excluye": ["pack_carbon", "pack_electrico"], "fx": {"vapor": 1.0, "hp": 0.15},
		"desc": "Caldera y tuberías por todo el coche. Combustible infinito, pero la presión sube: al llegar al máximo te paras 5 s soltando vapor. Si vuelcas, la caldera revienta y sales volando."},
	{"id": "remolque_gasolina", "sec": "GASOLINA", "nombre": "Remolque cisterna de 500 L", "icono": "deposito", "max": 1, "base": 1500, "peso": 320, "ia": 0.04, "raro": true,
		"fx": {"dep_l": 500.0, "cda_x": 1.1}, "desc": "Una cisterna enganchada directamente al motor: 500 litros más. Nunca te quedarás tirado (pesa lo suyo)."},
	{"id": "remolque_10000", "sec": "GASOLINA", "nombre": "Remolque cisterna de 10000 L", "icono": "deposito", "max": 1, "base": 7000, "peso": 2600, "ia": 0.0,
		"fx": {"dep_l": 10000.0, "cda_x": 1.35, "giro": -1.2, "top_x": 0.85, "baile_x": 1.4},
		"desc": "Una cisterna de semirremolque con 10000 litros. Lleno pesa casi 10 toneladas: gira fatal, frena tarde y la punta baja."},
	{"id": "remolque_50000", "sec": "GASOLINA", "nombre": "Remolque cisterna de 50000 L", "icono": "deposito", "max": 1, "base": 18000, "peso": 6800, "ia": 0.0, "raro": true,
		"fx": {"dep_l": 50000.0, "cda_x": 1.6, "giro": -1.8, "top_x": 0.74, "baile_x": 1.6},
		"desc": "Media gasolinera a cuestas: 14 metros de cisterna y 50000 litros. Lleno pesa más de 20 toneladas, así que hace falta un motorazo para moverlo. Con el remolque aeroespacial detrás, el cohete dura 20 segundos en vez de 7."},
	{"id": "remolque_gasolinera", "sec": "GASOLINA", "nombre": "Remolque gasolinera de 100000 L", "icono": "deposito", "max": 1, "base": 65000, "peso": 8200, "ia": 0.0, "raro": true,
		"fx": {"dep_l": 100000.0, "cda_x": 1.8, "giro": -2.0, "top_x": 0.72, "baile_x": 1.6},
		"desc": "Una gasolinera entera enganchada detrás: marquesina, surtidores, tienda y un señor echándote gasolina con la manguera sin parar. 100000 litros. Lleno pesa 26 toneladas: sin un motor de los gordos no la mueves."},
	{"id": "remolque_misiles", "sec": "ARMAS", "nombre": "Remolque lanzamisiles", "icono": "torreta", "max": 1, "base": 34000, "peso": 4200, "ia": 0.0, "raro": true,
		"fx": {"cda_x": 1.3, "giro": -1.0, "top_x": 0.88}, "cacharro": {"usos": -1, "espera": 9.0},
		"desc": "Botón CACHARRO: ocho misiles que persiguen cada uno a un rival. Al que le dan pierde el 25 % del depósito y se queda parado 6 segundos. Cada misil se bebe 3000 litros y calienta el motor, así que hace falta una buena cisterna."},
	{"id": "remolque_trigo", "sec": "GASOLINA", "nombre": "Volquete con 25000 kg de trigo", "icono": "deposito", "max": 1, "base": 14000, "peso": 5200, "ia": 0.0, "raro": true,
		"fx": {"cda_x": 1.5, "giro": -1.5, "top_x": 0.8, "baile_x": 1.5},
		"desc": "Un volquete de cosecha hasta arriba. Botón CACHARRO: levanta la caja y suelta los 25000 kilos por la pista. Al que pasa por encima se le atascan las ruedas en el grano y se le destrozan. Cargado cuesta moverlo; vacío, sales disparado."},
	{"id": "enganche_doble", "sec": "GASOLINA", "nombre": "Enganche doble de tren de carretera", "icono": "tecnico", "max": 1, "base": 32000, "peso": 140, "ia": 0.0, "raro": true,
		"fx": {"giro": -0.2}, "desc": "Una quinta rueda con doble bola, de los camiones que cruzan Australia: puedes llevar DOS remolques a la vez, uno detrás de otro. Si uno es el cohete, va siempre el último de la cola."},
	{"id": "enganche_seis", "sec": "GASOLINA", "nombre": "Enganche de convoy para 6 remolques", "icono": "tecnico", "max": 1, "base": 60000, "peso": 320, "ia": 0.0, "raro": true, "excluye": ["enganche_doble"],
		"fx": {"giro": -0.2}, "desc": "Enganche de ferrocarril reforzado: puedes llevar hasta SEIS remolques en fila, uno detrás de otro, del tipo que quieras. Cisternas, gasolinera, misiles, vagones… El cohete va siempre el último. Hace falta mucho motor."},
	# ---- VAGONES: ganan dinero por llevar gente
	{"id": "vagon_1830", "sec": "GASOLINA", "nombre": "Vagón diligencia de 1830", "icono": "deposito", "max": 1, "base": 6000, "peso": 1700, "ia": 0.0, "raro": true,
		"fx": {"cda_x": 1.12, "giro": -0.4, "top_x": 0.97}, "desc": "Tres cajas de diligencia sobre raíles, con sus señores de chistera, los baúles en el techo y el guarda detrás."},
	{"id": "remolque_tijera", "sec": "GASOLINA", "nombre": "Remolque mirador con turistas", "icono": "deposito", "max": 1, "base": 15500, "peso": 3000, "ia": 0.0, "raro": true,
		"fx": {"cda_x": 1.16, "giro": -0.5, "top_x": 0.96}, "desc": "Una tijera elevadora con cinco turistas chinos arriba, haciendo fotos a todo lo que se mueve. Parado sube hasta arriba del todo; corriendo se recoge, pero nunca del todo."},
	{"id": "vagon_1880", "sec": "GASOLINA", "nombre": "Vagón del Oeste de 1880", "icono": "deposito", "max": 1, "base": 13000, "peso": 4200, "ia": 0.0, "raro": true,
		"fx": {"cda_x": 1.2, "giro": -0.8, "top_x": 0.94}, "desc": "Todo de madera, con balconcillos, faroles, estufa y claraboya."},
	{"id": "vagon_1930", "sec": "GASOLINA", "nombre": "Vagón de gran lujo de 1930", "icono": "deposito", "max": 1, "base": 22000, "peso": 5600, "ia": 0.0, "raro": true,
		"fx": {"cda_x": 1.18, "giro": -0.8, "top_x": 0.94}, "desc": "Azul noche y crema, con mesas de mantel, cortinas de terciopelo y una lamparita en cada ventanilla. Poca gente, pero paga muy bien."},
	{"id": "vagon_1960", "sec": "GASOLINA", "nombre": "Vagón mirador de acero de 1960", "icono": "deposito", "max": 1, "base": 32000, "peso": 5200, "ia": 0.0, "raro": true,
		"fx": {"cda_x": 1.16, "giro": -0.8, "top_x": 0.95}, "desc": "Acero acanalado y una cúpula de cristal en el techo para ver el desierto desde arriba."},
	{"id": "remolque_barbacoa", "sec": "GASOLINA", "nombre": "La Barbacoa de Bob", "icono": "deposito", "max": 1, "base": 24000, "peso": 1900, "ia": 0.0, "raro": true,
		"fx": {"cda_x": 1.12, "giro": -0.4, "top_x": 0.97}, "desc": "Bob da la vuelta a las hamburguesas sin soltar la suya. Al que pasa cerca le vende una: 35 € para ti, y él frena."},
	{"id": "vagon_india", "sec": "GASOLINA", "nombre": "Vagón de la India, hora punta", "icono": "deposito", "max": 1, "base": 16000, "peso": 9800, "ia": 0.0, "raro": true,
		"fx": {"cda_x": 1.35, "giro": -0.9, "top_x": 0.93}, "desc": "72 plazas y van 400, casi ninguno con billete: no da dinero apenas. Con los golpes salen unos cuantos volando y vuelven a caer en su sitio. Si te quedas sin gasolina, se bajan y empujan."},
	{"id": "vagon_bala", "sec": "GASOLINA", "nombre": "Vagón de alta velocidad", "icono": "deposito", "max": 1, "base": 45000, "peso": 4800, "ia": 0.0, "raro": true,
		"fx": {"cda_x": 1.04, "giro": -0.7, "top_x": 0.99}, "desc": "El coche de cola de un tren moderno, con su morro afilado y la franja del color de tu coche. Casi no frena el aire y es el que más gente lleva."},
	{"id": "remolcador", "sec": "CARROCERÍA", "nombre": "Parachoques remolcador", "icono": "bajos", "max": 1, "base": 650, "peso": 70, "ia": 0.05, "raro": true,
		"fx": {"rampa": 1.0}, "desc": "Una cuña delante: si alcanzas a uno corriendo, lo levantas y sale despedido hacia atrás o a un lado."},
	# ---- RAREZAS DEL CHATARRERO
	{"id": "asiento_eyectable", "sec": "CHASIS", "nombre": "Asiento eyectable", "icono": "jaula", "max": 1, "base": 400, "peso": 15, "ia": 0.04, "raro": true,
		"fx": {"vuelco_x": 0.25, "eyectable": 1.0}, "desc": "Si vuelcas, sales disparado hacia arriba con el coche y caes ya de pie: sin perder tiempo volcado."},
	{"id": "bola_demolicion", "sec": "LOCURAS", "nombre": "Bola de demolición", "icono": "lastre", "max": 1, "base": 700, "peso": 400, "ia": 0.04, "raro": true,
		"fx": {"choque": 3.0, "umbral": 1.0, "cda_x": 1.1}, "desc": "Una grúa con su bola colgando. Al que tocas lo mandas lejos."},
	{"id": "radar_rally", "sec": "CHASIS", "nombre": "Radar de copiloto", "icono": "volante", "max": 1, "base": 300, "peso": 4, "ia": 0.04, "raro": true,
		"fx": {"giro": 0.3, "baile_x": 0.7}, "desc": "Te canta las curvas antes de verlas: el coche va más fino."},
	{"id": "iman", "sec": "CARROCERÍA", "nombre": "Imán de chatarrería", "icono": "carroceria", "max": 1, "base": 350, "peso": 90, "ia": 0.04, "raro": true,
		"fx": {"choque": 1.5, "premio_x": 1.1}, "desc": "Por el camino se le pega chatarra que luego vendes (+10 % de premio)."},
	{"id": "gatito", "sec": "CARROCERÍA", "nombre": "Gatito en el salpicadero", "icono": "carroceria", "max": 1, "base": 60, "peso": 3, "ia": 0.06, "raro": true,
		"fx": {"premio_x": 1.05, "baile_x": 0.9}, "desc": "Te relaja. Conduces mejor y en las fotos sales más simpático."},
	{"id": "ventilador", "sec": "AERO", "nombre": "Ventilador de granja", "icono": "carenado", "max": 1, "base": 220, "peso": 40, "ia": 0.04, "raro": true,
		"fx": {"frio": 2.0, "cda_x": 1.05}, "desc": "Un ventilador enorme apuntando al motor: casi imposible calentarlo."},
	{"id": "paneles_nave", "sec": "AERO", "nombre": "Paneles de nave espacial", "icono": "carenado", "max": 1, "base": 1200, "peso": 30, "ia": 0.03, "raro": true,
		"fx": {"cda_x": 0.8, "viento_x": 1.3}, "desc": "Chapa de una nave estrellada: corta el aire (−20 %), pero el viento te zarandea."},
	{"id": "rueda_gigante", "sec": "RUEDAS", "nombre": "Rueda de repuesto de camión", "icono": "rueda", "max": 1, "base": 120, "peso": 60, "ia": 0.04, "raro": true,
		"fx": {"blindaje": 0.8}, "desc": "Atada atrás como escudo: los golpes te hacen menos."},
	{"id": "ancla", "sec": "CHASIS", "nombre": "Ancla de barco", "icono": "lastre", "max": 1, "base": 180, "peso": 150, "ia": 0.04, "raro": true,
		"fx": {"freno_x": 3.0, "umbral": 0.8}, "desc": "Frenas como si tiraras el ancla. Porque la tiras."},
	{"id": "globo", "sec": "LOCURAS", "nombre": "Globo aerostático", "icono": "aleron", "max": 1, "base": 600, "peso": 50, "ia": 0.03, "raro": true,
		"fx": {"planeo": 0.6, "viento_x": 2.0, "salto": 0.3, "flota_globo": 4.0},
		"desc": "Atado al techo: en un salto, mantén el FRENO y flotas hasta 4 segundos. Con viento, a ver dónde acabas."},
	{"id": "confeti", "sec": "LOCURAS", "nombre": "Cañón de confeti", "icono": "torreta", "max": 1, "base": 250, "peso": 20, "ia": 0.04, "raro": true,
		"fx": {"premio_x": 1.25}, "desc": "Cada vez que adelantas, confeti. El público te adora: +25 % de premio."},
	{"id": "nevera", "sec": "CARROCERÍA", "nombre": "Mini nevera conectada al motor", "icono": "deposito", "max": 1, "base": 140, "peso": 25, "ia": 0.04, "raro": true,
		"fx": {"frio": 1.4, "premio_x": 1.05}, "desc": "Enfría el motor y las cervezas. Vendes alguna en meta."},
	{"id": "escoba", "sec": "LOCURAS", "nombre": "Escoba de bruja", "icono": "aleron", "max": 1, "base": 666, "peso": 5, "ia": 0.03, "raro": true,
		"fx": {"top_x": 1.06, "baile_x": 1.2}, "desc": "Nadie sabe cómo, pero corres un 6 % más. El coche va un poco nervioso."},
	{"id": "antena", "sec": "CARROCERÍA", "nombre": "Antena de radioaficionado", "icono": "carroceria", "max": 1, "base": 90, "peso": 8, "ia": 0.05, "raro": true,
		"fx": {"giro": 0.2, "premio_x": 1.05}, "desc": "Escuchas a los demás pilotos. Sabes por dónde ir."},
	{"id": "cama_elastica", "sec": "CHASIS", "nombre": "Muelles de cama elástica", "icono": "muelle", "max": 1, "base": 320, "peso": 30, "ia": 0.04, "raro": true,
		"fx": {"salto": 1.3, "bajos": 1.5}, "desc": "Cada bache es un trampolín. Saltas muchísimo."},
	{"id": "aceite_freir", "sec": "GASOLINA", "nombre": "Depósito de aceite de freír", "icono": "garrafa", "max": 1, "base": 100, "peso": 10, "ia": 0.05, "raro": true,
		"fx": {"consumo": 0.7, "humo": 3.0, "hp": -0.05}, "desc": "Biodiésel del bar de la esquina: gasta un 30 % menos y huele a churros."},
	{"id": "caja_negra", "sec": "CARROCERÍA", "nombre": "Caja negra de avión", "icono": "carroceria", "max": 1, "base": 450, "peso": 40, "ia": 0.03, "raro": true,
		"fx": {"blindaje": 0.7, "fuga_x": 0.6}, "desc": "Lo que sobrevive a todo: el coche aguanta mejor los golpes."},
	{"id": "organo", "sec": "LOCURAS", "nombre": "Escape de órgano de iglesia", "icono": "escape", "max": 1, "base": 380, "peso": 45, "ia": 0.04, "raro": true,
		"fx": {"humo": 2.0, "hp": 0.08, "premio_x": 1.08}, "desc": "Ocho tubos que suenan a misa. +8 % de potencia y la gente aplaude."},
	{"id": "rodillo", "sec": "LOCURAS", "nombre": "Rodillo de apisonadora", "icono": "bajos", "max": 1, "base": 480, "peso": 350, "ia": 0.04, "raro": true,
		"fx": {"choque": 2.0, "atasco_x": 0.5, "top_x": 0.85}, "desc": "Allana la arena delante de ti: casi no te atascas, pero vas más lento."},
	{"id": "dinosaurio", "sec": "LOCURAS", "nombre": "Dinosaurio hinchable", "icono": "carroceria", "max": 1, "base": 75, "peso": 6, "ia": 0.05, "raro": true,
		"fx": {"cda_x": 1.15, "premio_x": 1.12}, "desc": "Un T-Rex hinchable de tres metros en el techo. Frena con el aire, pero los niños lo adoran."},
	{"id": "bocina_barco", "sec": "LOCURAS", "nombre": "Bocina de transatlántico", "icono": "escape", "max": 1, "base": 210, "peso": 25, "ia": 0.04, "raro": true,
		"fx": {"choque": 1.3, "rebufo": 0.3}, "desc": "Los de delante se apartan del susto: te pegas a su rebufo y empujas mejor."},
	{"id": "cohete_botella", "sec": "LOCURAS", "nombre": "Cohetes de botella", "icono": "cohete", "max": 1, "base": 160, "peso": 8, "ia": 0.04, "raro": true,
		"fx": {"salida": 0.8, "humo": 1.5}, "desc": "Veinte cohetes de agua a presión: una salida brutal los primeros 4 segundos."},
	# ruedas que se arreglan solas al acabar cada carrera
	{"id": "autorreparacion", "sec": "RUEDAS", "nombre": "Ruedas autorreparables", "icono": "rueda", "max": 3, "base": 260, "peso": 5, "ia": 0.25,
		"desc": "Al acabar cada carrera las ruedas se arreglan solas: 35 % por nivel (a nivel 3, como nuevas)."},
	# NITRO: sección nueva, todo sale en la chatarrería. Botón de NITRO en carrera: 3 s por carga
	{"id": "nitro_botella", "sec": "NITRO", "nombre": "Botella de nitro", "icono": "deposito", "max": 1, "base": 900, "peso": 12, "ia": 0.1, "raro": true,
		"excluye": ["nitro_doble", "nitro_carreras"], "fx": {"nitro": 0.20, "nitro_cargas": 1.0},
		"desc": "Botón NITRO: +20 % de rendimiento durante 3 segundos. 1 carga por carrera."},
	{"id": "nitro_doble", "sec": "NITRO", "nombre": "Nitro de doble botella", "icono": "deposito", "max": 1, "base": 1700, "peso": 22, "ia": 0.08, "raro": true,
		"excluye": ["nitro_botella", "nitro_carreras"], "fx": {"nitro": 0.25, "nitro_cargas": 2.0},
		"desc": "Botón NITRO: +25 % durante 3 segundos. 2 cargas por carrera."},
	{"id": "nitro_carreras", "sec": "NITRO", "nombre": "Nitro de carreras ilegales", "icono": "deposito", "max": 1, "base": 3000, "peso": 30, "ia": 0.06, "raro": true,
		"excluye": ["nitro_botella", "nitro_doble"], "fx": {"nitro": 0.30, "nitro_cargas": 3.0},
		"desc": "Botón NITRO: +30 % durante 3 segundos. 3 cargas por carrera. Llamarada azul incluida."},
	# avión: carísimas y casi nunca salen (1-2 %)
	{"id": "alas_avion", "sec": "AERO", "nombre": "Alas de avión", "icono": "aleron", "max": 1, "base": 6500, "peso": 140, "ia": 0.02, "raro": true,
		"muy_raro": true, "prob": 0.02, "fx": {"planeo": 1.0, "aire_giro": 1.6, "cda_x": 1.12},
		"desc": "Alas de verdad: en los saltos planeas muchísimo y giras en el aire como un avión."},
	{"id": "kit_avioneta", "sec": "AERO", "nombre": "Kit de avioneta (hélice y cola)", "icono": "aleron", "max": 1, "base": 9500, "peso": 210, "ia": 0.02, "raro": true,
		"muy_raro": true, "prob": 0.012, "fx": {"planeo": 1.2, "aire_giro": 2.0, "vuelo": 5.0, "hp": 0.1, "cda_x": 1.15},
		"desc": "Hélice delante, alas y cola. En un salto, con el gas pisado, VUELAS hasta 5 segundos por salto."},
	# cañón propulsor: hiper raro (0,8 %). Para el coche de velocidad punta
	{"id": "canon_propulsor", "sec": "LOCURAS", "nombre": "Cañón propulsor", "icono": "cohete", "max": 1, "base": 16000, "peso": 380, "ia": 0.0, "raro": true,
		"muy_raro": true, "prob": 0.008, "fx": {"hp": 0.9, "top_x": 1.2, "consumo": 2.4, "humo": 3.0, "calor": 1.3, "salida": 1.2},
		"desc": "Un cañón de barco atornillado detrás que escupe fuego como un cohete: +90 % de potencia, +20 % de punta y un cañonazo en cada salida. Bebe como un camión."},
	{"id": "remolque_cohete", "sec": "LOCURAS", "nombre": "Remolque aeroespacial", "icono": "deposito", "max": 1, "base": 7500, "peso": 900, "ia": 0.0, "raro": true,
		"fx": {"cda_x": 1.1, "giro": -0.4}, "cacharro": {"usos": -1, "espera": 0.4},
		"desc": "Un cohete de verdad enganchado detrás. Botón CACHARRO: lo enciendes y sales disparado, pero se bebe el depósito entero en 7 segundos (otra pulsación lo apaga). A la espalda del robot gigante hace de mochila: despega y vuela."},
	# gancho: rarísimo (1 %). Botón GANCHO: engancha al de delante y vas a rebufo pegado a él
	{"id": "gancho", "sec": "LOCURAS", "nombre": "Gancho con cadena", "icono": "tecnico", "max": 1, "base": 4500, "peso": 60, "ia": 0.0, "raro": true,
		"muy_raro": true, "prob": 0.01, "fx": {"gancho": 1.0},
		"desc": "Botón GANCHO: dispara la cadena al coche que tengas delante (hasta 40 m) y te quedas enganchado detrás, a su velocidad, hasta 8 s. Otra pulsación te suelta."},
	{"id": "alas_propulsor", "sec": "AERO", "nombre": "Alas con reactores", "icono": "aleron", "max": 1, "base": 12000, "peso": 260, "ia": 0.0, "raro": true,
		"muy_raro": true, "prob": 0.02, "excluye": ["alas_avion", "kit_avioneta"], "fx": {"planeo": 1.6, "aire_giro": 2.2, "vuelo_libre": 1.0, "cda_x": 1.15},
		"desc": "Alas con dos reactores: tras cualquier salto VUELAS sin límite mientras pises el gas y giras en el aire. En el aire gasta 10 veces más combustible."},
	{"id": "cabrestante", "sec": "CHASIS", "nombre": "Cabrestante", "icono": "tecnico", "max": 1, "base": 1400, "peso": 70, "ia": 0.06,
		"fx": {"cabrestante": 1.0}, "desc": "Si te atascas en arena, barro o una cuesta, el cabrestante tira de ti: te saca casi en el acto."},
	{"id": "pala_excavadora", "sec": "CARROCERÍA", "nombre": "Pala excavadora delantera", "icono": "bajos", "max": 1, "base": 2200, "peso": 420, "ia": 0.04,
		"excluye": ["pala"], "fx": {"choque": 3.5, "dano": 1.5, "cda_x": 1.3},
		"desc": "Una pala de excavadora en el morro: apartas rivales y público como si fueran cajas. Pesa y frena con el aire."},
	{"id": "placa_dinamo", "sec": "GASOLINA", "nombre": "Placa solar con dinamo", "icono": "deposito", "max": 1, "base": 2600, "peso": 45, "ia": 0.04,
		"fx": {"solar": 0.05, "dinamo": 1.0}, "desc": "Placas en el techo y una dinamo en las ruedas: al sol y a buena velocidad recuperas parte de lo que gastas (gasolina o batería)."},
	{"id": "ancla_arena", "sec": "CHASIS", "nombre": "Ancla de arena", "icono": "lastre", "max": 1, "base": 900, "peso": 60, "ia": 0.03,
		"fx": {"ancla_giro": 1.0}, "desc": "Frenando a fondo, clava un ancla en la arena por dentro de la curva: el coche pivota en seco. Ideal al borde del precipicio."},
	# eléctrico: baterías en vez de gasolina
	{"id": "pack_electrico", "sec": "GASOLINA", "nombre": "Pack Eléctrico", "icono": "deposito", "max": 1, "base": 1500, "peso": 90, "ia": 0.05, "raro": true,
		"excluye": ["pack_carbon", "pack_vapor"], "fx": {"electrico": 1.0},
		"desc": "Baterías en vez de gasolina: pesan la mitad y duran bastante más, pero el motor sufre y se rompe antes."},
	# ---- COSAS DE CASA (chatarrería). Las que llevan "cacharro" se usan con el botón CACHARRO y solo cabe una montada:
	# usos = veces por carrera (-1 = las que quieras), espera = segundos entre usos
	{"id": "tostadora", "sec": "ARMAS", "nombre": "Tostadora catapulta", "icono": "tostadora", "max": 1, "base": 900, "peso": 12, "ia": 0.02, "raro": true,
		"cacharro": {"usos": -1, "espera": 4.5}, "fx": {"calor": 1.05},
		"desc": "Botón CACHARRO: dispara dos tostadas quemadas al de delante. Al que le dan se le pegan en el parabrisas: pierde velocidad y no ve. Se vuelve a cargar sola."},
	{"id": "olla", "sec": "ARMAS", "nombre": "Olla exprés", "icono": "olla", "max": 1, "base": 1100, "peso": 18, "ia": 0.02, "raro": true,
		"cacharro": {"usos": -1, "espera": 0.5}, "fx": {"bajos": 1.0},
		"desc": "Mientras aceleras coge presión. Botón CACHARRO: la sueltas toda y SALTAS (cuanta más presión, más alto y más lejos). Si la dejas pitando al rojo 3 segundos, revienta y a ver dónde caes."},
	{"id": "microondas", "sec": "ARMAS", "nombre": "Microondas sin puerta", "icono": "microondas", "max": 1, "base": 1600, "peso": 25, "ia": 0.02, "raro": true,
		"cacharro": {"usos": 3, "espera": 8.0}, "fx": {},
		"desc": "Sale en las CAJAS de la carrera (solo las ves tú; al tocar una te sale uno al azar de los que lleves puestos): ¡DING! Todos los motores a 30 m se apagan 2 segundos y medio. El tuyo aguanta, pero se calienta."},
	{"id": "roomba", "sec": "ARMAS", "nombre": "Robot aspirador asesino", "icono": "roomba", "max": 1, "base": 1500, "peso": 15, "ia": 0.02, "raro": true,
		"cacharro": {"usos": 3, "espera": 5.0}, "fx": {},
		"desc": "Botón CACHARRO: sueltas el robot, persigue él solito al de delante y le muerde una rueda hasta reventarla. 3 robots por carrera."},
	{"id": "vater", "sec": "ARMAS", "nombre": "Váter con cisterna a presión", "icono": "vater", "max": 1, "base": 1300, "peso": 40, "ia": 0.02, "raro": true,
		"cacharro": {"usos": 5, "espera": 5.0}, "fx": {"umbral": 0.3},
		"desc": "Botón CACHARRO: tiras de la cadena. El chorro te empuja hacia delante y deja un charco detrás donde patinan los que vienen. 5 tirones por carrera."},
	{"id": "tendedero", "sec": "ARMAS", "nombre": "Tendedero de la abuela", "icono": "tendedero", "max": 1, "base": 800, "peso": 10, "ia": 0.02, "raro": true,
		"cacharro": {"usos": 5, "espera": 3.5}, "fx": {"viento_x": 1.1},
		"desc": "Botón CACHARRO: sueltas la colada. A los que llevas detrás les tapa el parabrisas una braga gigante y van a ciegas 3 segundos. 5 prendas por carrera."},
	{"id": "piano", "sec": "ARMAS", "nombre": "Piano de pared", "icono": "piano", "max": 1, "base": 1900, "peso": 280, "ia": 0.02, "raro": true,
		"cacharro": {"usos": 1, "espera": 1.0}, "fx": {"umbral": -0.5, "premio_x": 1.05},
		"desc": "280 kg de piano en el techo. Botón CACHARRO: lo tiras. Rueda por la pista dando la nota y al que se lo come lo manda a volar. Y tú, 280 kg más ligero el resto de la carrera."},
	{"id": "extintor", "sec": "ARMAS", "nombre": "Extintores de la comunidad", "icono": "extintor", "max": 1, "base": 750, "peso": 22, "ia": 0.02, "raro": true,
		"cacharro": {"usos": 3, "espera": 5.0}, "fx": {},
		"desc": "Botón CACHARRO: los vacías hacia atrás. Enfría el motor de golpe, te empuja 2 segundos como un cohete y deja una nube blanca. 3 cargas por carrera."},
	# ---- PODERES: un botón y pasa algo gordo
	{"id": "levadura", "sec": "LOCURAS", "nombre": "Levadura de coche", "icono": "levadura", "max": 1, "base": 9000, "peso": 6, "ia": 0.0, "raro": true,
		"cacharro": {"usos": 2, "espera": 16.0}, "fx": {},
		"desc": "Sale en las CAJAS de la carrera (solo las ves tú; al tocar una te sale uno al azar de los que lleves puestos): el coche se hincha hasta hacerse gigante durante 8 segundos y aplasta a todo el que pisa."},
	{"id": "sabana", "sec": "LOCURAS", "nombre": "Sábana de fantasma", "icono": "sabana", "max": 1, "base": 7000, "peso": 3, "ia": 0.0, "raro": true,
		"cacharro": {"usos": 3, "espera": 12.0}, "fx": {},
		"desc": "Sale en las CAJAS de la carrera (solo las ves tú; al tocar una te sale uno al azar de los que lleves puestos): te echas la sábana por encima y eres un fantasma 7 segundos. Atraviesas a los demás y ninguna arma te hace nada."},
	{"id": "cambiazo", "sec": "LOCURAS", "nombre": "El cambiazo", "icono": "cambiazo", "max": 1, "base": 12000, "peso": 5, "ia": 0.0, "raro": true,
		"cacharro": {"usos": 3, "espera": 9.0}, "fx": {},
		"desc": "Sale en las CAJAS de la carrera (solo las ves tú; al tocar una te sale uno al azar de los que lleves puestos): te cambias de sitio con el rival más adelantado que tengas a menos de 700 metros. Él aparece donde estabas tú."},
	{"id": "martillo", "sec": "LOCURAS", "nombre": "Martillo sísmico", "icono": "martillo", "max": 1, "base": 8000, "peso": 60, "ia": 0.0, "raro": true,
		"cacharro": {"usos": 4, "espera": 7.0}, "fx": {},
		"desc": "Sale en las CAJAS de la carrera (solo las ves tú; al tocar una te sale uno al azar de los que lleves puestos): sale un mazo gigante del techo, pega en el suelo y todos los que estén a menos de 58 metros salen volando."},
	{"id": "meteorito", "sec": "LOCURAS", "nombre": "Mando de meteoritos", "icono": "meteorito", "max": 1, "base": 11000, "peso": 4, "ia": 0.0, "raro": true,
		"cacharro": {"usos": 2, "espera": 15.0}, "fx": {},
		"desc": "Sale en las CAJAS de la carrera (solo las ves tú; al tocar una te sale uno al azar de los que lleves puestos): le cae un meteorito encima al que vaya primero, y a todos los que tenga cerca. Si el primero eres tú, le cae al segundo."},
	{"id": "frio", "sec": "LOCURAS", "nombre": "Ola de frío", "icono": "frio", "max": 1, "base": 8500, "peso": 12, "ia": 0.0, "raro": true,
		"cacharro": {"usos": 3, "espera": 10.0}, "fx": {},
		"desc": "Sale en las CAJAS de la carrera (solo las ves tú; al tocar una te sale uno al azar de los que lleves puestos): congela a todos los que tengas a menos de 42 metros. Se quedan metidos en un cubito de hielo, sin gas, sin freno y sin volante, 3,5 segundos."},
	{"id": "batidora", "sec": "ARMAS", "nombre": "Batidora de vaso", "icono": "batidora", "max": 1, "base": 1000, "peso": 14, "ia": 0.02, "raro": true,
		"cacharro": {"usos": -1, "espera": 0.0}, "fx": {},
		"desc": "¡MACHACA el botón CACHARRO! Cuanto más rápido pulses, más bate y más corre el coche (hasta +45 % de potencia). Si te pasas, el motor se calienta."},
	{"id": "colchon_casa", "sec": "ARMAS", "nombre": "Colchones de matrimonio", "icono": "colchon", "max": 1, "base": 850, "peso": 45, "ia": 0.02, "raro": true,
		"fx": {"rebota": 1.0, "blindaje": 0.35, "choque": 1.4, "cda_x": 1.08},
		"desc": "Uno delante y otro detrás. Los choques no te hacen nada: REBOTAS. Si te dan por detrás, sales disparado hacia delante; contra las paredes, como una pelota."},
	{"id": "tabla_planchar", "sec": "ARMAS", "nombre": "Tablas de planchar", "icono": "plancha", "max": 1, "base": 950, "peso": 16, "ia": 0.02, "raro": true,
		"fx": {"surf": 1.0, "atasco_x": 0.6},
		"desc": "Surf de dunas: cuesta abajo por la arena no frenas nada y cada bajada te da un empujón que te dura unos segundos. Busca las dunas grandes."},
	{"id": "despertador", "sec": "ARMAS", "nombre": "Despertador de campanas", "icono": "despertador", "max": 1, "base": 1200, "peso": 5, "ia": 0.02, "raro": true,
		"fx": {"despierta": 1.0},
		"desc": "Suena cuando quedan 12 segundos: ¡RIIIIING! Hasta la meta corres con +60 % de potencia y un 12 % más de punta. Guárdate gasolina."},
	{"id": "aspiradora", "sec": "ARMAS", "nombre": "Aspirador de gasolina", "icono": "aspiradora", "max": 1, "base": 1050, "peso": 18, "ia": 0.02, "raro": true,
		"fx": {"aspira": 1.0, "rebufo": 0.15},
		"desc": "Pégate detrás de otro (menos de 9 m) y le chupas la gasolina del depósito: la que él pierde, tú la ganas."},
]


## Suma de los efectos de todas las piezas con "fx" (mejoras de una pieza y piezas de motor)
const FX_SUMA := ["hp", "susp", "umbral", "dep_l", "carga", "planeo", "giro", "bajos", "salto", "rebufo", "salida",
	"regen", "fiab", "solar", "aire_giro", "luz_gasto", "luz_ancha", "carbon", "vapor", "rampa",
	"nitro", "nitro_cargas", "vuelo", "electrico", "gancho", "vuelo_libre", "cabrestante", "dinamo", "ancla_giro", "flota_globo", "distrae", "eyectable",
	"rebota", "surf", "despierta", "aspira", "para", "estela"]


func locuras_fx(cfg: Dictionary) -> Dictionary:
	var fx := {}
	for k in FX_SUMA:
		fx[k] = 0.0
	fx["luz"] = 0.5          # los faros de serie, casi fundidos
	for k in ["consumo", "humo", "calor", "cda_x", "arena_x", "duro_x", "viento_x", "choque", "dano", "top_x", "baile_x",
			"desgaste_x", "atasco_x", "frio", "freno_x", "blindaje", "fuga_x", "repostar_x", "cambio_x", "premio_x", "vuelco_x"]:
		fx[k] = 1.0
	var listas: Array = []
	var niv: Dictionary = cfg.get("niv", {})
	if not _idx.has("con_fx"):
		_idx["con_fx"] = NIVELES.filter(func(x): return x.has("fx"))
	var fila_r := remolques(cfg) if niv.size() > 0 else []
	for n in _idx["con_fx"]:
		if int(niv.get(n["id"], 0)) > 0:
			var kr := fila_r.find(n["id"])
			if kr > 0:
				# el primer remolque estorba entero; los de detrás van a su rebufo y se notan menos
				var ex := 1.0 / (1.0 + 0.6 * kr)
				var fr := {}
				for q in (n["fx"] as Dictionary).keys():
					fr[q] = float(n["fx"][q]) * ex if q in FX_SUMA and q != "dep_l" else (float(n["fx"][q]) if q in FX_SUMA else pow(float(n["fx"][q]), ex))
				listas.append(fr)
				continue
			listas.append(n["fx"])
	for s in cfg.get("slots", []):
		if s != "":
			var pz := pieza(s)
			if pz.has("fx"):
				listas.append(pz["fx"])
	for e: Dictionary in listas:
		for k in e.keys():
			if k == "luz":
				fx[k] = maxf(float(fx[k]), float(e[k]))
			elif k in FX_SUMA:
				fx[k] = float(fx.get(k, 0.0)) + float(e[k])
			else:
				fx[k] = float(fx.get(k, 1.0)) * float(e[k])
	return fx

const RUEDAS := [
	{"id": "serie", "nombre": "De serie gastadas", "duro": 0.8, "arena": 0.7, "desgaste": 1.4, "vel": 90.0,
		"peso": 9, "precio": 25, "desc": "Lisas como una bola de billar."},
	{"id": "mixtas", "nombre": "Mixtas", "duro": 1.0, "arena": 0.9, "desgaste": 1.0, "vel": 160.0, "peso": 11,
		"precio": 120, "desc": "Para todo, sin destacar en nada."},
	{"id": "taco", "nombre": "Taco de arena", "duro": 0.9, "arena": 1.25, "desgaste": 1.1, "vel": 140.0, "peso": 13,
		"precio": 220, "desc": "Muerden la arena blanda."},
	{"id": "balonas", "nombre": "Balonas de duna", "duro": 0.85, "arena": 1.5, "desgaste": 0.9, "vel": 120.0,
		"peso": 16, "precio": 450, "desc": "Flotan sobre el fesh-fesh. Lentas."},
	{"id": "rally", "nombre": "Rally de gravilla", "duro": 1.2, "arena": 1.0, "desgaste": 1.0, "vel": 250.0,
		"peso": 10, "precio": 600, "desc": "Rápidas en pista dura."},
	{"id": "dakar", "nombre": "Competición Dakar", "duro": 1.25, "arena": 1.35, "desgaste": 0.8, "vel": 380.0,
		"peso": 12, "precio": 1500, "desc": "Las buenas de verdad."},
	{"id": "carretilla", "nombre": "Ruedas de carretilla", "duro": 0.6, "arena": 0.45, "desgaste": 1.8, "vel": 70.0,
		"peso": 2, "precio": 5, "desc": "Cinco euros el juego. Diminutas, se pinchan con mirarlas y en la arena te hundes."},
	{"id": "tractor", "nombre": "Ruedas de tractor", "duro": 0.8, "arena": 1.6, "desgaste": 0.6, "vel": 100.0, "barro": 0.5,
		"peso": 45, "precio": 700, "desc": "Tacos como ladrillos: suben cualquier duna. A más de 100 km/h se deshacen."},
	{"id": "record", "nombre": "De récord de velocidad", "duro": 1.3, "arena": 0.8, "desgaste": 1.3, "vel": 540.0,
		"peso": 10, "precio": 4000, "desc": "Aguantan 500 km/h. En arena, un horror."},
	{"id": "avion", "nombre": "Ruedas de avioneta", "duro": 1.0, "arena": 1.1, "desgaste": 0.5, "vel": 300.0,
		"peso": 20, "precio": 700, "raro": true, "desc": "Duran muchísimo. Pesan."},
	{"id": "macizas", "nombre": "Macizas de carretilla", "duro": 0.7, "arena": 0.6, "desgaste": 0.05, "vel": 70.0,
		"peso": 14, "precio": 60, "raro": true, "desc": "No se gastan nunca. No corren nada."},
	{"id": "clavos_nieve", "nombre": "Clavos de hielo", "duro": 1.1, "arena": 1.0, "desgaste": 1.6, "vel": 150.0,
		"peso": 12, "precio": 260, "desc": "Clavos metálicos: agarran en duro y se gastan rápido."},
	{"id": "slicks", "nombre": "Slicks de Fórmula 1", "duro": 1.5, "arena": 0.5, "desgaste": 1.4, "vel": 420.0,
		"peso": 9, "precio": 2600, "raro": true, "desc": "Lisas como un plato: en pista dura son una barbaridad. En arena, patinaje artístico."},
	{"id": "estrechas", "nombre": "Estrechas de 2CV", "duro": 0.85, "arena": 1.1, "desgaste": 1.0, "vel": 130.0,
		"peso": 6, "precio": 60, "desc": "Finas como galletas: cortan la arena y pesan poco."},
	{"id": "recauchutadas", "nombre": "Recauchutadas", "duro": 0.9, "arena": 0.85, "desgaste": 2.0, "vel": 140.0,
		"peso": 10, "precio": 40, "desc": "Baratas de verdad. Se deshacen enseguida."},
	{"id": "all_terrain", "nombre": "All terrain", "duro": 1.05, "arena": 1.15, "desgaste": 0.9, "vel": 200.0,
		"peso": 13, "precio": 380, "desc": "Buenas en todo y duran."},
	{"id": "balon_playa", "nombre": "Balones de playa", "duro": 0.5, "arena": 1.9, "desgaste": 2.5, "vel": 90.0,
		"peso": 3, "precio": 120, "raro": true, "desc": "Flotan en la arena como nadie. En duro botan como pelotas."},
	{"id": "oruga", "nombre": "Orugas de tanque", "duro": 1.4, "arena": 1.9, "desgaste": 0.4, "vel": 400.0, "visual": "oruga", "top_x": 0.7, "barro": 0.35,
		"peso": 70, "precio": 1400, "raro": true, "desc": "Agarre brutal en todo terreno. Pesan una tonelada y la punta baja un 30 %."},
	{"id": "radios_clasicas", "nombre": "De radios de 1931", "duro": 1.2, "arena": 1.3, "desgaste": 0.7, "vel": 190.0, "visual": "radios",
		"consumo_x": 0.88, "peso": 8, "precio": 950, "raro": true, "desc": "Altas y finas, con radios de alambre color crema. Agarran mucho, pesan poco y el coche gasta un 12 % menos."},
	{"id": "carruaje", "nombre": "Ruedas de carruaje medieval", "duro": 0.75, "arena": 0.6, "desgaste": 2.4, "vel": 120.0, "visual": "carruaje",
		"peso": 5, "precio": 220, "raro": true, "desc": "Madera y radios: ligeras y altísimas, pero frágiles y patinan."},
	{"id": "pinchos_lado", "nombre": "Ruedas con pinchos laterales", "duro": 1.0, "arena": 1.0, "desgaste": 1.0, "vel": 160.0, "visual": "pinchos", "pincha": true,
		"peso": 25, "precio": 900, "raro": true, "desc": "Al que rozas de lado le revientas la rueda casi al momento. Pesan bastante."},
	{"id": "cadenas", "nombre": "Ruedas con cadenas", "duro": 1.0, "arena": 0.95, "desgaste": 0.45, "vel": 150.0, "visual": "cadenas", "barro": 0.25,
		"peso": 22, "precio": 300, "raro": true, "desc": "Aquí no hay nieve. Pesan y duran el doble. En el PANTANO no se atascan casi nada."},
	{"id": "sin_ruedas", "nombre": "Sin ruedas (coche del futuro)", "duro": 1.0, "arena": 1.0, "desgaste": 0.0, "vel": 600.0, "visual": "ninguna",
		"consumo_x": 1.25, "muy_raro": true, "peso": 0, "precio": 3000, "raro": true,
		"desc": "Toberas de fuego por debajo y ni una rueda: nada que pinchar ni que pesar. Gasta un 25 % más."},
	{"id": "oruga_gigante", "nombre": "Orugas gigantes", "duro": 1.6, "arena": 2.3, "desgaste": 0.3, "vel": 360.0, "visual": "oruga_g", "top_x": 0.6, "barro": 0.25,
		"peso": 150, "precio": 2600, "raro": true, "desc": "Orugas de excavadora minera. Agarre absurdo en todo, pesan muchísimo y la punta baja un 40 %."},
	{"id": "oruga_ligera", "nombre": "Orugas ligeras de goma", "duro": 1.25, "arena": 1.7, "desgaste": 0.5, "vel": 330.0, "visual": "oruga", "top_x": 0.9,
		"barro": 0.4, "peso": 45, "precio": 1400, "raro": true, "desc": "Orugas de goma de máquina pequeña: buen agarre, poco peso y casi sin perder punta."},
	{"id": "oruga_trepadora", "nombre": "Orugas trepadoras", "duro": 2.2, "arena": 2.8, "desgaste": 0.35, "vel": 300.0, "visual": "oruga_t", "top_x": 0.65,
		"trepa": true, "barro": 0.2, "peso": 120, "precio": 3400, "raro": true,
		"desc": "Rueda enorme detrás y pequeña delante, con tacos de acero: agarre brutal. Sube cuestas casi verticales y paredes que pararían a cualquiera."},
	{"id": "engranajes", "nombre": "Ruedas engranaje", "duro": 1.3, "arena": 1.6, "desgaste": 0.3, "vel": 280.0, "visual": "engranaje",
		"peso": 40, "precio": 1500, "desc": "Ruedas de acero con dientes como un engranaje: muerden en arena y piedra y casi no se gastan. Pensadas para el chasis de moto alta."},
	{"id": "lunar", "nombre": "Ruedas lunares de malla", "duro": 1.05, "arena": 2.0, "desgaste": 0.12, "vel": 280.0, "visual": "r_lunar", "barro": 0.4,
		"peso": 5, "precio": 5200, "raro": true, "desc": "Alambre trenzado con zapatas de titanio, como las de un vehículo de exploración. No llevan aire, casi no pesan ni se gastan y la arena blanda ni la notan."},
	{"id": "panal", "nombre": "Ruedas de panal sin aire", "duro": 1.45, "arena": 1.25, "desgaste": 0.3, "vel": 480.0, "visual": "r_panal",
		"peso": 11, "precio": 7800, "raro": true, "desc": "Por dentro no hay aire, hay un panal de goma que se dobla y vuelve. Agarran en duro como pocas, aguantan 480 km/h y duran el triple."},
	{"id": "palas", "nombre": "Ruedas de palas", "duro": 0.75, "arena": 2.5, "desgaste": 0.7, "vel": 230.0, "visual": "r_palas", "barro": 0.12,
		"peso": 24, "precio": 3600, "raro": true, "desc": "Una noria de goma en cada esquina: cavan y escupen arena por detrás. Imbatibles en dunas y en barro; en suelo duro traquetean."},
	{"id": "tren", "nombre": "Ruedas de tren", "duro": 1.35, "arena": 0.35, "desgaste": 0.08, "vel": 600.0, "visual": "tren", "top_x": 1.15,
		"peso": 60, "precio": 1800, "raro": true, "desc": "Acero macizo con pestaña: +15 % de punta y no se gastan. En la arena blanda se hunden."},
	{"id": "arana", "nombre": "Patas de araña", "duro": 2.4, "arena": 2.9, "desgaste": 0.0, "vel": 900.0, "visual": "arana", "arana": true,
		"trepa": true, "barro": 0.05, "consumo_x": 0.5, "peso": 90, "precio": 48000, "raro": true,
		"desc": "Fuera ruedas: ocho patas peludas. Suben por cualquier sitio, paredes de roca incluidas, sin perder velocidad ni volcar, y el coche gasta la mitad. Ni se pinchan ni se gastan."},
	{"id": "colchon", "nombre": "Falda de aerodeslizador", "duro": 0.6, "arena": 1.7, "desgaste": 0.0, "vel": 300.0, "visual": "falda",
		"flota": true, "consumo_x": 1.3, "peso": 0, "precio": 2400, "raro": true,
		"desc": "Aerodeslizador de tierra: va sobre un colchón de aire. Ni se atasca ni le afecta el agua, pero derrapa como un jabón y gasta un 30 % más."},
]

## Piezas que se pueden quitar con el "técnico sin licencia" (kg que se ahorran)
const QUITABLES := [
	{"id": "asiento", "nombre": "Asiento del copiloto", "kg": 22, "desc": "Nadie va a venir contigo."},
	{"id": "traseros", "nombre": "Asientos traseros", "kg": 35, "desc": "Fuera."},
	{"id": "insonorizacion", "nombre": "Insonorización", "kg": 40, "desc": "Se oye todo. Mejor."},
	{"id": "salpicadero", "nombre": "Salpicadero", "kg": 15, "desc": "¿Para qué quieres la radio?"},
	{"id": "cristales", "nombre": "Cristales", "kg": 28, "desc": "Te va a entrar arena hasta en el alma."},
	{"id": "puertas", "nombre": "Puertas", "kg": 70, "estab": -0.4, "desc": "−70 kg, pero el coche se retuerce."},
	{"id": "capo", "nombre": "Capó", "kg": 18, "desc": "El motor al aire."},
	{"id": "paragolpes", "nombre": "Paragolpes", "kg": 24, "bajos": -0.5, "desc": "Los golpes duelen más."},
	{"id": "techo", "nombre": "Techo", "kg": 50, "estab": 0.3, "cda": 0.05, "desc": "Centro de gravedad más bajo, más resistencia al aire."},
	{"id": "chasis", "nombre": "Chasis aligerado", "kg": 110, "estab": -0.3, "bajos": -1.5, "desc": "−110 kg. Los aterrizajes lo doblan."},
]

const ARMAS := [
	{"id": "alfombra_pinchos", "nombre": "Alfombra de pinchos", "icono": "torreta", "municion": 5, "peso": 20, "precio": 1800,
		"desc": "Pulsa ARMA: sueltas detrás una tira de pinchos. Al que la pisa se le revientan dos ruedas."},
	{"id": "cortina_humo", "nombre": "Cortina de humo", "icono": "torreta", "municion": 4, "peso": 25, "precio": 1500,
		"desc": "Pulsa ARMA: sueltas una nube negra enorme detrás. El que entra no ve nada y da bandazos unos segundos."},
	{"id": "clavos", "nombre": "Torreta de clavos", "icono": "torreta", "municion": 20, "peso": 25, "precio": 1500,
		"desc": "Mantén el botón ARMA: dispara al de delante. Al que le da pierde velocidad."},
	{"id": "perfora", "nombre": "Torreta perforadepósitos", "icono": "torreta", "municion": 20, "peso": 25,
		"precio": 1800, "desc": "Mantén el botón ARMA: cada impacto le quita gasolina."},
	{"id": "minas", "nombre": "Minas", "icono": "mina", "municion": 5, "peso": 15, "precio": 1200,
		"desc": "El botón ARMA suelta una mina detrás. El que la pisa sale volando."},
	{"id": "bombas", "nombre": "Bombas", "icono": "bomba_arma", "municion": 5, "peso": 20, "precio": 2000,
		"desc": "El botón ARMA lanza una bomba hacia delante que estalla al caer."},
	{"id": "escopeta", "nombre": "Escopeta de sal", "icono": "torreta", "municion": 20, "peso": 18, "precio": 1300,
		"desc": "Mantén el botón: dispara al de delante. Al que le da se le va el coche de lado."},
	{"id": "arpon", "nombre": "Arpón ballenero", "icono": "torreta", "municion": 20, "peso": 30, "precio": 1900,
		"desc": "Mantén el botón: engancha al de delante y le frena en seco."},
	{"id": "aceite", "nombre": "Mancha de aceite", "icono": "mina", "municion": 5, "peso": 15, "precio": 1100,
		"desc": "Suelta aceite detrás: el que pasa por encima trompea."},
	{"id": "cohetes", "nombre": "Lanzacohetes", "icono": "bomba_arma", "municion": 4, "peso": 25, "precio": 2400,
		"desc": "Un cohete recto hacia delante que estalla al chocar."},
	# absurdas: salen en la chatarrería mucho más que las de verdad
	{"id": "vacas", "nombre": "Lanzavacas", "icono": "torreta", "municion": 6, "peso": 70, "precio": 1600, "loca": true,
		"desc": "Un cañón de circo que dispara vacas. Van botando y mugiendo, y al que le cae una lo manda por los aires."},
	{"id": "gallinas", "nombre": "Gallinero furioso", "icono": "torreta", "municion": 5, "peso": 25, "precio": 1300, "loca": true,
		"desc": "Cada disparo suelta tres gallinas que persiguen a los de delante. A picotazos los frenan y los vuelven locos."},
	{"id": "tartas", "nombre": "Catapulta de tartas", "icono": "torreta", "municion": 14, "peso": 20, "precio": 1100, "loca": true,
		"desc": "Tarta de nata en todo el parabrisas del de delante: unos segundos sin ver nada."},
	{"id": "guante", "nombre": "Guante de boxeo con muelle", "icono": "torreta", "municion": 12, "peso": 45, "precio": 1700, "loca": true,
		"desc": "Sale disparado del morro 9 metros y vuelve. Al que pilla lo lanza de un derechazo."},
	{"id": "yunque", "nombre": "Yunque del cielo", "icono": "torreta", "municion": 5, "peso": 60, "precio": 2200, "loca": true,
		"desc": "Le cae un yunque encima al de delante y lo deja como una tortilla: aplastado y lento 5 segundos."},
	{"id": "encoge", "nombre": "Rayo encogedor", "icono": "torreta", "municion": 6, "peso": 25, "precio": 2400, "loca": true,
		"desc": "Encoge al de delante a menos de la mitad durante 8 segundos. En pequeñito corre mucho menos."},
	{"id": "agujero", "nombre": "Agujero negro de bolsillo", "icono": "torreta", "municion": 3, "peso": 15, "precio": 3200, "loca": true,
		"desc": "Lo tiras delante y se abre: chupa a todos los de alrededor 4 segundos y luego los escupe."},
	{"id": "disco", "nombre": "Bola de discoteca", "icono": "torreta", "municion": 4, "peso": 20, "precio": 1800, "loca": true,
		"desc": "Se queda flotando con sus luces y todo el que está debajo se pone a bailar y dar vueltas."},
	{"id": "rayo", "nombre": "Bobina de Tesla", "icono": "torreta", "municion": 10, "peso": 40, "precio": 2100, "loca": true,
		"desc": "Un rayo que salta a los tres rivales más cercanos: calambrazo y media velocidad fuera."},
	# las que traen de serie algunos vehículos (no se venden)
	{"id": "canon_75", "nombre": "Cañón de 75 mm", "icono": "torreta", "municion": 16, "peso": 0, "precio": 0, "propia": true, "desc": "El del cazacarros."},
	{"id": "canon_torre", "nombre": "Cañón de la torre", "icono": "torreta", "municion": 14, "peso": 0, "precio": 0, "propia": true, "desc": "El del Torreón."},
	{"id": "canon_155", "nombre": "Obús de 155 mm", "icono": "torreta", "municion": 9, "peso": 0, "precio": 0, "propia": true, "desc": "El del obús."},
	{"id": "te", "nombre": "Té hirviendo", "icono": "torreta", "municion": 70, "peso": 0, "precio": 0, "propia": true, "desc": "El de la tetera."},
	{"id": "coles", "nombre": "Cañón de coles", "icono": "torreta", "municion": 20, "peso": 0, "precio": 0, "propia": true, "desc": "El de la tortuga."},
	{"id": "cerdos", "nombre": "Suelta de cerdos", "icono": "torreta", "municion": 10, "peso": 0, "precio": 0, "propia": true, "desc": "Los del camión de cerdos."},
	{"id": "noria", "nombre": "Noria rodante", "icono": "torreta", "municion": 8, "peso": 0, "precio": 0, "propia": true, "desc": "La de la furgoneta."},
	{"id": "paquetes", "nombre": "Paquetes sorpresa", "icono": "mina", "municion": 14, "peso": 0, "precio": 0, "propia": true, "desc": "Los de El Caracol."},
	{"id": "revolver", "nombre": "Revólver de seis tiros", "icono": "torreta", "municion": 48, "peso": 0, "precio": 0, "propia": true, "desc": "El de la Coronela."},
	{"id": "sandias", "nombre": "Sandías rodantes", "icono": "torreta", "municion": 16, "peso": 0, "precio": 0, "propia": true, "desc": "Las del carrito."},
	{"id": "harina", "nombre": "Sacos de harina", "icono": "mina", "municion": 10, "peso": 0, "precio": 0, "propia": true, "desc": "Los de la Trini."},
	{"id": "fumiga", "nombre": "Turbina de fumigar", "icono": "torreta", "municion": 40, "peso": 0, "precio": 0, "propia": true, "desc": "La de la fumigadora."},
	{"id": "botellas", "nombre": "Botellas agitadas", "icono": "torreta", "municion": 20, "peso": 0, "precio": 0, "propia": true, "desc": "Las de La Gota."},
	{"id": "cluecas", "nombre": "Gallinas cluecas", "icono": "torreta", "municion": 12, "peso": 0, "precio": 0, "propia": true, "desc": "Las de la granja."},
	{"id": "cajas", "nombre": "Cajas del almacén", "icono": "torreta", "municion": 18, "peso": 0, "precio": 0, "propia": true, "desc": "Las del Torito."},
	{"id": "fardos", "nombre": "Fardos por la popa", "icono": "mina", "municion": 16, "peso": 0, "precio": 0, "propia": true, "desc": "Los de La Goma."},
	{"id": "embarque", "nombre": "Coches del garaje", "icono": "torreta", "municion": 12, "peso": 0, "precio": 0, "propia": true, "desc": "Los del ferry."},
	{"id": "pieles", "nombre": "Pieles de plátano", "icono": "piel", "municion": 18, "peso": 0, "precio": 0, "propia": true, "desc": "Las del Platanazo."},
	{"id": "brinco", "nombre": "Brinco", "icono": "torreta", "municion": 14, "peso": 0, "precio": 0, "propia": true, "desc": "El del Garbanzo."},
	{"id": "batidos", "nombre": "Batidos de fresa", "icono": "batido_luna", "municion": 14, "peso": 0, "precio": 0, "propia": true, "desc": "Los de La Batidora."},
	{"id": "pizzas", "nombre": "Pizzas voladoras", "icono": "pizza_luna", "municion": 12, "peso": 0, "precio": 0, "propia": true, "desc": "Las de La Volante."},
	{"id": "farolillos", "nombre": "Farolillos", "icono": "torreta", "municion": 12, "peso": 0, "precio": 0, "propia": true, "desc": "Los de la abuela."},
	{"id": "cubitos", "nombre": "Cubitos de hielo", "icono": "frio", "municion": 9, "peso": 0, "precio": 0, "propia": true, "desc": "Los del pingüino."},
	{"id": "bocinazo", "nombre": "Bocinazo", "icono": "torreta", "municion": 16, "peso": 0, "precio": 0, "propia": true, "desc": "El del Tuk."},
	{"id": "castanazos", "nombre": "Castañas ardiendo", "icono": "torreta", "municion": 90, "peso": 0, "precio": 0, "propia": true, "desc": "Las del Castañero."},
	{"id": "piernas", "nombre": "¡Dale a los pedales!", "icono": "torreta", "municion": 6, "peso": 0, "precio": 0, "propia": true, "desc": "Las del Pedalín."},
	{"id": "garrafas", "nombre": "Garrafas por detrás", "icono": "mina", "municion": 18, "peso": 0, "precio": 0, "propia": true, "desc": "Las de los burros."},
	{"id": "valvula", "nombre": "Abrir la válvula", "icono": "torreta", "municion": 7, "peso": 0, "precio": 0, "propia": true, "desc": "La del Tiburón 2000."},
	{"id": "pulso", "nombre": "Pulso eléctrico", "icono": "torreta", "municion": 8, "peso": 0, "precio": 0, "propia": true, "desc": "El del Cometa 88."},
	{"id": "chapas", "nombre": "Chapas voladoras", "icono": "torreta", "municion": 16, "peso": 0, "precio": 0, "propia": true, "desc": "Las del Tejado."},
	{"id": "campanazo", "nombre": "Las mil campanas", "icono": "torreta", "municion": 9, "peso": 0, "precio": 0, "propia": true, "desc": "Las del templo."},
	{"id": "vendaval", "nombre": "Vendaval", "icono": "torreta", "municion": 14, "peso": 0, "precio": 0, "propia": true, "desc": "La turbina del Palacio de Chatarra."},
	{"id": "flechas", "nombre": "Arqueros de la torre", "icono": "torreta", "municion": 40, "peso": 0, "precio": 0, "propia": true, "desc": "Los del elefante."},
	{"id": "jabalinas", "nombre": "Jabalinas", "icono": "torreta", "municion": 24, "peso": 0, "precio": 0, "propia": true, "desc": "Las del auriga."},
	{"id": "torretas", "nombre": "Tres torretas triples", "icono": "torreta", "municion": 24, "peso": 0, "precio": 0, "propia": true, "desc": "Las del Tremendo."},
	{"id": "bocatas", "nombre": "Bocatas de mortadela", "icono": "torreta", "municion": 18, "peso": 0, "precio": 0, "propia": true, "desc": "Los del patrón."},
	{"id": "musicazo", "nombre": "El temazo", "icono": "torreta", "municion": 9, "peso": 0, "precio": 0, "propia": true, "desc": "El de La Verbena."},
	{"id": "latas", "nombre": "Cañón de latas", "icono": "torreta", "municion": 30, "peso": 0, "precio": 0, "propia": true, "desc": "El de Paquita."},
	{"id": "bombardas", "nombre": "Doce bombardas", "icono": "torreta", "municion": 9, "peso": 0, "precio": 0, "propia": true, "desc": "Las de la Bombarda."},
	{"id": "andanada", "nombre": "Andanada", "icono": "torreta", "municion": 14, "peso": 0, "precio": 0, "propia": true, "desc": "Los ocho cañones del barco pirata."},
	{"id": "pilum", "nombre": "Lanzas de la legión", "icono": "torreta", "municion": 45, "peso": 0, "precio": 0, "propia": true, "desc": "Las de los romanos."},
]

const SECCIONES := ["CARROCERÍA", "MOTOR", "TRANSMISIÓN", "RUEDAS", "CHASIS", "AERO", "GASOLINA", "NITRO", "LOCURAS", "ARMAS", "CHATARRERÍA",
	"NEGOCIO", "DESGUACE"]
const COLOR_SECCION := {
	"CARROCERÍA": Color(0.36, 0.64, 1.0), "MOTOR": Color(1.0, 0.38, 0.28), "TRANSMISIÓN": Color(1.0, 0.62, 0.3),
	"RUEDAS": Color(0.76, 0.82, 0.9), "CHASIS": Color(0.45, 0.86, 0.46), "AERO": Color(0.3, 0.86, 0.95),
	"GASOLINA": Color(1.0, 0.84, 0.22), "NITRO": Color(0.42, 0.52, 1.0), "LOCURAS": Color(1.0, 0.42, 0.76),
	"ARMAS": Color(0.95, 0.24, 0.3), "CHATARRERÍA": Color(0.88, 0.62, 0.38), "NEGOCIO": Color(0.4, 0.9, 0.5), "DESGUACE": Color(0.76, 0.52, 1.0),
}
const GARRAFAS := [{"litros": 5.0, "precio": 15}, {"litros": 10.0, "precio": 25}, {"litros": 20.0, "precio": 45}]
const PROB_ARMA := 0.06
## Lo recién añadido: en cada chatarrería sale siempre al menos una de estas cosas
const ESTRENOS := ["trio", "remolque_barbacoa", "kebab", "platano", "garbanzo", "batidos", "pizzero", "teteria", "heladero", "vagon_india", "mototaxi", "castanas", "pedales", "burros", "hinchable", "scooter", "caseta", "chapero", "templo", "cacharro", "elefante", "elefante_acero", "carroza", "altavoces", "cuna", "cuadriga", "acorazado", "bote", "remolque_tijera", "torito", "lancha", "ferry", "patera", "giganta", "choque", "carrito", "burbuja", "furgochapa", "grajo", "fumiga", "bebidas", "jaula", "amazona", "reparto", "grua", "topo", "tienda", "triciclo_luna", "motocarro", "bici_abuelo", "monorrueda", "oruga_1938", "dresina", "tranvia_obras", "vedette", "lunar", "panal", "palas", "petrolero", "hidrogeno", "variador", "superdirecta", "camion_cerdos", "furgo_noria", "paso_palio", "ring_sumo", "chiquitin", "moto_oruga", "torre_andante", "escarabajo", "aerotaxi", "rodadiscos", "bolido", "papamovil", "cuatrolatas", "hamburguesa", "barco_pirata", "golfista", "arana", "mafiosos", "remolque_gasolinera", "remolque_misiles", "enganche_seis", "vagon_1830", "vagon_1880", "vagon_1930", "vagon_1960", "vagon_india", "vagon_bala"]          # lo último de lo último: siempre sale una más de estas
const NOVEDADES := ["bombarda", "carro_caballos", "testudo", "cernicalo", "trasatlantico", "tren_bruja", "cazacarros", "obus", "torreon", "tanque_tortuga", "tanque_tetera", "cazatormentas", "record_plata", "cronomovil", "salchicha", "jacuzzi",
	"cafetera_nuclear", "volcan_bolsillo", "corazon_dragon", "sol_enlatado", "remolque_cohete", "remolque_50000", "remolque_trigo", "enganche_doble", "levadura", "sabana", "cambiazo", "martillo", "meteorito", "frio", "vacas", "gallinas", "tartas", "guante", "yunque", "encoge", "agujero", "disco", "rayo"]

## MAPAS: cada carrera cae en uno según su semilla (así en online todos ven el mismo).
## Colores de la arena/roca, bruma del horizonte y qué zonas salen (1 MEGADUNAS, 2 ACANTILADO, 3 MONTAÑAS, 4 DESFILADERO, 5 RÍO).
const MAPAS := [
	{"id": "erg", "nombre": "Gran Erg", "erg": Color(0.76, 0.53, 0.3), "cara": Color(0.62, 0.41, 0.21), "ham": Color(0.66, 0.52, 0.38),
		"fesh": Color(0.86, 0.74, 0.56), "chott": Color(0.8, 0.74, 0.64), "mancha1": Color(0.86, 0.42, 0.2), "mancha2": Color(0.93, 0.8, 0.52),
		"roca": Color(1, 1, 1), "bruma": Color(0.85, 0.75, 0.62), "fondo": Color(0.78, 0.5, 0.26), "zonas": [21, 18, 1, 12, 2, 3, 13, 10, 4, 15, 5, 6, 17, 11, 8, 14, 9, 16, 18]},
	{"id": "salinas", "nombre": "Salinas Blancas", "erg": Color(0.74, 0.7, 0.63), "cara": Color(0.62, 0.57, 0.5), "ham": Color(0.68, 0.66, 0.62),
		"fesh": Color(0.8, 0.78, 0.73), "chott": Color(0.82, 0.81, 0.78), "mancha1": Color(0.72, 0.6, 0.52), "mancha2": Color(0.84, 0.83, 0.8),
		"roca": Color(1.05, 0.95, 0.95), "bruma": Color(0.9, 0.9, 0.92), "fondo": Color(0.72, 0.62, 0.6), "zonas": [21, 18, 2, 12, 3, 11, 14, 5, 16, 6, 13, 8, 10, 9, 18]},
	{"id": "canon_rojo", "nombre": "Cañón Rojo", "erg": Color(0.72, 0.36, 0.2), "cara": Color(0.58, 0.26, 0.13), "ham": Color(0.62, 0.38, 0.25),
		"fesh": Color(0.8, 0.5, 0.32), "chott": Color(0.74, 0.5, 0.4), "mancha1": Color(0.7, 0.24, 0.12), "mancha2": Color(0.86, 0.56, 0.34),
		"roca": Color(1.1, 0.8, 0.7), "bruma": Color(0.88, 0.62, 0.48), "fondo": Color(0.62, 0.28, 0.15), "zonas": [21, 18, 4, 10, 17, 3, 13, 6, 2, 15, 11, 8, 14, 5, 18]},
	{"id": "negro", "nombre": "Desierto Negro", "erg": Color(0.3, 0.28, 0.27), "cara": Color(0.2, 0.19, 0.19), "ham": Color(0.36, 0.33, 0.31),
		"fesh": Color(0.42, 0.4, 0.38), "chott": Color(0.55, 0.52, 0.48), "mancha1": Color(0.4, 0.22, 0.16), "mancha2": Color(0.5, 0.48, 0.45),
		"roca": Color(0.55, 0.52, 0.52), "bruma": Color(0.62, 0.6, 0.6), "fondo": Color(0.25, 0.23, 0.23), "zonas": [21, 18, 1, 11, 16, 3, 5, 12, 10, 6, 14, 9, 17, 2, 8, 15, 18]},
]


func mapa_de(semilla: int) -> Dictionary:
	var forzado := OS.get_environment("PYC_MAPA")   # TODO-TESTEO
	if forzado != "":
		return MAPAS[int(forzado) % MAPAS.size()]
	return MAPAS[posmod(semilla * 7 + 3, MAPAS.size())]


const NOMBRES := ["Paco", "Manolo", "Jose Mari", "Vasile", "Ionut", "Toñi", "Rafa", "Chema", "Loli",
	"Fermín", "Puri", "Andrei", "Mari Carmen", "Tomás", "Nacho", "Encarna", "Florin", "Rocío", "Javi", "Lola",
	"Benito", "Remedios", "Cosmin", "Paqui", "Eusebio", "Mihai", "Conchi", "Julián"]
const APODOS := ["el Gripado", "Turbo", "la Biela", "Chatarra", "el Humos", "Pistón", "Gasofa", "Bujía",
	"Calima", "el Duna", "Cárter", "la Junta", "Embrague", "el Gato", "Llanta", "Correa", "Carburador",
	"el Gasoil", "Silenblock", "la Culata"]

# ------------------------------------------------------------------ estado

var ranuras: Array = []      # 4 huecos de jugador (ver _ranura_nueva)
## Estilo de cada rival: qué le gusta comprar y qué coche quiere. Así no todos van a lo mismo.
const ESTILOS := {
	"velocista": {"nombre": "velocista", "carros": ["buggy", "prototipo"], "ruedas": ["rally", "record"],
		"gustos": {"caja": 2.6, "motor": 1.9, "piezas": 1.6, "embrague": 1.0, "aleron": 1.4, "carenado": 1.6, "difusor": 1.2, "llantas": 1.0,
			"suspension": 0.3, "antivuelco": 0.2, "lastre": 0.0, "bajos": 0.2, "deposito": 0.5, "truco": 0.5, "carroceria": 0.9}},
	"rallyman": {"nombre": "rallyman", "carros": ["todoterreno", "prototipo"], "ruedas": ["taco", "dakar"],
		"gustos": {"caja": 1.6, "motor": 1.2, "piezas": 1.0, "suspension": 2.2, "diferencial": 2.0, "direccion": 1.6, "bajos": 1.5,
			"antivuelco": 1.0, "deposito": 1.0, "aleron": 0.3, "carenado": 0.2, "truco": 0.2, "carroceria": 0.8}},
	"tanque": {"nombre": "tanque", "carros": ["pickup", "camion"], "ruedas": ["balonas", "dakar"],
		"gustos": {"caja": 1.2, "motor": 1.4, "piezas": 0.8, "lastre": 2.0, "antivuelco": 2.2, "bajos": 1.8, "deposito": 2.0,
			"suspension": 1.2, "aleron": 0.1, "carenado": 0.1, "llantas": 0.2, "truco": 0.1, "carroceria": 0.8, "garrafas": 2.0}},
	"chapuzas": {"nombre": "chapuzas", "carros": ["furgo", "funebre"], "ruedas": ["mixtas", "rally"],
		"gustos": {"caja": 1.4, "motor": 0.7, "piezas": 2.4, "truco": 1.6, "aleron": 0.8, "difusor": 0.6, "embrague": 0.6,
			"suspension": 0.5, "deposito": 0.8, "carroceria": 0.3,
			"chimenea": 1.4, "sofa": 1.4, "cuernos": 1.1, "nitro_lejia": 1.1, "turbo_gigante": 0.9, "pala": 0.7, "butano": 0.8}},
	"aerodinamico": {"nombre": "aerodinámico", "carros": ["barchetta", "prototipo"], "ruedas": ["rally", "record"],
		"gustos": {"caja": 2.0, "motor": 1.3, "piezas": 1.0, "aleron": 2.4, "carenado": 2.4, "difusor": 2.2, "llantas": 1.5,
			"suspension": 0.5, "lastre": 0.0, "deposito": 0.6, "truco": 0.3, "carroceria": 0.7}},
	"ahorrador": {"nombre": "ahorrador", "carros": ["todoterreno", "pickup"], "ruedas": ["mixtas", "dakar"], "ahorro": 1.4,
		"gustos": {"caja": 1.8, "motor": 2.4, "piezas": 0.6, "deposito": 1.4, "suspension": 1.0, "antivuelco": 0.8, "truco": 0.0, "carroceria": 0.5}},
}

var rivales: Array = []      # 96 pilotos fijos
var jugadores: Array = []    # activos en pantalla partida: {"ranura", "dispositivo"}
var carrera_num := 0
var dakar_etapa := 0          # la etapa de DAKAR PURO que toca
var dakar_puro := false          # se eligió DAKAR PURO: una etapa detrás de otra hasta que se cambie de mapa
var mercado: Array = []      # compras de los rivales tras la última carrera
var chatarra: Array = []     # 3 ofertas de la chatarrería, compartidas por todos los jugadores


func _ready() -> void:
	cargar_ajustes()
	cargar()


func indice(lista: Array, id: String) -> int:
	for i in lista.size():
		if lista[i]["id"] == id:
			return i
	return 0


func buscar(lista: Array, id: String) -> Dictionary:
	for e in lista:
		if e["id"] == id:
			return e
	return {}


## Índices id → definición (buscar en las listas una a una era lentísimo con 100 rivales)
var _idx := {}


func _indice_de(nombre: String, lista: Array) -> Dictionary:
	if not _idx.has(nombre):
		var d := {}
		for e in lista:
			d[e["id"]] = e
		_idx[nombre] = d
	return _idx[nombre]


func carroceria(id: String) -> Dictionary:
	return _indice_de("car", CARROCERIAS).get(id, CARROCERIAS[0])


func motor(id: String) -> Dictionary:
	return _indice_de("mot", MOTORES).get(id, MOTORES[0])


func pieza(id: String) -> Dictionary:
	return _indice_de("pie", PIEZAS).get(id, {})


func nivel_def(id: String) -> Dictionary:
	return _indice_de("niv", NIVELES).get(id, {})


func ruedas(id: String) -> Dictionary:
	return _indice_de("rue", RUEDAS).get(id, RUEDAS[0])


func arma(id: String) -> Dictionary:
	return buscar(ARMAS, id)


func niveles_de(sec: String) -> Array:
	return NIVELES.filter(func(n): return n["sec"] == sec)


func coste_nivel(id: String, nivel_actual: int) -> int:
	var n := nivel_def(id)
	if n["sec"] == "LOCURAS":
		return int(n["base"])
	return int(round(float(n["base"]) * pow(nivel_actual + 1, 1.75) / 5.0) * 5.0)


func coste_truco(truco: float) -> int:
	return int(80 + round(truco / 0.05) * 60)


func coste_reparar(cfg: Dictionary) -> int:
	return int(60 + float(motor(cfg["motor"])["precio"]) * 0.25)


func premio(puesto: int) -> int:
	var t := 1.0 - float(puesto - 1) / 99.0
	return int(round((650.0 * pow(t, 1.8) + 15.0) / 5.0) * 5.0)


# ------------------------------------------------------------------ coche

func coche_nuevo(carro := "utilitario") -> Dictionary:
	var niv := {}
	for n in NIVELES:
		niv[n["id"]] = 0
	return {"carroceria": carro, "c1": PALETA[0], "c2": PALETA[1], "patron": 0,
		"motor": "mono50", "slots": ["", ""], "truco": 0.0, "roto": false, "niv": niv,
		"ruedas": "serie", "desgaste": 0.0, "repuestos": 0, "garrafas": [5.0], "quitado": [], "arma": "", "limpio": false}


## Cosas que van encima del techo: solo cabe una a la vez (si no, se atraviesan)
const TECHO := ["chimenea", "cohete_feria", "butano", "sofa", "nitro_lejia", "vela", "altavoces", "reaccion", "cabra",
	"lavadora", "pack_carbon", "pack_vapor", "bola_demolicion", "globo", "organo", "dinosaurio", "confeti", "nevera",
	"olla", "microondas", "piano", "jacuzzi", "kebab"]


## Remolques en el orden en que van enganchados: el cohete, siempre el último
const REMOLQUES := ["remolque_gasolinera", "remolque_50000", "remolque_10000", "remolque_gasolina", "pack_carbon", "remolque_misiles", "remolque_barbacoa", "vagon_1830", "vagon_1880", "vagon_1930", "vagon_1960", "vagon_india", "vagon_bala", "remolque_trigo", "remolque_cohete", "remolque_tijera"]
# del que menos se echa en falta al que más: al montar uno de más se suelta el primero de esta lista
const REMOLQUES_SOBRAN := ["pack_carbon", "remolque_gasolina", "vagon_1830", "remolque_10000", "remolque_trigo", "vagon_1880", "remolque_misiles", "remolque_tijera", "remolque_barbacoa", "vagon_1930", "vagon_1960", "vagon_india", "vagon_bala", "remolque_50000", "remolque_cohete", "remolque_gasolinera"]
# viajeros y euros por kilómetro que deja cada vagón
const PASAJE := {"vagon_india": [400, 30], "vagon_1830": [12, 120], "vagon_1880": [32, 240], "vagon_1930": [20, 400], "vagon_1960": [54, 600], "vagon_bala": [84, 850], "remolque_tijera": [5, 300]}


## Lo que deja un vagón (vacío si no lo es)
func texto_pasaje(id: String) -> String:
	return "" if not PASAJE.has(id) else "%d VIAJEROS · %d € POR KILÓMETRO. Cada golpe que te den te quita dinero.\n" % PASAJE[id]


## Cuántos remolques puede llevar a la vez
func caben_remolques(cfg: Dictionary) -> int:
	var niv: Dictionary = cfg.get("niv", {})
	return 6 if int(niv.get("enganche_seis", 0)) > 0 else (2 if int(niv.get("enganche_doble", 0)) > 0 else 1)


## [viajeros, euros por km] de todos los vagones que lleva
func pasaje(cfg: Dictionary) -> Array:
	var r := [0, 0]
	if bool(carroceria(str(cfg.get("carroceria", ""))).get("taxi", false)):
		r = [1, 300]
	for k in remolques(cfg):
		if PASAJE.has(k):
			r[0] += int(PASAJE[k][0])
			r[1] += int(PASAJE[k][1])
	return r


## Los que lleva puestos este coche, del más cercano al último (uno, dos con el enganche doble o seis con el de convoy)
func remolques(cfg: Dictionary) -> Array:
	var niv: Dictionary = cfg.get("niv", {})
	var r: Array = []
	for k in REMOLQUES:
		if int(niv.get(k, 0)) > 0:
			r.append(k)
	var caben := caben_remolques(cfg)
	if r.size() > caben:
		r = r.slice(0, caben)
	return r


## Al quitar el enganche doble se queda solo el primer remolque
func revisa_remolques(cfg: Dictionary) -> void:
	var van := remolques(cfg)
	for k in REMOLQUES:
		if int(cfg["niv"].get(k, 0)) > 0 and not van.has(k):
			cfg["niv"][k] = 0


## Lo que se desmonta al montar `id`: sus incompatibles y, si va en el techo, lo otro del techo.
## Con cfg también mira si cabe otro remolque
func excluidos(id: String, cfg := {}) -> Array:
	var d := nivel_def(id)
	var r: Array = (d.get("excluye", []) as Array).duplicate() if not d.is_empty() else []
	if TECHO.has(id):
		for x in TECHO:
			if x != id and not r.has(x):
				r.append(x)
	if REMOLQUES.has(id):
		var niv: Dictionary = cfg.get("niv", {})
		var otros: Array = REMOLQUES.filter(func(k): return k != id and (cfg.is_empty() or int(niv.get(k, 0)) > 0) and not r.has(k))
		var caben := caben_remolques(cfg)
		if caben > 1:
			# si no cabe otro más se suelta el que menos falta hace
			var lleva: Array = REMOLQUES_SOBRAN.filter(func(k): return otros.has(k))
			otros = lleva.slice(0, maxi(0, lleva.size() - caben + 1))
		r.append_array(otros)
	# un solo cacharro montado a la vez (comparten botón)
	if d.has("cacharro") and not DE_CAJA.has(id):
		for n in NIVELES:
			if n.has("cacharro") and n["id"] != id and not r.has(n["id"]) and not DE_CAJA.has(n["id"]):
				r.append(n["id"])
	return r


## Los que son demasiado: no van en el botón desde la salida, sino en las CAJAS de la carrera (scripts/Cajas.gd). Se pueden llevar puestos todos a la vez
const DE_CAJA := ["cambiazo", "levadura", "sabana", "martillo", "meteorito", "frio", "microondas"]


func poderes_de(cfg: Dictionary) -> Array:
	var niv: Dictionary = cfg.get("niv", {})
	return DE_CAJA.filter(func(k): return int(niv.get(k, 0)) > 0)


## El cacharro de casa que lleva montado ("" si ninguno)
func cacharro_de(cfg: Dictionary) -> String:
	var propio := str(carroceria(str(cfg.get("carroceria", ""))).get("cacharro", ""))
	if propio != "":
		return propio
	if not _idx.has("cacharros"):
		_idx["cacharros"] = NIVELES.filter(func(x): return x.has("cacharro") and not DE_CAJA.has(x["id"]))
	var niv: Dictionary = cfg.get("niv", {})
	for n in _idx["cacharros"]:
		if int(niv.get(n["id"], 0)) > 0:
			return str(n["id"])
	return ""


func normalizar(c) -> Dictionary:
	var b := coche_nuevo()
	if not c is Dictionary:
		return b
	for k in ["carroceria", "c1", "c2", "motor", "ruedas", "arma"]:
		if c.has(k):
			b[k] = str(c[k])
	b["patron"] = int(c.get("patron", 0))
	b["truco"] = float(c.get("truco", 0.0))
	b["roto"] = bool(c.get("roto", false))
	b["desgaste"] = float(c.get("desgaste", 0.0))
	b["repuestos"] = int(c.get("repuestos", 0))
	b["limpio"] = bool(c.get("limpio", false))
	var niv: Dictionary = b["niv"]
	var cn = c.get("niv", {})
	for k in niv.keys():
		niv[k] = clampi(int(cn.get(k, 0)), 0, int(nivel_def(k)["max"]))
	var en_techo := false
	for x in TECHO:
		if niv.has(x) and int(niv[x]) > 0:
			if en_techo:
				niv[x] = 0
			en_techo = true
	var con_cacharro := false
	for n in NIVELES:
		if n.has("cacharro") and int(niv[n["id"]]) > 0 and not DE_CAJA.has(n["id"]):
			if con_cacharro:
				niv[n["id"]] = 0
			con_cacharro = true
	revisa_remolques(b)
	b["garrafas"] = (c.get("garrafas", []) as Array).map(func(x): return float(x))
	b["quitado"] = (c.get("quitado", []) as Array).map(func(x): return str(x))
	var n_slots := int(motor(b["motor"])["slots"])
	var sl: Array = (c.get("slots", []) as Array).map(func(x): return str(x))
	sl.resize(n_slots)
	for i in n_slots:
		if sl[i] == null:
			sl[i] = ""
	b["slots"] = sl
	return b


func _ranura_nueva(i: int) -> Dictionary:
	var c := coche_nuevo()
	c["c1"] = COLORES[i].to_html(false)
	return {"dinero": DINERO_INICIAL, "coche": c, "inventario": {}, "motores": ["mono50"],
		"carrocerias": ["utilitario", "ranchera", "cajon"], "desbloqueos": [], "armas": [], "tecnico": false,
		"ruedas_propias": {c["ruedas"]: 0.0}}


## Piezas de una sola unidad (locuras, packs, nitro…) que son tuyas aunque no las lleves montadas
func niv_propios(ranura: Dictionary) -> Array:
	if not ranura.has("niv_propios") or typeof(ranura["niv_propios"]) != TYPE_ARRAY:
		ranura["niv_propios"] = []
	var np: Array = ranura["niv_propios"]
	var niv: Dictionary = ranura["coche"]["niv"]
	for k in niv.keys():
		var d := nivel_def(k)
		if int(niv[k]) > 0 and d.has("fx") and int(d.get("max", 1)) == 1 and not np.has(k):
			np.append(k)
	return np


## Lo que tiene de especial una carrocería: agarre y gasto
func texto_extra_carro(c: Dictionary) -> String:
	var t := ""
	if c.has("agarre_x"):
		t += " · agarre %+d %%" % int(round((float(c["agarre_x"]) - 1.0) * 100.0))
	if c.has("consumo_x") and not c.get("sin_eje", false):
		t += " · gasto %+d %%" % int(round((float(c["consumo_x"]) - 1.0) * 100.0))
	return t


## Qué hace y dónde va lo que ofrece la chatarrería (texto para el panel de detalle)
func describir_oferta(o: Dictionary) -> String:
	var ref := str(o["ref"])
	match str(o["tipo"]):
		"motor":
			var m := motor(ref)
			var extra := ""
			if m.has("top_x"):
				extra += " · +%d %% de punta" % int(round((float(m["top_x"]) - 1.0) * 100.0))
			if m.has("control"):
				extra += " · control %d %%" % int(float(m["control"]) * 100.0)
			return "VA EN: MOTOR (se guarda y lo montas tú)\n%d CV · %d slots · %d kg · consumo x%.1f%s\n%s" % [
				int(m["hp"]), int(m["slots"]), int(m["peso"]), float(m["consumo"]), extra, str(m.get("desc", ""))]
		"carroceria":
			var c := carroceria(ref)
			return "VA EN: CARROCERÍA (se guarda y la montas tú)\n%s\n%d kg · aerodinámica %.2f · estabilidad %.1f · arena %.2f%s" % [str(c.get("desc", "")),
				int(c["peso"]), float(c["cda"]), float(c["estab"]), float(c["arena"]), texto_extra_carro(c)]
		"ruedas":
			var r := ruedas(ref)
			return "VA EN: RUEDAS (se guardan y las montas tú)\nagarre duro %.2f · arena %.2f · hasta %d km/h · %d kg · desgaste x%.2f\n%s" % [
				float(r["duro"]), float(r["arena"]), int(r["vel"]), int(r["peso"]), float(r["desgaste"]), str(r.get("desc", ""))]
		"pieza":
			var p := pieza(ref)
			return "VA EN: MOTOR · un slot libre (queda en el inventario)\n%s" % str(p.get("desc", p.get("nombre", "")))
		"nivel":
			var n := nivel_def(ref)
			var efectos: Array = []
			var nombres := {"hp": "potencia", "top_x": "punta", "consumo": "consumo", "planeo": "planeo", "aire_giro": "giro en el aire",
				"nitro": "nitro", "arena_x": "agarre en arena", "duro_x": "agarre en duro", "cda_x": "resistencia al aire", "calor": "calor del motor",
				"humo": "humo", "salida": "salida", "susp": "suspensión", "fiab": "fiabilidad", "choque": "golpe a rivales", "blindaje": "blindaje"}
			for k in (n.get("fx", {}) as Dictionary).keys():
				if nombres.has(k):
					var vv := float(n["fx"][k])
					if k in FX_SUMA:
						efectos.append("%s %+d %%" % [nombres[k], int(round(vv * 100.0))])
					else:
						efectos.append("%s x%.2f" % [nombres[k], vv])
			if n.has("cacharro"):
				efectos.append("PODER DE CAJA · se suelta con el botón CACHARRO (tecla V · cruceta del mando) · puedes llevar varios" if DE_CAJA.has(ref) else "SE USA EN CARRERA con el botón CACHARRO (tecla V · cruceta del mando) · solo cabe uno")
			return "VA EN: %s (se guarda y la montas tú) · %+d kg\n%s%s" % [str(n.get("sec", "")), int(n.get("peso", 0)), texto_pasaje(ref) +
				(" · ".join(efectos) + "\n") if not efectos.is_empty() else "", str(n.get("desc", ""))]
		"arma":
			var a := arma(ref)
			return "VA EN: ARMAS (se guarda y la montas tú) · botón ARMA en carrera\n%s" % str(a.get("desc", a.get("nombre", "")))
		"tecnico":
			return "Desbloquea el DESGUACE: quitar asientos, moqueta y demás para aligerar el coche."
	return ""


## ¿Ya tienes lo que ofrece la chatarrería? (las piezas de motor se pueden repetir)
func tiene_oferta(ranura: Dictionary, o: Dictionary) -> bool:
	var ref := str(o["ref"])
	var cfg: Dictionary = ranura["coche"]
	match str(o["tipo"]):
		"motor":
			return (ranura["motores"] as Array).has(ref) or str(cfg["motor"]) == ref
		"carroceria":
			return (ranura["carrocerias"] as Array).has(ref) or str(cfg["carroceria"]) == ref
		"ruedas":
			return ruedas_propias(ranura).has(ref)
		"nivel":
			return niv_propios(ranura).has(ref)
		"arma":
			return (ranura["armas"] as Array).has(ref)
		"tecnico":
			return bool(ranura["tecnico"])
	return false


## Juegos de ruedas que tiene la ranura (id → desgaste guardado). Las partidas viejas tienen solo las montadas.
func ruedas_propias(ranura: Dictionary) -> Dictionary:
	if not ranura.has("ruedas_propias") or typeof(ranura["ruedas_propias"]) != TYPE_DICTIONARY:
		ranura["ruedas_propias"] = {}
	var rp: Dictionary = ranura["ruedas_propias"]
	var montadas := str(ranura["coche"]["ruedas"])
	if not rp.has(montadas):
		rp[montadas] = float(ranura["coche"]["desgaste"])
	return rp


## Guarda un juego de ruedas nuevo en el almacén del garaje
func guardar_ruedas(ranura: Dictionary, id: String) -> void:
	ruedas_propias(ranura)[id] = 0.0


## Cambia al juego guardado `id` (gratis): el que se quita se guarda con su desgaste
func montar_ruedas(ranura: Dictionary, id: String) -> void:
	var rp := ruedas_propias(ranura)
	var cfg: Dictionary = ranura["coche"]
	rp[str(cfg["ruedas"])] = float(cfg["desgaste"])
	cfg["ruedas"] = id
	cfg["desgaste"] = float(rp.get(id, 0.0))


## Peso de todo lo que lleva el coche (sin gasolina), en kg
func peso_seco(cfg: Dictionary) -> float:
	var kg := float(carroceria(cfg["carroceria"])["peso"]) + float(motor(cfg["motor"])["peso"])
	for s in cfg["slots"]:
		if s != "":
			kg += float(pieza(s).get("peso", 0))
	for k in cfg["niv"].keys():
		var nl := int(cfg["niv"][k])
		if nl > 0:
			kg += float(nivel_def(k).get("peso", 0)) * nl
	var r := ruedas(cfg["ruedas"]) if not bool(carroceria(cfg["carroceria"]).get("sin_eje", false)) else SIN_EJE
	kg += float(r["peso"]) * (4 + int(cfg["repuestos"]))
	for q in cfg["quitado"]:
		kg -= float(buscar(QUITABLES, q).get("kg", 0))
	if cfg["arma"] != "":
		kg += float(arma(cfg["arma"]).get("peso", 0))
	return maxf(250.0, kg)


## Mezcla aire/gasolina y potencia
func potencia(cfg: Dictionary) -> Dictionary:
	var m := motor(cfg["motor"])
	var aire := 1.0 + float(m.get("aire", 0.0))
	var gas := 1.0
	var pct_aire := 0.0
	var pct_resto := 0.0
	var add := 0.0
	var fiab := 0.0
	var consumo := 1.0
	var humo := 1.0
	var mk: Dictionary = cfg.get("mk", {})          # mejoras de taller del modo historia (en las carreras no hay)
	for s in cfg["slots"]:
		if s == "":
			continue
		var p := pieza(s)
		var kk := 1.0 if mk.is_empty() else 1.0 + 0.35 * float(mk.get(s, 0))
		aire += float(p.get("aire", 0.0))
		gas += float(p.get("gas", 0.0)) * kk
		if float(p.get("aire", 0.0)) > 0.0:
			pct_aire += float(p.get("pct", 0.0)) * kk
		else:
			pct_resto += float(p.get("pct", 0.0)) * kk
		add += float(p.get("add", 0.0))
		fiab += float(p.get("fiab", 0.0))
		consumo *= float(p.get("consumo", 1.0))
		humo *= float(p.get("humo", 1.0))
	var mezcla := aire / gas
	var uso_aire := clampf(gas / aire, 0.0, 1.0)
	if cfg.get("hi", false):          # modo historia: con lo que se encuentra, toda pieza tiene que dar algo aunque la mezcla no sea la buena
		uso_aire = maxf(uso_aire, 0.45)
		pct_aire += 5.0 * (aire - 1.0 - float(m.get("aire", 0.0))) / (1.0 + 0.5 * (aire - 1.0))
		pct_resto += 9.0 * (gas - 1.0) / (1.0 + 0.5 * (gas - 1.0))
	var hp := float(m["hp"]) * (1.0 + pct_aire * uso_aire / 100.0 + pct_resto / 100.0) + add
	if mezcla < 0.75:
		consumo *= 0.75 / mezcla
		humo *= 1.6
		hp *= 0.97
	var riesgo := 1.4 * pow(float(cfg["truco"]), 1.5) + maxf(0.0, mezcla - 1.3) * 0.25 - fiab
	if cfg["roto"]:
		hp *= 0.7
	else:
		hp *= 1.0 + float(cfg["truco"])
	var lx := locuras_fx(cfg)
	if not mk.is_empty():
		hp *= 1.0 + 0.15 * float(mk.get("motor", 0))
	hp *= maxf(0.2, 1.0 + float(lx["hp"])) * float(carroceria(cfg["carroceria"]).get("hp_x", 1.0))
	hp = maxf(hp, float(carroceria(cfg["carroceria"]).get("hp_min", 0.0)))          # los caballos tiran aunque el motor sea de risa
	riesgo -= float(lx["fiab"])
	if es_electrico(cfg):
		riesgo = riesgo * 1.6 + 0.06
	consumo *= float(lx["consumo"])
	humo *= float(lx["humo"])
	if str(cfg["motor"]) == "tanque":
		humo *= 3.0
	return {"hp": hp, "mezcla": mezcla, "aire": aire, "gas": gas, "consumo_k": consumo * float(m["consumo"]),
		"humo_k": humo, "riesgo": clampf(riesgo, 0.0, 0.95)}


func es_electrico(cfg: Dictionary) -> bool:
	return float(locuras_fx(cfg)["electrico"]) > 0.0 or bool(carroceria(cfg["carroceria"]).get("electrico", false)) \
		or bool(motor(cfg["motor"]).get("electrico", false))


## Barcos, robots y tanques raros: ni llevan ruedas ni les afectan las que tengas montadas
const SIN_EJE := {"id": "propias", "duro": 1.0, "arena": 1.0, "desgaste": 0.0, "vel": 900.0, "peso": 0, "visual": "propias"}


## Todos los números de física de un coche
func stats(cfg: Dictionary) -> Dictionary:
	var car := carroceria(cfg["carroceria"])
	var niv: Dictionary = cfg["niv"]
	var r := ruedas(cfg["ruedas"]) if not bool(car.get("sin_eje", false)) else SIN_EJE
	var pot := potencia(cfg)
	var estab := float(car["estab"])
	var bajos := float(niv["bajos"])
	var cda := float(car["cda"])
	for q in cfg["quitado"]:
		var d := buscar(QUITABLES, q)
		estab += float(d.get("estab", 0.0))
		bajos += float(d.get("bajos", 0.0))
		cda += float(d.get("cda", 0.0))
	var al := float(niv["aleron"])
	var lx := locuras_fx(cfg)
	cda *= pow(0.93, float(niv["carenado"])) * (1.0 + 0.04 * al) * float(lx["cda_x"])
	var masa := peso_seco(cfg)
	var hp: float = pot["hp"]
	var mt := motor(cfg["motor"])
	var top_caja: float = VEL_CAJA[int(niv["caja"])] / 3.6 * float(lx["top_x"]) * float(r.get("top_x", 1.0)) \
		* float(car.get("top_x", 1.0)) * float(mt.get("top_x", 1.0))
	var control := float(mt.get("control", 1.0))
	var electrico := es_electrico(cfg)
	var energia := "electrico" if electrico else ("vapor" if float(lx["vapor"]) > 0.0 else ("carbon" if float(lx["carbon"]) > 0.0 else "gasolina"))
	var animal := bool(car.get("animal", false))
	if animal:
		energia = "animal"
	elif bool(car.get("legion", false)) and energia == "gasolina":
		energia = "cera" if bool(car.get("cera", false)) else "vino"
	var top_pot := velocidad_tope(hp, cda, masa + 40.0)
	# la potencia que sobra estira la caja (pasando de vueltas): hasta un 25 % más de punta
	var caja_base := top_caja
	top_caja *= 1.0 + 0.25 * clampf(top_pot / maxf(0.1, top_caja) - 1.0, 0.0, 1.0)
	var su := float(niv["suspension"]) + float(lx["susp"])
	var di := float(niv["direccion"])
	return {
		"carroceria": cfg["carroceria"], "masa_kg": masa, "hp": hp, "cda": cda,
		"top_caja": top_caja, "top": minf(top_caja, top_pot), "top_kmh": minf(top_caja, top_pot) * 3.6,
		"limita_caja": top_pot > caja_base * 1.25 + 0.5,
		"marchas": int(niv["caja"]) + 1,
		"grip_duro": float(r["duro"]) * float(lx["duro_x"]) * float(car.get("agarre_x", 1.0)),
		"grip_arena": float(r["arena"]) * float(lx["arena_x"]) * float(car.get("agarre_x", 1.0)),
		"arena": float(car["arena"]) * (1.0 - 0.12 * float(niv["diferencial"])) * float(lx["atasco_x"]),
		"dif": float(niv["diferencial"]), "embrague": float(niv["embrague"]),
		"susp": su, "bajos": maxf(-2.0, bajos + float(lx["bajos"])),
		"giro_resp": maxf(1.0, (2.2 + 0.45 * su + 0.8 * di + float(lx["giro"])) * lerpf(0.55, 1.0, control)),
		"baile": (0.45 * maxf(0.0, 1.0 - su / 9.0 - di / 5.0) + 0.5 * (1.0 - control)) * float(lx["baile_x"]),
		"control": control,
		"umbral_vuelco": maxf(1.8, (4.6 + 2.0 * float(niv["antivuelco"]) + 0.4 * su + estab + float(lx["umbral"])) * float(car.get("umbral_k", 1.0))),
		"carga": 0.08 * al + 0.1 * float(niv["difusor"]) + float(lx["carga"]),
		"viento_k": float(car["viento"]) * 1000.0 / masa * float(lx["viento_x"]),
		"frio": float(lx["frio"]), "freno": float(lx["freno_x"]), "blindaje": float(lx["blindaje"]), "fuga_k": float(lx["fuga_x"]),
		"repostar_k": float(lx["repostar_x"]), "cambio_k": float(lx["cambio_x"]), "salto": float(lx["salto"]),
		"premio_k": float(lx["premio_x"]), "rebufo": float(lx["rebufo"]) + (0.5 if bool(car.get("olfato", false)) else 0.0), "salida": float(lx["salida"]), "regen": float(lx["regen"]),
		"vuelco_k": float(lx["vuelco_x"]), "aire_giro": float(lx["aire_giro"]), "solar": float(lx["solar"]),
		"luz": float(lx["luz"]), "luz_gasto": float(lx["luz_gasto"]), "luz_ancha": float(lx["luz_ancha"]),
		"planeo": float(lx["planeo"]) + float(car.get("planeo", 0.0)), "garra": bool(car.get("garra", false)), "feria": bool(car.get("feria", false)), "trio": bool(car.get("trio", false)), "de_repuesto": bool(car.get("de_repuesto", false)), "horquilla": bool(car.get("horquilla", false)), "remos": bool(car.get("remos", false)), "rodete": bool(car.get("rodete", false)), "portazo": bool(car.get("portazo", false)), "kebab": int(niv.get("kebab", 0)) > 0, "vende": int(car.get("vende", 0)) + (35 if remolques(cfg).has("remolque_barbacoa") else 0), "trompa": bool(car.get("trompa", false)), "apisona": bool(car.get("apisona", false)), "cuna": bool(car.get("cuna", false)), "pajaro": str(car["id"]) == "cernicalo", "taladro": bool(car.get("taladro", false)), "choque": float(lx["choque"]), "dano_k": float(lx["dano"]), "calor_k": float(lx["calor"]) * float(mt.get("calor", 1.0)) * (0.4 if animal else 1.0),
		"masa": masa / 1000.0,
		# los caballos no llevan depósito: 100 puntos de vida, y algo más con cada mejora de depósito
		"deposito": 100.0 + 12.0 * float(niv["deposito"]) if animal else CAPACIDAD[int(niv["deposito"])] + float(lx["dep_l"]) + float(car.get("dep_l", 0.0)),
		"consumo": 1.35 * float(lx["consumo"]) if animal else (0.09 + 0.0035 * pow(hp, 0.82)) * float(pot["consumo_k"]) * float(r.get("consumo_x", 1.0)) * float(car.get("consumo_x", 1.0))
			* (1.5 if energia == "carbon" else (0.6 if energia == "electrico" else 1.0)),
		"energia": energia, "kg_litro": 0.0 if animal else (0.35 if electrico else 0.75), "animal": animal,
		"nitro": float(lx["nitro"]), "nitro_cargas": int(lx["nitro_cargas"]), "vuelo": float(lx["vuelo"]),
		"flota": bool(r.get("flota", false)) or bool(car.get("flota", false)), "autorep": int(niv.get("autorreparacion", 0)), "barro_k": float(r.get("barro", 1.0)), "gancho": float(lx["gancho"]) > 0.0,
		"trepa": bool(r.get("trepa", false)) or bool(car.get("arana", false)), "vuelo_libre": float(lx["vuelo_libre"]) > 0.0,
		"cabrestante": float(lx["cabrestante"]) > 0.0, "dinamo": float(lx["dinamo"]) > 0.0, "ancla_giro": float(lx["ancla_giro"]) > 0.0,
		"flota_globo": float(lx["flota_globo"]), "distrae": float(lx["distrae"]) > 0.0 or bool(car.get("distrae", false)),
		"cacharro": cacharro_de(cfg), "poderes": poderes_de(cfg), "rebota": float(lx["rebota"]) > 0.0, "surf": float(lx["surf"]) > 0.0,
		"para": int(lx["para"]), "estela": float(lx["estela"]) > 0.0 or bool(car.get("estela", false)),
		"despierta": float(lx["despierta"]) > 0.0, "aspira": float(lx["aspira"]) > 0.0,
		"eyectable": float(lx["eyectable"]) > 0.0, "ataud": str(cfg["carroceria"]) == "funebre",
		"vuela": float(car.get("vuela", 0.0)), "barco": bool(car.get("barco", false)), "camina": bool(car.get("camina", false)), "caparazon": bool(car.get("caparazon", false)),
		"escoba": bool(car.get("escoba", false)), "golf": bool(car.get("golf", false)), "mafia": car.has("mafia"), "mafia_frente": str(car.get("mafia", "")) == "frente", "papa": bool(car.get("papa", false)), "mapaches": bool(car.get("mapaches", false)), "sumo": bool(car.get("sumo", false)), "respeto": bool(car.get("respeto", false)), "mini": bool(car.get("mini", false)), "tormenta": float(car.get("tormenta", 0.0)), "olfato": bool(car.get("olfato", false)), "jacuzzi": bool(car.get("jacuzzi", false)),
		"giro_k": float(car.get("giro_x", 1.0)), "arma_serie": str(car.get("arma", "")), "toberas": str(r.get("visual", "")) == "ninguna",
		"pincha": bool(r.get("pincha", false)), "sin_ruedas": str(r.get("visual", "")) in ["ninguna", "arana"] or str(car["id"]) in ["escarabajo", "rodadiscos"] or bool(car.get("orugas_propias", false)) or bool(car.get("camina", false)) or animal,
		"arana": bool(r.get("arana", false)) or bool(car.get("arana", false)),
		"pend_k": 0.08 if bool(r.get("arana", false)) or bool(car.get("arana", false)) else 0.35 if bool(r.get("trepa", false)) else float(car.get("pend_k", 1.0)), "rampa": float(lx["rampa"]) > 0.0 or bool(car.get("patada", false)) or bool(car.get("taladro", false)),
		"humo": (0.5 + 1.0 / (1.0 + hp / 40.0)) * float(car.get("humo_x", 1.0)) * float(pot["humo_k"]) * (0.3 if animal or bool(car.get("legion", false)) else 1.0),
		"pasos": str(car["pasos"]) if car.has("pasos") else "caballos" if animal else ("tambor" if bool(car.get("cera", false)) else ("legion" if bool(car.get("legion", false)) else str(car.get("pasos", "")))),
		"tono": float(motor(cfg["motor"])["tono"]),
		"desgaste_k": float(r["desgaste"]) * float(lx["desgaste_x"]) * (0.0 if (bool(car.get("orugas_propias", false)) or bool(car.get("camina", false))) else 1.0), "vel_rueda": float(r["vel"]) / 3.6, "peso_rueda": float(r["peso"]),
		"riesgo": pot["riesgo"], "mezcla": pot["mezcla"],
		"antivuelco": float(niv["antivuelco"]), "lastre": float(niv["lastre"]),
	}


## Kilos de lo que lleva en el depósito. A partir de 10000 litros pesa menos de lo que debería: si no, la cisterna grande no hay quien la mueva
func peso_combustible(litros: float, kg_litro: float) -> float:
	return minf(litros, 10000.0) * kg_litro + clampf(litros - 10000.0, 0.0, 40000.0) * kg_litro * 0.25 + maxf(0.0, litros - 50000.0) * kg_litro * 0.08


## Velocidad a la que la potencia iguala al aire y la rodadura (m/s)
func velocidad_tope(hp: float, cda: float, masa: float) -> float:
	var p := hp * 745.7 * 0.85
	var v := 10.0
	for _i in 40:
		var f := 0.6 * cda * v * v * v + masa * 9.8 * 0.015 * v - p
		var df := 1.8 * cda * v * v + masa * 9.8 * 0.015
		v = maxf(1.0, v - f / df)
	return v


## Barras del garaje (0..1)
func barras(cfg: Dictionary) -> Array:
	var s := stats(cfg)
	var masa: float = float(s["masa_kg"]) + peso_combustible(float(s["deposito"]), 0.75)
	var autonomia: float = float(s["deposito"]) / maxf(0.01, float(s["consumo"]) * sqrt(masa / 1000.0))
	return [
		["Velocidad", clampf(float(s["top_kmh"]) / 500.0, 0.0, 1.0)],
		["Potencia/peso", clampf(sqrt(float(s["hp"]) / masa * 1000.0 / 900.0), 0.0, 1.0)],
		["Agarre", clampf((float(s["grip_duro"]) + float(s["grip_arena"])) / 3.0 + float(s["carga"]) * 0.3, 0.0, 1.0)],
		["Estabilidad", clampf(float(s["umbral_vuelco"]) / 20.0, 0.0, 1.0)],
		["Arena", clampf(float(s["grip_arena"]) / 1.6 * (1.3 - float(s["arena"])), 0.0, 1.0)],
		["Autonomía", clampf(autonomia / 90.0, 0.0, 1.0)],
		["Fiabilidad", clampf(1.0 - float(s["riesgo"]) * 2.0, 0.0, 1.0)],
	]


## Telemetría del garaje: tiempos por marcha (simulados en suelo duro con el depósito lleno),
## curva de par/potencia por vueltas, consumo y autonomía.
func telemetria(cfg: Dictionary) -> Dictionary:
	var st := stats(cfg)
	var garr := 0.0
	for g in cfg["garrafas"]:
		garr += float(g)
	var litros := float(st["deposito"]) + garr
	var masa := float(st["masa_kg"]) + peso_combustible(litros, 0.75)
	var nm: int = st["marchas"]
	var top_caja: float = st["top_caja"]
	var p := float(st["hp"]) * 745.7 * 0.85
	var f_trac := float(st["grip_duro"]) * masa * 9.8 * (0.55 + 0.03 * float(st["embrague"]))
	var cda := float(st["cda"])
	var acel := func(v: float) -> float:
		return minf(p / maxf(v, 2.5), f_trac) / masa - (0.6 * cda * v * v + masa * 9.8 * 0.015) / masa
	var marchas: Array = []
	for i in nm:
		var v0 := top_caja * i / nm
		var v1 := top_caja * (i + 1) / nm
		marchas.append({"desde": v0 * 3.6, "hasta": v1 * 3.6, "acel": maxf(0.0, acel.call(v0 + 0.01)), "t": -1.0})
	var v := 0.0
	var t := 0.0
	var k := 0
	var t100 := -1.0
	var t50 := -1.0
	var t90 := -1.0
	var v90 := minf(top_caja, float(st["top"])) * 0.9
	var dt := 0.04
	while t < 120.0 and (k < nm or t90 < 0.0):
		var a: float = acel.call(v)
		if a <= 0.01:
			break
		v = minf(v + a * dt, top_caja)
		t += dt
		if t100 < 0.0 and v >= 27.78:
			t100 = t
		if t50 < 0.0 and v >= 13.89:
			t50 = t
		if t90 < 0.0 and v >= v90:
			t90 = t
		while k < nm and v >= float(marchas[k]["hasta"]) / 3.6 - 0.01:
			marchas[k]["t"] = t
			k += 1
	# curva de motor: forma típica, escalada a la potencia real
	var tono := float(motor(cfg["motor"])["tono"])
	var rpm_pico := 2000.0 + 4500.0 * tono
	var xs: Array = []
	var pn: Array = []
	var maxp := 0.0
	for i in 25:
		var x := 0.12 + 1.03 * i / 24.0
		var par_rel := 1.0 - 1.1 * (x - 0.62) * (x - 0.62)
		xs.append(x)
		pn.append(par_rel * x)
		maxp = maxf(maxp, par_rel * x)
	var hp := float(st["hp"])
	var curva_cv := PackedFloat32Array()
	var curva_nm := PackedFloat32Array()
	var par_max := 0.0
	for i in 25:
		var cv: float = hp * float(pn[i]) / maxp
		var w: float = float(xs[i]) * rpm_pico * TAU / 60.0
		var nmv := cv * 745.7 / w
		curva_cv.append(cv)
		curva_nm.append(nmv)
		par_max = maxf(par_max, nmv)
	var k_masa := sqrt(masa / 1000.0)
	var fondo := (0.012 + float(st["consumo"])) * k_masa
	var medio := (0.012 + float(st["consumo"]) * 0.5) * k_masa
	return {"marchas": marchas, "t100": t100, "t50": t50, "t90": t90, "v90": v90 * 3.6, "top_kmh": float(st["top_kmh"]), "limita_caja": bool(st.get("limita_caja", false)), "hp": hp, "par": par_max,
		"rpm_max": rpm_pico * 1.15, "rpm_min": rpm_pico * 0.12, "curva_cv": curva_cv, "curva_nm": curva_nm,
		"masa": masa, "litros": litros, "deposito": float(st["deposito"]), "fondo": fondo, "medio": medio,
		"autonomia": litros / maxf(0.001, fondo), "riesgo": float(st["riesgo"]), "mezcla": float(st["mezcla"])}


## Monta un bloque de motor nuevo: las piezas que no caben vuelven al inventario
func montar_motor(ranura: Dictionary, id: String) -> void:
	var cfg: Dictionary = ranura["coche"]
	var n := int(motor(id)["slots"])
	var viejas: Array = cfg["slots"]
	var nuevas: Array = []
	for i in n:
		nuevas.append(viejas[i] if i < viejas.size() else "")
	for i in range(n, viejas.size()):
		if viejas[i] != "":
			guardar_pieza(ranura, viejas[i])
	cfg["motor"] = id
	cfg["slots"] = nuevas
	cfg["truco"] = 0.0
	cfg["roto"] = false


func guardar_pieza(ranura: Dictionary, id: String) -> void:
	var inv: Dictionary = ranura["inventario"]
	inv[id] = int(inv.get(id, 0)) + 1


func sacar_pieza(ranura: Dictionary, id: String) -> bool:
	var inv: Dictionary = ranura["inventario"]
	if int(inv.get(id, 0)) <= 0:
		return false
	inv[id] = int(inv[id]) - 1
	if inv[id] <= 0:
		inv.erase(id)
	return true


func desbloqueado(ranura: Dictionary, e: Dictionary) -> bool:
	return not e.get("raro", false) or ranura["desbloqueos"].has(e["id"])


# ------------------------------------------------------------------ guardado

# ------------------------------------------------------------------ caché de shaders
## Los shaders se crean con el mismo código en cada carrera: si se reutiliza el mismo recurso,
## el móvil no tiene que volver a compilarlo (eso era gran parte de la espera de "Generando desierto")
var _shaders := {}


func cache_shader(sh: Shader) -> Shader:
	var k := sh.code.hash()
	if _shaders.has(k):
		return _shaders[k]
	_shaders[k] = sh
	return sh


# ------------------------------------------------------------------ ajustes (no van en la partida)

var graficos_bajos := false
var vol_musica := 2            # 0 nada … 3 alto
var vol_sonido := 2
## Modo compatible: terreno, cielo y demás con materiales normales de Godot, para móviles cuya
## gráfica no compila los shaders propios (se veía todo gris)
var compatible := false
const RUTA_AJUSTES := "user://ajustes.cfg"


## Nombre de la gráfica del móvil/PC
func nombre_gpu() -> String:
	return RenderingServer.get_video_adapter_name()


## Gráficas que dan problemas con los shaders del juego: se pone el modo compatible solo
func gpu_problematica() -> bool:
	var g := nombre_gpu().to_lower()
	for k in ["powervr", "img ", "ge8", "mali-4", "mali-t", "adreno (tm) 3", "adreno (tm) 4"]:
		if g.contains(k):
			return true
	return false


var _resp_t := 0
var peor_paso := [0.0, ""]          # TODO-TESTEO: el paso de carga más largo sin soltar la pantalla

## Para trabajos largos: si ya se ha comido un buen trozo de fotograma, espera al siguiente (la pantalla sigue viva)
func respira(donde := "") -> void:
	var t := (Time.get_ticks_usec() - _resp_t) / 1000.0
	if t < 7.0:
		return
	if t < 60000.0 and t > float(peor_paso[0]):
		peor_paso = [t, donde]
	if OS.get_environment("PYC_PASOS") != "" and t > 25.0 and t < 60000.0:
		printerr("PASO %.0f ms antes de %s" % [t, donde])
	await get_tree().process_frame
	_resp_t = Time.get_ticks_usec()


## Memoria del aparato en MB (0 si no se sabe)
func ram_mb() -> int:
	if OS.get_environment("PYC_RAM") != "":   # TODO-TESTEO
		return int(OS.get_environment("PYC_RAM"))
	var m := int(OS.get_memory_info().get("physical", -1))
	if m > 0:
		return m / 1048576
	var f := FileAccess.open("/proc/meminfo", FileAccess.READ)
	if f:
		for i in 5:
			var l := f.get_line()
			if l.begins_with("MemTotal"):
				return int(l) / 1024
	return 0


const RAM_JUSTA := 4600        # MB: con 4 GB o menos se empieza en gráficos bajos


## Textura para un material. Con gráficos bajos, las grandes se leen ya a la mitad (la cuarta parte de memoria):
## se saca del archivo la versión reducida sin llegar a cargar nunca la entera.
var _adelantos := {}          # "ruta@tope" -> {id, sale}: texturas pequeñas que otro núcleo está leyendo


## Con gráficos bajos: que otro núcleo vaya leyendo y encogiendo la textura; luego tex() la encuentra hecha
func adelanta(ruta: String, tope := 1100) -> void:
	var k := "%s@%d" % [ruta, tope]
	if _adelantos.has(k):
		return
	var sale := []
	_adelantos[k] = {"id": WorkerThreadPool.add_task(func() -> void:
		var im := _img_media(ruta, tope)
		sale.append(im if im != null else load(ruta)), false, "textura"), "sale": sale}


func adelantada(ruta: String, tope := 1100) -> bool:
	var k := "%s@%d" % [ruta, tope]
	return not _adelantos.has(k) or WorkerThreadPool.is_task_completed(_adelantos[k]["id"])


func olvida_adelantos(tope := 0) -> void:
	for k: String in _adelantos.keys():
		if tope == 0 or k.ends_with("@%d" % tope):
			WorkerThreadPool.wait_for_task_completion(_adelantos[k]["id"])
			_adelantos.erase(k)


func tex(ruta: String, tope := 1100) -> Texture2D:
	if graficos_bajos:
		var ya := "%s@%d" % [ruta, tope]
		if _adelantos.has(ya):
			var d: Dictionary = _adelantos[ya]
			_adelantos.erase(ya)
			WorkerThreadPool.wait_for_task_completion(d["id"])
			var q = d["sale"][0]
			return ImageTexture.create_from_image(q) if q is Image else q
		var t := _tex_media(ruta, tope)
		if t != null:
			return t
	return load(ruta)


func _tex_media(ruta: String, tope := 1100) -> Texture2D:
	var im := _img_media(ruta, tope)
	return ImageTexture.create_from_image(im) if im != null else null


## Lee y encoge la imagen (se puede llamar desde otro núcleo). null = se usa la normal
func _img_media(ruta: String, tope: int) -> Image:
	var cf := ConfigFile.new()
	if cf.load(ruta + ".import") != OK:
		return null
	var f := FileAccess.open(str(cf.get_value("remap", "path", "")), FileAccess.READ)
	if f == null or f.get_buffer(4).get_string_from_ascii() != "GST2":
		return null
	f.seek(36)          # cabecera de textura de Godot; detrás viene la imagen, un archivo suelto por cada tamaño
	var como := f.get_32()          # 1 = PNG, 2 = WebP (las comprimidas para la gráfica ya ocupan poco)
	var ancho := f.get_16()
	var alto := f.get_16()
	var mips := f.get_32()
	f.get_32()
	if not como in [1, 2] or maxi(ancho, alto) <= tope:
		return null
	var im: Image = null
	var lado := maxi(ancho, alto)
	for i in mips + 1:
		var n := f.get_32()
		if lado > tope and mips > 0:
			f.seek(f.get_position() + n)
			lado /= 2
			continue
		var b := f.get_buffer(n)
		im = Image.new()
		if (im.load_png_from_buffer(b) if como == 1 else im.load_webp_from_buffer(b)) != OK:
			return null
		break
	if im == null or im.is_empty():
		return null
	while maxi(im.get_width(), im.get_height()) > tope:          # las que solo traen un tamaño
		im.shrink_x2()
	if mips > 0:
		im.generate_mipmaps()
	return im


## Chivato de cierres: se apunta por dónde va el juego y se borra al salir bien. Si al abrir sigue ahí, es que se cerró solo.
const RUTA_FASE := "user://fase.txt"
var _fase := ""
var cierre_bajado := false     # …y si por eso se han bajado los gráficos
var cierre := ""               # dónde se cerró la última vez ("" si acabó bien)


func fase(t: String) -> void:
	_fase = t
	if t == "":
		if FileAccess.file_exists(RUTA_FASE):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA_FASE))
		return
	var f := FileAccess.open(RUTA_FASE, FileAccess.WRITE)
	if f:
		f.store_string(t)


## Al mandar el juego al fondo, Android puede cerrarlo cuando quiera: eso no cuenta como fallo
func fase_pausa(si: bool) -> void:
	if si:
		var t := _fase
		fase("")
		_fase = t
	elif _fase != "":
		fase(_fase)


## Si la última vez se cerró solo cargando o corriendo, se baja un escalón de gráficos
func _mirar_cierre() -> void:
	if not FileAccess.file_exists(RUTA_FASE):
		return
	cierre = FileAccess.get_file_as_string(RUTA_FASE)
	fase("")
	if cierre.begins_with("SALA") or not (OS.has_feature("mobile") or OS.get_environment("PYC_MOVIL") != ""):
		return
	cierre_bajado = not compatible
	if not graficos_bajos:
		graficos_bajos = true
	elif not compatible:
		compatible = true
	guardar_ajustes()


func cargar_ajustes() -> void:
	var cf := ConfigFile.new()
	if cf.load(RUTA_AJUSTES) == OK:
		graficos_bajos = bool(cf.get_value("graficos", "bajos", false))
		vol_musica = clampi(int(cf.get_value("audio", "musica", 2)), 0, 3)
		vol_sonido = clampi(int(cf.get_value("audio", "sonido", 2)), 0, 3)
		if cf.has_section_key("graficos", "compatible"):
			compatible = bool(cf.get_value("graficos", "compatible", false))
		else:
			compatible = gpu_problematica()
	else:
		compatible = gpu_problematica()
	# móviles con poca memoria: gráficos bajos de salida (una sola vez; si luego los sube a mano, se respeta)
	var ram := ram_mb()
	if (OS.has_feature("mobile") or OS.get_environment("PYC_MOVIL") != "") and ram > 0 and ram < RAM_JUSTA and not bool(cf.get_value("graficos", "ram_vista", false)):
		graficos_bajos = true
	if compatible:
		graficos_bajos = true
	ModeloCoche.estilo = posmod(int(cf.get_value("graficos", "luz_coches", 2)), ModeloCoche.LUCES.size())
	if OS.get_environment("PYC_LUZ") != "":   # TODO-TESTEO
		ModeloCoche.estilo = int(OS.get_environment("PYC_LUZ"))
	if OS.get_environment("PYC_COMPATIBLE") != "":   # TODO-TESTEO
		compatible = true
	_mirar_cierre()


func guardar_ajustes() -> void:
	var cf := ConfigFile.new()
	cf.set_value("graficos", "bajos", graficos_bajos)
	cf.set_value("graficos", "ram_vista", true)
	cf.set_value("graficos", "compatible", compatible)
	cf.set_value("audio", "musica", vol_musica)
	cf.set_value("audio", "sonido", vol_sonido)
	cf.set_value("graficos", "luz_coches", ModeloCoche.estilo)
	cf.save(RUTA_AJUSTES)


func n_coches() -> int:
	return 20 if graficos_bajos else 100


## Premio según el puesto, contando como si fuera una carrera de 100 (en las de 20 coches se reescala)
func premio_de(puesto: int, total: int) -> int:
	return premio(1 + int(round(float(puesto - 1) * 99.0 / maxf(1.0, float(total - 1)))))


# ------------------------------------------------------------------ negocio: mejoras que hacen ganar más dinero

const MAX_SURTIDO := 5          # rarezas extra de la chatarrería (mejora "Chatarrero de confianza")

const ECONOMIA := [
	{"id": "patrocinio", "nombre": "Patrocinadores", "max": 8, "base": 900,
		"desc": "Pegatinas de marcas en el coche. Cada nivel cobras un 30 % más del premio por puesto."},
	{"id": "prima", "nombre": "Prima de salida", "max": 8, "base": 700,
		"desc": "La organización te paga por salir, quedes como quedes. Cada nivel +150 € por carrera."},
	{"id": "kilometraje", "nombre": "Cobro por kilómetro", "max": 8, "base": 1100,
		"desc": "Una marca de aceite te paga por cada kilómetro que recorres en carrera. Cada nivel +90 € por km."},
	{"id": "apuestas", "nombre": "Apuestas en el bar", "max": 6, "base": 1600,
		"desc": "Apuestas por ti a quedar entre los 10 primeros. Si lo consigues, cada nivel +400 €; si no, nada."},
	{"id": "contactos", "nombre": "Contactos en la chatarrería", "max": 5, "base": 1300,
		"desc": "Conoces al chatarrero. Cada nivel un 7 % de descuento en todo lo de la chatarrería."},
	{"id": "surtido", "nombre": "Chatarrero de confianza", "max": MAX_SURTIDO, "base": 1500,
		"desc": "Te guarda género aparte: cada nivel 1 rareza más en la chatarrería. Esas solo las ves tú."},
]


func eco(ranura: Dictionary) -> Dictionary:
	if not ranura.has("eco") or typeof(ranura["eco"]) != TYPE_DICTIONARY:
		ranura["eco"] = {}
	return ranura["eco"]


func eco_nivel(ranura: Dictionary, id: String) -> int:
	return int(eco(ranura).get(id, 0))


func precio_eco(e: Dictionary, nivel: int) -> int:
	return int(round(float(e["base"]) * pow(1.65, nivel) / 50.0) * 50.0)


## Qué da ahora y qué daría el siguiente nivel (una línea para el garaje)
func texto_eco(e: Dictionary, nivel: int) -> String:
	var q: Array = {"patrocinio": ["+%d %%", 30, 0, "de premio"], "prima": ["+%d €", 150, 0, "por carrera"], "kilometraje": ["+%d €", 90, 0, "por km"],
		"apuestas": ["+%d €", 400, 0, "si quedas top 10"], "contactos": ["-%d %%", 7, 0, "en la chatarra"], "surtido": ["%d", 1, 4, "rarezas a la venta"]}.get(str(e["id"]), ["%d", 1, 0, ""])
	var ahora: String = q[0] % (int(q[1]) * nivel + int(q[2]))
	if nivel >= int(e["max"]):
		return "%s %s" % [ahora, q[3]]
	return "%s → %s %s" % [ahora, q[0] % (int(q[1]) * (nivel + 1) + int(q[2])), q[3]]


## Lo que cobra un jugador al acabar: premio por puesto y los extras del negocio
func cobro(ranura: Dictionary, puesto: int, total: int, metros: float, premio_k: float, billetes := 0) -> Dictionary:
	var base := int(premio_de(puesto, total) * premio_k)
	var d := {"base": base,
		"patrocinio": int(base * 0.3 * eco_nivel(ranura, "patrocinio")),
		"prima": 150 * eco_nivel(ranura, "prima"),
		"kilometraje": int(metros / 1000.0 * 90.0 * eco_nivel(ranura, "kilometraje")),
		"apuestas": 400 * eco_nivel(ranura, "apuestas") if puesto <= 10 else 0, "billetes": billetes}
	d["total"] = billetes + int(d["base"]) + int(d["patrocinio"]) + int(d["prima"]) + int(d["kilometraje"]) + int(d["apuestas"])
	return d


## ¿Ve esta ranura la oferta? Las 4 primeras las ve todo el mundo; las extra, según su "Chatarrero de confianza"
func ve_chatarra(ranura: Dictionary, o: Dictionary) -> bool:
	return int(o.get("extra", 0)) <= eco_nivel(ranura, "surtido")


func rarezas_visibles(ranura: Dictionary) -> int:
	var n := 0
	for o in chatarra:
		if ve_chatarra(ranura, o):
			n += 1
	return n


func precio_chatarra(ranura: Dictionary, precio: int) -> int:
	return int(round(precio * (1.0 - 0.07 * eco_nivel(ranura, "contactos"))))


func nueva_partida() -> void:
	carrera_num = 0
	mercado.clear()
	ranuras.clear()
	for i in 4:
		ranuras.append(_ranura_nueva(i))
	_crear_rivales()
	generar_chatarra()
	guardar()


func _crear_rivales(dinero_extra: Array = []) -> void:
	rivales.clear()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var usados := {}
	for i in N_RIVALES:
		var nombre := ""
		for _k in 30:
			nombre = "%s «%s»" % [NOMBRES[rng.randi() % NOMBRES.size()], APODOS[rng.randi() % APODOS.size()]]
			if not usados.has(nombre):
				break
		usados[nombre] = true
		var c := coche_nuevo(["utilitario", "ranchera", "cajon"][rng.randi() % 3])
		c["c1"] = PALETA[rng.randi() % PALETA.size()]
		c["c2"] = PALETA[rng.randi() % PALETA.size()]
		c["patron"] = rng.randi() % PATRONES.size()
		var estilo: String = ESTILOS.keys()[i % ESTILOS.size()]
		var gustos := _gustos_de(estilo, rng)
		rivales.append({"nombre": nombre, "dinero": DINERO_INICIAL + (int(dinero_extra[i]) if i < dinero_extra.size() else 0),
			"coche": c, "gustos": gustos, "estilo": estilo, "ahorro": rng.randf_range(0.0, 0.5) * float(ESTILOS[estilo].get("ahorro", 1.0)),
			"nervio": rng.randf_range(0.02, 0.2),
			"inventario": {}, "motores": ["mono50"], "carrocerias": [c["carroceria"]], "desbloqueos": []})


## Gustos de compra de un estilo, con algo de azar para que dos del mismo estilo no sean clones
func _gustos_de(estilo: String, rng: RandomNumberGenerator) -> Dictionary:
	var base: Dictionary = ESTILOS[estilo]["gustos"]
	var g := {}
	for n in NIVELES:
		g[n["id"]] = float(base.get(n["id"], n.get("ia", 0.6))) * rng.randf_range(0.6, 1.4)
	for k in ["motor", "piezas", "carroceria", "truco", "garrafas"]:
		g[k] = float(base.get(k, 0.6 if k != "truco" else 0.2)) * rng.randf_range(0.7, 1.3)
	return g


func cargar() -> void:
	if FileAccess.file_exists(RUTA):
		var f := FileAccess.open(RUTA, FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			var ver := int(d.get("version", 0))
			if ver >= VERSION_GUARDADO and d.get("ranuras") is Array and d["ranuras"].size() == 4 \
					and d.get("rivales") is Array and d["rivales"].size() == N_RIVALES:
				_cargar_v4(d)
				return
			if ver >= 2 and d.get("ranuras") is Array and d["ranuras"].size() == 4:
				_migrar(d)
				return
	nueva_partida()


func _dict_i(v) -> Dictionary:
	var out := {}
	if typeof(v) == TYPE_DICTIONARY:
		for k in v.keys():
			out[str(k)] = int(v[k])
	return out


func _cargar_v4(d: Dictionary) -> void:
	carrera_num = int(d.get("carrera_num", 0))
	dakar_etapa = posmod(int(d.get("dakar_etapa", 0)), 13)
	dakar_puro = bool(d.get("dakar_puro", false))
	mercado = d.get("mercado", [])
	chatarra = d.get("chatarra", [])
	ranuras.clear()
	for r in d["ranuras"]:
		var inv := {}
		var ri = r.get("inventario", {})
		for k in ri.keys():
			inv[str(k)] = int(ri[k])
		ranuras.append({"dinero": int(r.get("dinero", DINERO_INICIAL)), "coche": normalizar(r.get("coche", {})),
			"inventario": inv, "motores": _strs(r.get("motores", ["mono50"])),
			"carrocerias": _strs(r.get("carrocerias", ["utilitario"])), "desbloqueos": _strs(r.get("desbloqueos", [])),
			"armas": _strs(r.get("armas", [])), "tecnico": bool(r.get("tecnico", false)),
			"ruedas_propias": _dict_f(r.get("ruedas_propias", {})), "niv_propios": _strs(r.get("niv_propios", [])),
			"eco": _dict_i(r.get("eco", {}))})
	rivales.clear()
	for r in d["rivales"]:
		var inv2 := {}
		var ri2 = r.get("inventario", {})
		for k in ri2.keys():
			inv2[str(k)] = int(ri2[k])
		rivales.append({"nombre": str(r["nombre"]), "dinero": int(r["dinero"]), "coche": normalizar(r.get("coche", {})),
			"gustos": r.get("gustos", {}), "estilo": str(r.get("estilo", "")), "ahorro": float(r.get("ahorro", 0.2)), "nervio": float(r.get("nervio", 0.1)),
			"inventario": inv2, "motores": _strs(r.get("motores", ["mono50"])),
			"carrocerias": _strs(r.get("carrocerias", ["utilitario"])), "desbloqueos": []})
	# partidas de antes de los estilos: a cada rival le toca uno (siempre el mismo para el mismo nombre)
	var rng_e := RandomNumberGenerator.new()
	for i in rivales.size():
		var rv: Dictionary = rivales[i]
		if not ESTILOS.has(str(rv["estilo"])):
			rv["estilo"] = ESTILOS.keys()[i % ESTILOS.size()]
			rng_e.seed = hash(str(rv["nombre"]))
			rv["gustos"] = _gustos_de(rv["estilo"], rng_e)
	if chatarra.is_empty():
		generar_chatarra()


func _dict_f(d) -> Dictionary:
	var o := {}
	if typeof(d) == TYPE_DICTIONARY:
		for k in d.keys():
			o[str(k)] = float(d[k])
	return o


## Partidas de versiones anteriores: se conserva el dinero y se devuelve el 70 % de lo gastado en mejoras
func _migrar(d: Dictionary) -> void:
	carrera_num = int(d.get("carrera_num", 0))
	dakar_etapa = posmod(int(d.get("dakar_etapa", 0)), 13)
	dakar_puro = bool(d.get("dakar_puro", false))
	ranuras.clear()
	for i in 4:
		var viejo: Dictionary = d["ranuras"][i]
		var r := _ranura_nueva(i)
		var gastado := 0
		var mej = viejo.get("mejoras", {})
		for k in mej.keys():
			if k == "motor_tipo":
				continue
			for lv in int(mej[k]):
				gastado += 45 * int(pow(lv + 1, 1.6))
		r["dinero"] = int(viejo.get("dinero", 0)) + int(gastado * 0.7)
		ranuras.append(r)
	var extra: Array = []
	for rv in d.get("rivales", []):
		extra.append(int(rv.get("dinero", 0)) + 400 * carrera_num)
	_crear_rivales(extra)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for rv in rivales:
		_comprar_rival(rv, rng)
	generar_chatarra()
	guardar()


func _strs(a) -> Array:
	var r: Array = []
	for x in a:
		r.append(str(x))
	return r


func guardar() -> void:
	var f := FileAccess.open(RUTA, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"version": VERSION_GUARDADO, "carrera_num": carrera_num, "dakar_etapa": dakar_etapa, "dakar_puro": dakar_puro, "ranuras": ranuras,
			"rivales": rivales, "mercado": mercado, "chatarra": chatarra}))


# ------------------------------------------------------------------ chatarrería

## 3 ofertas raras de segunda mano. 2,5 % de que una sea un arma.
func generar_chatarra() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var pool: Array = []
	var antes := chatarra.map(func(o): return str(o.get("ref", "")))
	for m in MOTORES:
		if m.get("raro", false) and not m.get("muy_raro", false):
			pool.append({"tipo": "motor", "ref": m["id"], "nombre": m["nombre"], "precio": int(m["precio"])})
	for p in PIEZAS:
		if p.get("raro", false):
			pool.append({"tipo": "pieza", "ref": p["id"], "nombre": p["nombre"], "precio": int(p["precio"])})
	for c in CARROCERIAS:
		if c.get("raro", false) and not c.get("muy_raro", false):
			pool.append({"tipo": "carroceria", "ref": c["id"], "nombre": c["nombre"], "precio": int(c["precio"])})
	for r in RUEDAS:
		if r.get("raro", false) and not r.get("muy_raro", false):
			pool.append({"tipo": "ruedas", "ref": r["id"], "nombre": r["nombre"], "precio": int(r["precio"])})
	for nv in NIVELES:
		if nv.get("raro", false) and not nv.get("muy_raro", false):
			pool.append({"tipo": "nivel", "ref": nv["id"], "nombre": nv["nombre"], "precio": int(nv["base"])})
	for ar in ARMAS:
		if ar.get("loca", false):
			pool.append({"tipo": "arma", "ref": ar["id"], "nombre": ar["nombre"], "precio": int(ar["precio"])})
	pool.append({"tipo": "tecnico", "ref": "tecnico", "nombre": "Técnico sin licencia", "precio": 350})
	pool.shuffle()
	# entre lo que ven todos hay siempre al menos una cosa de casa
	for i in pool.size():
		if pool[i]["tipo"] == "nivel" and str(nivel_def(pool[i]["ref"]).get("sec", "")) == "ARMAS":
			if i >= 4:
				var j := rng.randi() % 4
				var q = pool[j]
				pool[j] = pool[i]
				pool[i] = q
			break
	# y siempre una de las novedades (que no haya salido en la anterior)
	if not NOVEDADES.has(str(pool[0]["ref"])):
		for i in range(1, pool.size()):
			if NOVEDADES.has(str(pool[i]["ref"])) and not antes.has(str(pool[i]["ref"])):
				if str(pool[0]["tipo"]) != "nivel" or i < 4 or str(nivel_def(pool[0]["ref"]).get("sec", "")) != "ARMAS":
					var q0 = pool[0]
					pool[0] = pool[i]
					pool[i] = q0
				else:
					var q1 = pool[1]
					pool[1] = pool[i]
					pool[i] = q1
				break
	# y otra de los estrenos
	if not pool.slice(0, 4).any(func(q): return ESTRENOS.has(str(q["ref"]))):
		for i in range(4, pool.size()):
			if ESTRENOS.has(str(pool[i]["ref"])) and not antes.has(str(pool[i]["ref"])):
				for j in [3, 2, 1]:
					var qj: Dictionary = pool[j]
					if not NOVEDADES.has(str(qj["ref"])) and not (str(qj["tipo"]) == "nivel" and str(nivel_def(qj["ref"]).get("sec", "")) == "ARMAS"):
						pool[j] = pool[i]
						pool[i] = qj
						break
				break
	chatarra.clear()
	# 4 para todos y hasta MAX_SURTIDO más, numeradas: la extra k solo la ve quien tenga el nivel k o más
	for i in mini(4 + MAX_SURTIDO, pool.size()):
		var o: Dictionary = pool[i].duplicate()
		o["precio"] = int(round(float(o["precio"]) * rng.randf_range(0.55, 1.1) / 5.0) * 5.0)
		o["id"] = "%d_%d" % [Time.get_ticks_msec(), i]
		o["vendido"] = ""
		if i >= 4:
			o["extra"] = i - 3
		chatarra.append(o)
	# lo rarísimo (sin ruedas, trenes, avión…): cada cosa con su probabilidad (1-2 %)
	var muy_raros: Array = []
	for r2 in RUEDAS:
		if r2.get("muy_raro", false):
			muy_raros.append(["ruedas", r2, int(r2["precio"])])
	for c2 in CARROCERIAS:
		if c2.get("muy_raro", false) and not c2.get("oculta", false):
			muy_raros.append(["carroceria", c2, int(c2["precio"])])
	for m2 in MOTORES:
		if m2.get("muy_raro", false):
			muy_raros.append(["motor", m2, int(m2["precio"])])
	for n2 in NIVELES:
		if n2.get("muy_raro", false):
			muy_raros.append(["nivel", n2, int(n2["base"])])
	var hueco := 0
	for mr in muy_raros:
		var d2: Dictionary = mr[1]
		if rng.randf() < float(d2.get("prob", 0.02)):
			chatarra[1 + hueco % 3] = {"tipo": mr[0], "ref": d2["id"], "nombre": d2["nombre"], "precio": mr[2],
				"id": "%d_r%d" % [Time.get_ticks_msec(), hueco], "vendido": ""}
			hueco += 1
	if rng.randf() < PROB_ARMA:
		var serias := ARMAS.filter(func(x): return not x.get("loca", false) and not x.get("propia", false))
		var a: Dictionary = serias[rng.randi() % serias.size()]
		chatarra[1 + rng.randi() % 3] = {"tipo": "arma", "ref": a["id"], "nombre": a["nombre"], "precio": int(a["precio"]),
			"id": "%d_a" % Time.get_ticks_msec(), "vendido": ""}


## Entrega una oferta de la chatarrería a una ranura (ya cobrada) y la desbloquea en la tienda
func entregar_chatarra(ranura: Dictionary, o: Dictionary) -> String:
	var ref: String = o["ref"]
	if not ranura["desbloqueos"].has(ref):
		ranura["desbloqueos"].append(ref)
	match o["tipo"]:
		"motor":
			if not ranura["motores"].has(ref):
				ranura["motores"].append(ref)
			return "Motor guardado: móntalo en MOTOR"
		"pieza":
			guardar_pieza(ranura, ref)
			return "Pieza al inventario: ponla en un slot del MOTOR"
		"carroceria":
			if not ranura["carrocerias"].has(ref):
				ranura["carrocerias"].append(ref)
			return "Carrocería tuya: cámbiala en CARROCERÍA"
		"ruedas":
			guardar_ruedas(ranura, ref)
			return "Ruedas guardadas: móntalas en RUEDAS"
		"nivel":
			var np := niv_propios(ranura)
			if not np.has(ref):
				np.append(ref)
			return "Guardada: móntala en %s" % nivel_def(ref)["sec"]
		"tecnico":
			ranura["tecnico"] = true
			return "Nuevo menú: DESGUACE"
		"arma":
			if not ranura["armas"].has(ref):
				ranura["armas"].append(ref)
			if ranura["coche"]["arma"] == "":
				ranura["coche"]["arma"] = ref
			return "¡Arma nueva en la pestaña ARMAS!"
	return ""


# ------------------------------------------------------------------ rivales

## Tras cada carrera: cobran según su puesto y van al garaje.
func liquidar_rivales(puestos: Dictionary) -> void:
	mercado.clear()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var lista: Array = []
	# los que no han corrido esta vez quedan donde les toca por coche (los mejores coches, mejores puestos)
	var notas: Array = []
	for i in rivales.size():
		notas.append([puntuacion_ia(rivales[i]["coche"]), i])
	notas.sort_custom(func(a, b): return a[0] > b[0])
	var rango := {}
	for k in notas.size():
		rango[notas[k][1]] = k
	for i in rivales.size():
		var r: Dictionary = rivales[i]
		var estimado := clampi(int(lerpf(3.0, 90.0, float(rango[i]) / maxf(1.0, rivales.size() - 1.0))) + rng.randi_range(-8, 8), 1, 100)
		var p := int(puestos.get(i, estimado))
		# premio + patrocinio que crece con las carreras (para que sigan el ritmo del jugador)
		r["dinero"] = int(r["dinero"]) + premio(p) + 60 + 22 * carrera_num
		for c in _comprar_rival(r, rng):
			lista.append({"puesto": p, "n": lista.size(), "txt": "%dº %s compra %s" % [p, r["nombre"], c]})
	lista.sort_custom(func(a, b): return a["puesto"] < b["puesto"] or (a["puesto"] == b["puesto"] and a["n"] < b["n"]))
	for e in lista:
		mercado.append(e["txt"])


## Lo bueno que es un coche para ganar: punta, aceleración, agarre en arena y que llegue con gasolina
func puntuacion_ia(cfg: Dictionary) -> float:
	var s := stats(cfg)
	var garr := 0.0
	for l in cfg.get("garrafas", []):
		garr += float(l)
	var falta := maxf(0.0, float(s["consumo"]) * 50.0 - float(s["deposito"]) - garr)
	var acel := sqrt(float(s["hp"]) / maxf(250.0, float(s["masa_kg"])))
	var arena := float(s["grip_arena"]) / maxf(0.3, float(s["arena"]))
	var nota := float(s["top_kmh"]) + acel * 420.0 + arena * 35.0 + float(s["susp"]) * 3.0 + float(s["umbral_vuelco"]) * 2.0
	nota -= falta * 4.0 + float(potencia(cfg)["riesgo"]) * 120.0
	if float(cfg.get("desgaste", 0.0)) > 0.7:
		nota -= 25.0
	return nota


## Niveles que sirven para correr (los demás son caprichos)
const NIVELES_UTILES := ["caja", "deposito", "suspension", "diferencial", "embrague", "carenado", "direccion", "antivuelco",
	"aleron", "difusor", "bajos", "refrigeracion", "radiador", "autorreparacion"]


## Prueba cada compra posible y hace la que más mejora el coche por euro
func _mejor_compra(r: Dictionary, rng: RandomNumberGenerator) -> String:
	var cfg: Dictionary = r["coche"]
	var dinero := int(r["dinero"])
	var cands: Array = []
	# motor: los dos siguientes normales
	var im := indice(MOTORES, cfg["motor"])
	var vistos := 0
	for k in range(im + 1, MOTORES.size()):
		var nm: Dictionary = MOTORES[k]
		if nm.get("raro", false) or float(nm["hp"]) <= float(motor(cfg["motor"])["hp"]):
			continue
		cands.append({"tipo": "motor", "ref": nm["id"], "precio": int(nm["precio"]), "txt": "un motor %s" % nm["nombre"]})
		vistos += 1
		if vistos >= 2:
			break
	# pieza en un slot libre, según la mezcla
	var vacio: int = cfg["slots"].find("")
	if vacio >= 0:
		var pot := potencia(cfg)
		for pid in (["inyector", "bomba"] if float(pot["mezcla"]) > 1.15 else ["turbo", "admision", "compresor", "culata"]):
			var pz := pieza(pid)
			if not pz.is_empty():
				cands.append({"tipo": "pieza", "ref": pid, "precio": int(pz["precio"]), "txt": str(pz["nombre"])})
	# niveles útiles
	var niv: Dictionary = cfg["niv"]
	for id in NIVELES_UTILES:
		var nd := nivel_def(id)
		if nd.is_empty() or int(niv.get(id, 0)) >= int(nd["max"]):
			continue
		cands.append({"tipo": "nivel", "ref": id, "precio": coste_nivel(id, int(niv.get(id, 0))), "txt": "%s %d" % [nd["nombre"], int(niv.get(id, 0)) + 1]})
	# ruedas: las dos normales siguientes más rápidas que las suyas
	var rv := ruedas(cfg["ruedas"])
	var rs: Array = RUEDAS.filter(func(x): return not x.get("raro", false) and float(x["vel"]) > float(rv["vel"]))
	rs.sort_custom(func(a, b): return float(a["vel"]) < float(b["vel"]))
	for rd in rs.slice(0, 2):
		cands.append({"tipo": "ruedas", "ref": rd["id"], "precio": int(rd["precio"]), "txt": "ruedas %s" % rd["nombre"]})
	# carrocería de su estilo
	var carros: Array = ESTILOS.get(str(r.get("estilo", "")), {}).get("carros", ["todoterreno"])
	var sig := carros.find(cfg["carroceria"]) + 1
	if sig < carros.size():
		var nc := carroceria(carros[sig])
		cands.append({"tipo": "carroceria", "ref": carros[sig], "precio": int(nc["precio"]), "txt": "un %s" % nc["nombre"]})
	var base := puntuacion_ia(cfg)
	var mejor: Dictionary = {}
	var mejor_v := 0.0
	var g: Dictionary = r.get("gustos", {})
	# también mira lo que aún no puede pagar (hasta 3 veces lo que tiene): si es lo mejor, ahorra para eso
	var ahorrar := false
	for cd: Dictionary in cands:
		var precio: int = cd["precio"]
		if precio <= 0 or precio > maxi(dinero, 1) * 3:
			continue
		var prueba := cfg.duplicate(true)
		_aplicar_compra(r, prueba, cd, true)
		var gana := puntuacion_ia(prueba) - base
		if gana <= 0.5:
			continue
		var manía: float = float(g.get(cd["ref"], 1.0)) if (g.get(cd["ref"], 1.0) is float or g.get(cd["ref"], 1.0) is int) else 1.0
		# lo caro rinde a la larga: se valora la mejora con algo de peso extra
		var v := gana * pow(float(precio), 0.15) / float(precio) * rng.randf_range(0.85, 1.15) * manía
		if v > mejor_v:
			mejor_v = v
			mejor = cd
			ahorrar = precio > dinero - int(float(precio) * float(r.get("ahorro", 0.0)))
	if mejor.is_empty() or ahorrar or not _pagar(r, int(mejor["precio"])):
		return ""
	_aplicar_compra(r, cfg, mejor, false)
	return str(mejor["txt"])


func _aplicar_compra(r: Dictionary, cfg: Dictionary, cd: Dictionary, prueba: bool) -> void:
	match str(cd["tipo"]):
		"motor":
			if prueba:
				cfg["motor"] = cd["ref"]
				var sl: Array = []
				for k in int(motor(cd["ref"])["slots"]):
					sl.append(cfg["slots"][k] if k < (cfg["slots"] as Array).size() else "")
				cfg["slots"] = sl
			else:
				montar_motor({"coche": cfg, "inventario": r["inventario"]}, cd["ref"])
		"pieza":
			cfg["slots"][cfg["slots"].find("")] = cd["ref"]
		"nivel":
			cfg["niv"][cd["ref"]] = int(cfg["niv"].get(cd["ref"], 0)) + 1
		"ruedas":
			cfg["ruedas"] = cd["ref"]
			cfg["desgaste"] = 0.0
		"carroceria":
			cfg["carroceria"] = cd["ref"]


func _pagar(r: Dictionary, precio: int) -> bool:
	if int(r["dinero"]) - precio < int(float(precio) * float(r.get("ahorro", 0.0))):
		return false
	r["dinero"] = int(r["dinero"]) - precio
	return true


func _comprar_rival(r: Dictionary, rng: RandomNumberGenerator) -> Array:
	var hechas: Array = []
	var cfg: Dictionary = r["coche"]
	var g: Dictionary = r["gustos"]
	# lo urgente primero: motor roto, ruedas, gasolina
	if cfg["roto"] and int(r["dinero"]) >= coste_reparar(cfg):
		r["dinero"] = int(r["dinero"]) - coste_reparar(cfg)
		cfg["roto"] = false
		cfg["truco"] = 0.0
		hechas.append("reparar el motor")
	var st := stats(cfg)
	if float(cfg["desgaste"]) > 0.6:
		var rd := ruedas(cfg["ruedas"])
		if _pagar(r, int(rd["precio"])):
			cfg["desgaste"] = 0.0
			hechas.append("ruedas nuevas")
	if float(st["top_caja"]) > float(st["vel_rueda"]) * 0.95:
		for rd2 in RUEDAS:
			if not rd2.get("raro", false) and float(rd2["vel"]) / 3.6 > float(st["top_caja"]) and float(rd2["vel"]) > float(ruedas(cfg["ruedas"])["vel"]):
				if _pagar(r, int(rd2["precio"])):
					cfg["ruedas"] = rd2["id"]
					cfg["desgaste"] = 0.0
					hechas.append("ruedas %s" % rd2["nombre"])
				break
	# ruedas del estilo (tacos para el rallyman, balonas para el tanque, récord para el velocista...)
	var est: Dictionary = ESTILOS.get(str(r.get("estilo", "")), {})
	var lista_r: Array = est.get("ruedas", [])
	for rid in lista_r:
		var rr := ruedas(rid)
		if rid == cfg["ruedas"] or lista_r.find(cfg["ruedas"]) >= lista_r.find(rid):
			continue
		if float(rr["vel"]) / 3.6 >= float(st["top_caja"]) * 0.9 and int(r["dinero"]) > int(rr["precio"]) * 2:
			if _pagar(r, int(rr["precio"])):
				cfg["ruedas"] = rid
				cfg["desgaste"] = 0.0
				hechas.append("ruedas %s" % rr["nombre"])
			break
	if int(cfg["repuestos"]) < 1 and _pagar(r, int(ruedas(cfg["ruedas"])["precio"]) / 3):
		cfg["repuestos"] = 1
	var necesita: float = float(st["consumo"]) * 55.0 * (1.0 + 0.25 * float(g.get("garrafas", 0.6))) - float(st["deposito"])
	var tiene := 0.0
	for l in cfg["garrafas"]:
		tiene += float(l)
	if necesita > tiene and cfg["garrafas"].size() < MAX_GARRAFAS:
		var gf: Dictionary = GARRAFAS[0] if necesita - tiene <= 5.0 else (GARRAFAS[1] if necesita - tiene <= 10.0 else GARRAFAS[2])
		if _pagar(r, int(gf["precio"])):
			cfg["garrafas"].append(float(gf["litros"]))
			hechas.append("una garrafa de %d L" % int(gf["litros"]))
	# luego, mejorar con cabeza: lo que más rinde por euro (con un poco de sus manías)
	for _vuelta in 6:
		var h := _mejor_compra(r, rng)
		if h == "":
			break
		hechas.append(h)
	# y alguna manía de vez en cuando (sin dejarse el dinero)
	for _vuelta in (1 if rng.randf() < 0.35 else 0):
		var op := rng.randf() * (float(g.get("motor", 1.0)) + float(g.get("piezas", 1.0)) + 2.5 + float(g.get("carroceria", 0.3)) + float(g.get("truco", 0.0)))
		var hecho := ""
		op -= float(g.get("motor", 1.0))
		if op < 0.0:
			var im := indice(MOTORES, cfg["motor"])
			for k in range(im + 1, MOTORES.size()):
				var nm: Dictionary = MOTORES[k]
				if nm.get("raro", false):
					continue
				if _pagar(r, int(nm["precio"])):
					var tmp := {"coche": cfg, "inventario": r["inventario"]}
					montar_motor(tmp, nm["id"])
					hecho = "un motor %s" % nm["nombre"]
				break
		else:
			op -= float(g.get("piezas", 1.0))
			if op < 0.0:
				var vacio: int = cfg["slots"].find("")
				if vacio >= 0:
					var pot := potencia(cfg)
					var opciones: Array = ["inyector", "bomba", "carburador"] if float(pot["mezcla"]) > 1.15 else ["turbo", "admision", "compresor", "filtro", "culata", "intercooler"]
					var pid: String = opciones[rng.randi() % opciones.size()]
					if _pagar(r, int(pieza(pid)["precio"])):
						cfg["slots"][vacio] = pid
						hecho = pieza(pid)["nombre"]
			else:
				op -= 2.5
				if op < 0.0:
					var total := 0.0
					for n in NIVELES:
						if int(cfg["niv"][n["id"]]) < int(n["max"]):
							total += float(g.get(n["id"], n.get("ia", 0.5)))
					var x := rng.randf() * total
					for n in NIVELES:
						if int(cfg["niv"][n["id"]]) >= int(n["max"]):
							continue
						x -= float(g.get(n["id"], n.get("ia", 0.5)))
						if x <= 0.0:
							var c := coste_nivel(n["id"], int(cfg["niv"][n["id"]]))
							if _pagar(r, c):
								cfg["niv"][n["id"]] = int(cfg["niv"][n["id"]]) + 1
								for xe in excluidos(n["id"], cfg):
									cfg["niv"][xe] = 0
								hecho = "%s %d" % [n["nombre"], int(cfg["niv"][n["id"]])]
							break
				else:
					op -= float(g.get("carroceria", 0.3))
					if op < 0.0:
						# va a por la carrocería de su estilo que aún no tiene
						var carros: Array = est.get("carros", ["todoterreno"])
						var sig := carros.find(cfg["carroceria"]) + 1
						if sig < carros.size():
							var nc := carroceria(carros[sig])
							if _pagar(r, int(nc["precio"])):
								cfg["carroceria"] = carros[sig]
								hecho = "un %s" % nc["nombre"]
					elif float(cfg["truco"]) < 0.3 and not cfg["roto"]:
						if _pagar(r, coste_truco(float(cfg["truco"]))):
							cfg["truco"] = float(cfg["truco"]) + 0.05
							hecho = "un trucaje (+%d %%)" % int(round(float(cfg["truco"]) * 100))
		if hecho == "":
			break
		hechas.append(hecho)
	return hechas
