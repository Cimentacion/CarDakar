# Polvo y Chatarra (CarDakar)

Rally cutre por el desierto en Godot 4.8: pantalla partida para 1-4 jugadores u online hasta 6 (un jugador por móvil, código de sala), 100 coches por carrera, 60 segundos, mejoras, combustible y garrafas, clima (vendaval, tormenta de arena, tormenta eléctrica) y 96 rivales fijos que compran sus propias mejoras.

## Novedades del rework
- Coche modular estilo Racing Lagoon: carrocería + bloque de motor con slots (turbos, inyectores, admisión, intercooler…) + piezas por niveles. Todo pesa.
- Mezcla aire/gasolina: los turbos solo rinden si hay inyectores que les den gasolina. Trucaje con riesgo de rotura (−30 % hasta repararlo).
- Ruedas que se gastan y pinchan (botón CAMBIAR RUEDAS), chatarrería con piezas raras, desguace (técnico sin licencia) y armas secretas.
- Ruta con curvas, dunas transversales y 4 tipos de suelo: erg, hamada, fesh-fesh y chott. Hasta 500 km/h.

## Actualizaciones automáticas
Cada cambio que se sube a `main` lo compila GitHub Actions (`.github/workflows/apk.yml`) y lo publica solo en la release `latest`:
- APK: https://github.com/Cimentacion/CarDakar/releases/latest/download/PolvoYChatarra.apk
- Windows: https://github.com/Cimentacion/CarDakar/releases/latest/download/PolvoYChatarra_Windows.zip

## Firma
`firma/polvo.keystore` (alias `androiddebugkey`, contraseña `android`) firma siempre el APK para que se instale encima sin perder la partida.
