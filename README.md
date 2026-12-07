# CARTEL-GAME — Offline iPhone

Proyecto nativo para iPhone, sin Unity y sin dependencias online para jugar.

## Base técnica
- SwiftUI para interfaz y selección de equipo.
- SceneKit para la primera escena 3D.
- UserDefaults para guardar el equipo elegido localmente.
- Sin cuentas, servidores ni multiplayer.

## Estado
Esta rama contiene una base inicial de interfaz y escena 3D. El mapa completo, modelos 3D originales, NPCs avanzados, vehículos, animaciones, vestuario, emblemas y radio se incorporarán por etapas. Los recursos del repositorio anterior no se copian automáticamente: hay que importar sus archivos originales.

## Abrir y compilar
Requiere macOS con Xcode y XcodeGen:

```sh
brew install xcodegen
cd CARTEL-GAME/CARTEL-GAME-iOS
xcodegen generate
open CARTEL-GAME.xcodeproj
```

El juego no necesita internet para jugar. GitHub Actions puede compilar un IPA sin firma; instalarlo en un iPhone requiere una firma válida.
