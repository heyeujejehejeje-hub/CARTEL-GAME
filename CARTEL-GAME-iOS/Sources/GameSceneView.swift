import SwiftUI
import SceneKit

struct GameSceneView: UIViewRepresentable {
    let moveDirection: String
    let moveTick: Int

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.scene = makeScene(coordinator: context.coordinator)
        view.backgroundColor = UIColor(red: 0.08, green: 0.10, blue: 0.12, alpha: 1)
        view.allowsCameraControl = true
        view.antialiasingMode = .multisampling4X
        view.isPlaying = true
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        guard context.coordinator.lastMoveTick != moveTick else { return }
        context.coordinator.lastMoveTick = moveTick

        let step: Float = 1.1
        let delta: (Float, Float)
        switch moveDirection {
        case "up": delta = (0, -step)
        case "down": delta = (0, step)
        case "left": delta = (-step, 0)
        case "right": delta = (step, 0)
        default: return
        }
        let move = SCNAction.moveBy(x: CGFloat(delta.0), y: 0, z: CGFloat(delta.1), duration: 0.2)
        move.timingMode = .easeOut
        context.coordinator.playerNode?.runAction(move)
    }

    final class Coordinator {
        var playerNode: SCNNode?
        var lastMoveTick = 0
    }

    private func makeScene(coordinator: Coordinator) -> SCNScene {
        let scene = SCNScene()
        scene.background.contents = UIColor(red: 0.08, green: 0.10, blue: 0.12, alpha: 1)

        let cameraNode = SCNNode()
        cameraNode.camera = SCNCamera()
        cameraNode.position = SCNVector3(0, 13, 20)
        cameraNode.eulerAngles = SCNVector3(-0.48, 0, 0)
        scene.rootNode.addChildNode(cameraNode)

        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.color = UIColor(white: 0.65, alpha: 1)
        scene.rootNode.addChildNode(ambient)

        let sun = SCNNode()
        sun.light = SCNLight()
        sun.light?.type = .directional
        sun.light?.intensity = 850
        sun.eulerAngles = SCNVector3(-0.8, 0.4, 0)
        scene.rootNode.addChildNode(sun)

        let ground = SCNFloor()
        ground.reflectivity = 0
        let groundNode = SCNNode(geometry: ground)
        groundNode.geometry?.firstMaterial?.diffuse.contents = UIColor(red: 0.20, green: 0.22, blue: 0.20, alpha: 1)
        scene.rootNode.addChildNode(groundNode)

        let road = SCNBox(width: 8, height: 0.08, length: 90, chamferRadius: 0)
        road.firstMaterial?.diffuse.contents = UIColor.darkGray
        let roadNode = SCNNode(geometry: road)
        roadNode.position = SCNVector3(0, 0.05, 0)
        scene.rootNode.addChildNode(roadNode)

        for z in stride(from: -40.0, through: 40.0, by: 8.0) {
            let dash = SCNBox(width: 0.16, height: 0.1, length: 3.5, chamferRadius: 0)
            dash.firstMaterial?.diffuse.contents = UIColor.systemYellow
            let node = SCNNode(geometry: dash)
            node.position = SCNVector3(0, 0.12, z)
            scene.rootNode.addChildNode(node)
        }

        for side in [-1.0, 1.0] {
            for index in 0..<7 {
                let height = CGFloat(4 + (index % 3) * 2)
                let building = SCNBox(width: 5, height: height, length: 6, chamferRadius: 0.12)
                building.firstMaterial?.diffuse.contents = UIColor(red: 0.28, green: 0.29, blue: 0.28, alpha: 1)
                let node = SCNNode(geometry: building)
                node.position = SCNVector3(Float(side * 7.5), Float(height / 2), Float(index * 12 - 36))
                scene.rootNode.addChildNode(node)
            }
        }

        let player = SCNCapsule(capRadius: 0.42, height: 1.8)
        player.firstMaterial?.diffuse.contents = UIColor.systemOrange
        let playerNode = SCNNode(geometry: player)
        playerNode.position = SCNVector3(0, 1, 7)
        playerNode.name = "localPlayer"
        coordinator.playerNode = playerNode
        scene.rootNode.addChildNode(playerNode)

        // NPCs follow simple local walking routes; no network connection is used.
        for index in 0..<4 {
            let npc = SCNCapsule(capRadius: 0.34, height: 1.7)
            npc.firstMaterial?.diffuse.contents = UIColor(red: 0.22, green: 0.48, blue: 0.72, alpha: 1)
            let npcNode = SCNNode(geometry: npc)
            let laneX: Float = index % 2 == 0 ? -2.2 : 2.2
            npcNode.position = SCNVector3(laneX, 0.9, Float(index * 5 - 8))
            let walkOut = SCNAction.moveBy(x: index % 2 == 0 ? 0.8 : -0.8, y: 0, z: 0, duration: 2.4)
            let walkBack = SCNAction.moveBy(x: index % 2 == 0 ? -0.8 : 0.8, y: 0, z: 0, duration: 2.4)
            let pause = SCNAction.wait(duration: 0.5)
            npcNode.runAction(.repeatForever(.sequence([walkOut, pause, walkBack, pause])))
            scene.rootNode.addChildNode(npcNode)
        }

        // Provisional parked pickup; the original 3D vehicle model will replace it.
        let truck = SCNNode()
        truck.name = "armoredPickupPlaceholder"

        let body = SCNBox(width: 2.25, height: 0.85, length: 4.2, chamferRadius: 0.12)
        body.firstMaterial?.diffuse.contents = UIColor(red: 0.16, green: 0.18, blue: 0.17, alpha: 1)
        let bodyNode = SCNNode(geometry: body)
        bodyNode.position = SCNVector3(0, 0.95, 0)
        truck.addChildNode(bodyNode)

        let cabin = SCNBox(width: 1.9, height: 0.85, length: 1.8, chamferRadius: 0.08)
        cabin.firstMaterial?.diffuse.contents = UIColor(red: 0.12, green: 0.14, blue: 0.14, alpha: 1)
        let cabinNode = SCNNode(geometry: cabin)
        cabinNode.position = SCNVector3(0, 1.72, -0.25)
        truck.addChildNode(cabinNode)

        let bumper = SCNBox(width: 2.35, height: 0.22, length: 0.25, chamferRadius: 0.03)
        bumper.firstMaterial?.diffuse.contents = UIColor.darkGray
        let bumperNode = SCNNode(geometry: bumper)
        bumperNode.position = SCNVector3(0, 0.55, 2.15)
        truck.addChildNode(bumperNode)

        for x: Float in [-1.12, 1.12] {
            for z: Float in [-1.35, 1.35] {
                let wheel = SCNCylinder(radius: 0.43, height: 0.24)
                wheel.firstMaterial?.diffuse.contents = UIColor(white: 0.035, alpha: 1)
                let wheelNode = SCNNode(geometry: wheel)
                wheelNode.eulerAngles.z = .pi / 2
                wheelNode.position = SCNVector3(x, 0.48, z)
                truck.addChildNode(wheelNode)
            }
        }
        truck.position = SCNVector3(4.8, 0, 5)
        scene.rootNode.addChildNode(truck)

        return scene
    }
}
