import SwiftUI
import SceneKit

struct GameSceneView: UIViewRepresentable {
    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.scene = makeScene()
        view.backgroundColor = UIColor(red: 0.08, green: 0.10, blue: 0.12, alpha: 1)
        view.allowsCameraControl = true
        view.antialiasingMode = .multisampling4X
        view.isPlaying = true
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {}

    private func makeScene() -> SCNScene {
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
        scene.rootNode.addChildNode(playerNode)

        for index in 0..<4 {
            let npc = SCNCapsule(capRadius: 0.34, height: 1.7)
            npc.firstMaterial?.diffuse.contents = UIColor(red: 0.22, green: 0.48, blue: 0.72, alpha: 1)
            let npcNode = SCNNode(geometry: npc)
            npcNode.position = SCNVector3(Float(index % 2 == 0 ? -2.2 : 2.2), 0.9, Float(index * 5 - 8))
            scene.rootNode.addChildNode(npcNode)
        }
        return scene
    }
}
