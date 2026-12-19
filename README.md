# Polvo y Chatarra (CarDakar)

Rally cutre por el desierto en Godot 4.8: pantalla partida para 1-4 jugadores o online (un jugador por móvil, código de sala), 100 coches por carrera, 60 segundos, mejoras, combustible y garrafas, clima (vendaval, tormenta de arena, tormenta eléctrica) y 96 rivales fijos que compran sus propias mejoras.

## Actualizaciones automáticas
Cada cambio que se sube a `main` lo compila GitHub Actions (`.github/workflows/apk.yml`) y lo publica solo en la release `latest`:
- APK: https://github.com/Cimentacion/CarDakar/releases/latest/download/PolvoYChatarra.apk
- Windows: https://github.com/Cimentacion/CarDakar/releases/latest/download/PolvoYChatarra_Windows.zip

El número de versión sube solo (build + 3). El juego mira esa release al abrirse y, si hay una más nueva, la descarga y abre el instalador.

## Firma
`firma/polvo.keystore` (alias `androiddebugkey`, contraseña `android`) firma siempre el APK para que se instale encima sin perder la partida. Es una clave de pruebas: no usarla para Google Play.
