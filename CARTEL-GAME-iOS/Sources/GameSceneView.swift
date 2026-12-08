import SwiftUI
import SceneKit

struct GameSceneView: UIViewRepresentable {
    let moveDirection: String
    let moveTick: Int
    let isDriving: Bool

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.scene = makeScene(coordinator: context.coordinator)
        view.backgroundColor = UIColor(red: 0.08, green: 0.10, blue: 0.12, alpha: 1)
        view.allowsCameraControl = false
        view.antialiasingMode = .multisampling4X
        view.preferredFramesPerSecond = 60
        view.isPlaying = true
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        let coordinator = context.coordinator

        // Entering and leaving the pickup now transfers control instead of moving
        // an invisible, separate vehicle across the map.
        if coordinator.lastDrivingState != isDriving,
           let player = coordinator.playerNode,
           let truck = coordinator.truckNode {
            if isDriving {
                truck.position = SCNVector3(player.position.x + 2.5, 0, player.position.z)
                player.isHidden = true
            } else {
                player.position = SCNVector3(truck.position.x - 2.5, 0, truck.position.z)
                player.isHidden = false
            }
            coordinator.lastDrivingState = isDriving
            coordinator.followCamera(target: isDriving ? truck : player)
        }

        guard coordinator.lastMoveTick != moveTick else { return }
        coordinator.lastMoveTick = moveTick

        let step: Float = isDriving ? 2.0 : 1.1
        let delta: (Float, Float)
        switch moveDirection {
        case "up": delta = (0, -step)
        case "down": delta = (0, step)
        case "left": delta = (-step, 0)
        case "right": delta = (step, 0)
        default: return
        }

        let target = isDriving ? coordinator.truckNode : coordinator.playerNode
        guard let target else { return }
        let destination = SCNVector3(
            min(max(target.position.x + delta.0, -22), 22),
            target.position.y,
            min(max(target.position.z + delta.1, -58), 58)
        )
        let move = SCNAction.move(to: destination, duration: isDriving ? 0.24 : 0.2)
        move.timingMode = .easeOut
        target.runAction(.sequence([
            move,
            .run { _ in coordinator.followCamera(target: target) }
        ]))

        if isDriving {
            switch moveDirection {
            case "up": target.eulerAngles.y = 0
            case "down": target.eulerAngles.y = .pi
            case "left": target.eulerAngles.y = -.pi / 2
            case "right": target.eulerAngles.y = .pi / 2
            default: break
            }
        }
    }

    final class Coordinator {
        var playerNode: SCNNode?
        var truckNode: SCNNode?
        var cameraNode: SCNNode?
        var lastMoveTick = 0
        var lastDrivingState = false

        func followCamera(target: SCNNode) {
            guard let cameraNode else { return }
            let position = target.presentation.position
            let destination = SCNVector3(position.x, position.y + 17, position.z + 23)
            SCNTransaction.begin()
            SCNTransaction.animationDuration = 0.22
            cameraNode.position = destination
            SCNTransaction.commit()
        }
    }

    private func makeScene(coordinator: Coordinator) -> SCNScene {
        let scene = SCNScene()
        scene.background.contents = UIColor(red: 0.36, green: 0.48, blue: 0.55, alpha: 1)
        scene.fogColor = UIColor(red: 0.48, green: 0.48, blue: 0.43, alpha: 1)
        scene.fogStartDistance = 48
        scene.fogEndDistance = 135
        scene.fogDensityExponent = 1.25

        let cameraNode = SCNNode()
        cameraNode.camera = SCNCamera()
        cameraNode.position = SCNVector3(0, 17, 23)
        cameraNode.eulerAngles = SCNVector3(-0.53, 0, 0)
        coordinator.cameraNode = cameraNode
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

        addRoad(width: 8, length: 120, position: SCNVector3(0, 0.05, 0), to: scene)

        // Dusty shoulders and gravel patches create a transition from asphalt
        // to the neighborhood lots instead of a single endless flat floor.
        for side: Float in [-1, 1] {
            let shoulder = SCNBox(width: 8.5, height: 0.035, length: 120, chamferRadius: 0)
            shoulder.firstMaterial?.diffuse.contents = UIColor(red: 0.34, green: 0.29, blue: 0.21, alpha: 1)
            let shoulderNode = SCNNode(geometry: shoulder)
            shoulderNode.position = SCNVector3(side * 8.1, 0.025, 0)
            scene.rootNode.addChildNode(shoulderNode)

            for index in 0..<34 {
                let pebble = SCNSphere(radius: CGFloat(0.07 + (index % 3) * 0.025))
                pebble.firstMaterial?.diffuse.contents = index % 2 == 0
                    ? UIColor(red: 0.42, green: 0.36, blue: 0.27, alpha: 1)
                    : UIColor(red: 0.25, green: 0.24, blue: 0.20, alpha: 1)
                let pebbleNode = SCNNode(geometry: pebble)
                let x = side * Float(4.8 + (index % 5) * 1.2)
                let z = Float((index * 17) % 112 - 56)
                pebbleNode.position = SCNVector3(x, 0.09, z)
                scene.rootNode.addChildNode(pebbleNode)
            }
        }

        for z in stride(from: -54.0, through: 54.0, by: 8.0) {
            let dash = SCNBox(width: 0.16, height: 0.1, length: 3.5, chamferRadius: 0)
            dash.firstMaterial?.diffuse.contents = UIColor.systemYellow
            let node = SCNNode(geometry: dash)
            node.position = SCNVector3(0, 0.12, z)
            scene.rootNode.addChildNode(node)
        }

        // Side streets make the playable area feel like a connected neighborhood.
        for z: Float in [-36, 0, 36] {
            addRoad(width: 44, length: 6, position: SCNVector3(0, 0.045, z), to: scene)
            for x: Float in stride(from: -18.0, through: 18.0, by: 6.0) {
                let dash = SCNBox(width: 3.0, height: 0.1, length: 0.14, chamferRadius: 0)
                dash.firstMaterial?.diffuse.contents = UIColor.white.withAlphaComponent(0.65)
                let mark = SCNNode(geometry: dash)
                mark.position = SCNVector3(x, 0.11, z)
                scene.rootNode.addChildNode(mark)
            }
        }

        // Blocks, houses, trees and street lights are generated locally.
        for row in 0..<8 {
            let z = Float(row * 14 - 49)
            for side: Float in [-1, 1] {
                let x = side * 12.5
                let height = CGFloat(4 + (row % 3) * 2)
                let building = SCNBox(width: 6.5, height: height, length: 7.5, chamferRadius: 0.12)
                building.firstMaterial?.diffuse.contents = row % 2 == 0
                    ? UIColor(red: 0.31, green: 0.29, blue: 0.25, alpha: 1)
                    : UIColor(red: 0.25, green: 0.29, blue: 0.30, alpha: 1)
                let node = SCNNode(geometry: building)
                node.position = SCNVector3(x, Float(height / 2), z)
                scene.rootNode.addChildNode(node)

                let door = SCNBox(width: 0.9, height: 1.8, length: 0.08, chamferRadius: 0.02)
                door.firstMaterial?.diffuse.contents = UIColor(red: 0.12, green: 0.10, blue: 0.08, alpha: 1)
                let doorNode = SCNNode(geometry: door)
                doorNode.position = SCNVector3(x, 0.9, z + 3.8)
                scene.rootNode.addChildNode(doorNode)

                // Facade trim, upper windows and a roof edge break up the
                // plain block silhouette while keeping everything procedural.
                let roofTrim = SCNBox(width: 6.72, height: 0.18, length: 7.72, chamferRadius: 0.025)
                roofTrim.firstMaterial?.diffuse.contents = UIColor(red: 0.16, green: 0.15, blue: 0.13, alpha: 1)
                let trimNode = SCNNode(geometry: roofTrim)
                trimNode.position = SCNVector3(x, Float(height) + 0.09, z)
                scene.rootNode.addChildNode(trimNode)

                for windowSide: Float in [-1, 1] {
                    let frame = SCNBox(width: 1.22, height: 1.12, length: 0.13, chamferRadius: 0.025)
                    frame.firstMaterial?.diffuse.contents = UIColor(red: 0.12, green: 0.10, blue: 0.085, alpha: 1)
                    let frameNode = SCNNode(geometry: frame)
                    frameNode.position = SCNVector3(x + windowSide * 1.75, Float(height) * 0.67, z + 3.82)
                    scene.rootNode.addChildNode(frameNode)

                    let glass = SCNBox(width: 0.98, height: 0.88, length: 0.035, chamferRadius: 0.01)
                    glass.firstMaterial?.diffuse.contents = UIColor(red: 0.20, green: 0.31, blue: 0.34, alpha: 1)
                    let glassNode = SCNNode(geometry: glass)
                    glassNode.position = SCNVector3(x + windowSide * 1.75, Float(height) * 0.67, z + 3.91)
                    scene.rootNode.addChildNode(glassNode)

                    let sill = SCNBox(width: 1.38, height: 0.10, length: 0.24, chamferRadius: 0.015)
                    sill.firstMaterial?.diffuse.contents = UIColor(red: 0.65, green: 0.57, blue: 0.43, alpha: 1)
                    let sillNode = SCNNode(geometry: sill)
                    sillNode.position = SCNVector3(x + windowSide * 1.75, Float(height) * 0.67 - 0.62, z + 3.92)
                    scene.rootNode.addChildNode(sillNode)
                }

                addTree(at: SCNVector3(side * 19, 0, z + 3), to: scene)
                addStreetLight(at: SCNVector3(side * 5.5, 0, z + 4.5), to: scene)

                // Neighborhood storefronts reinforce the Mexican barrio/ranch setting.
                let storefronts: [Int: String] = [1: "TALLER", 3: "ABARROTES", 5: "TAQUERÍA", 6: "REFACCIONES"]
                if let title = storefronts[row] {
                    addNeighborhoodSign(title: title, at: SCNVector3(x, Float(height) + 0.7, z + 3.86), to: scene)
                }
            }
        }

        let playerNode = makeCharacter(
            modelName: "player_character",
            shirtColor: UIColor(red: 0.20, green: 0.22, blue: 0.24, alpha: 1),
            skinColor: UIColor(red: 0.62, green: 0.39, blue: 0.25, alpha: 1),
            index: 0
        )
        playerNode.position = SCNVector3(-1.8, 0, 8)
        playerNode.name = "localPlayer"
        coordinator.playerNode = playerNode
        scene.rootNode.addChildNode(playerNode)
        coordinator.followCamera(target: playerNode)

        // Offline NPC pedestrians follow simple local walking routes.
        let npcShirts: [UIColor] = [
            UIColor(red: 0.30, green: 0.39, blue: 0.52, alpha: 1),
            UIColor(red: 0.48, green: 0.24, blue: 0.18, alpha: 1),
            UIColor(red: 0.20, green: 0.38, blue: 0.28, alpha: 1),
            UIColor(red: 0.54, green: 0.48, blue: 0.35, alpha: 1)
        ]
        for index in 0..<8 {
            let npcNode = makeCharacter(
                modelName: "npc_character",
                shirtColor: npcShirts[index % npcShirts.count],
                skinColor: UIColor(red: 0.60 + CGFloat(index % 3) * 0.035, green: 0.37, blue: 0.23, alpha: 1),
                index: index + 1
            )
            let laneX: Float = index % 2 == 0 ? -2.2 : 2.2
            npcNode.position = SCNVector3(laneX, 0, Float(index * 10 - 35))
            let direction: Float = index % 2 == 0 ? 0.8 : -0.8
            let walkOut = SCNAction.moveBy(x: CGFloat(direction), y: 0, z: 0, duration: 2.4)
            let walkBack = SCNAction.moveBy(x: CGFloat(-direction), y: 0, z: 0, duration: 2.4)
            let pause = SCNAction.wait(duration: 0.5)
            npcNode.runAction(.repeatForever(.sequence([walkOut, pause, walkBack, pause])))
            scene.rootNode.addChildNode(npcNode)
        }

        coordinator.truckNode = makeArmoredPickup()
        coordinator.truckNode?.position = SCNVector3(2.5, 0, 8)
        if let truck = coordinator.truckNode { scene.rootNode.addChildNode(truck) }

        return scene
    }

    private func makeCharacter(modelName: String, shirtColor: UIColor, skinColor: UIColor, index: Int) -> SCNNode {
        if let url = Bundle.main.url(forResource: modelName, withExtension: "usdz"),
           let loadedScene = try? SCNScene(url: url, options: nil) {
            let model = loadedScene.rootNode.clone()
            model.scale = SCNVector3(0.95, 0.95, 0.95)
            model.name = modelName
            return model
        }

        let character = SCNNode()
        character.name = "proceduralCharacter_\(index)"

        let torso = SCNCapsule(capRadius: 0.31, height: 0.86)
        torso.firstMaterial?.diffuse.contents = shirtColor
        let torsoNode = SCNNode(geometry: torso)
        torsoNode.position = SCNVector3(0, 1.13, 0)
        character.addChildNode(torsoNode)

        let belt = SCNBox(width: 0.58, height: 0.09, length: 0.31, chamferRadius: 0.025)
        belt.firstMaterial?.diffuse.contents = UIColor(red: 0.13, green: 0.10, blue: 0.08, alpha: 1)
        let beltNode = SCNNode(geometry: belt)
        beltNode.position = SCNVector3(0, 0.77, 0)
        character.addChildNode(beltNode)

        let neck = SCNCylinder(radius: 0.105, height: 0.18)
        neck.firstMaterial?.diffuse.contents = skinColor
        let neckNode = SCNNode(geometry: neck)
        neckNode.position = SCNVector3(0, 1.62, 0)
        character.addChildNode(neckNode)

        let head = SCNSphere(radius: 0.245)
        head.segmentCount = 20
        head.firstMaterial?.diffuse.contents = skinColor
        let headNode = SCNNode(geometry: head)
        headNode.position = SCNVector3(0, 1.83, 0)
        character.addChildNode(headNode)

        // Small facial features give the fallback character a readable face
        // instead of the featureless placeholder sphere.
        for side: Float in [-1, 1] {
            let eye = SCNSphere(radius: 0.027)
            eye.firstMaterial?.diffuse.contents = UIColor(white: 0.045, alpha: 1)
            let eyeNode = SCNNode(geometry: eye)
            eyeNode.position = SCNVector3(side * 0.082, 1.86, 0.224)
            character.addChildNode(eyeNode)

            let brow = SCNBox(width: 0.085, height: 0.025, length: 0.025, chamferRadius: 0.01)
            brow.firstMaterial?.diffuse.contents = UIColor(red: 0.10, green: 0.07, blue: 0.055, alpha: 1)
            let browNode = SCNNode(geometry: brow)
            browNode.position = SCNVector3(side * 0.082, 1.925, 0.218)
            character.addChildNode(browNode)
        }
        let nose = SCNSphere(radius: 0.045)
        nose.firstMaterial?.diffuse.contents = skinColor
        let noseNode = SCNNode(geometry: nose)
        noseNode.scale = SCNVector3(0.75, 1, 0.75)
        noseNode.position = SCNVector3(0, 1.79, 0.235)
        character.addChildNode(noseNode)

        let hair = SCNSphere(radius: 0.25)
        hair.firstMaterial?.diffuse.contents = UIColor(red: 0.075, green: 0.055, blue: 0.045, alpha: 1)
        let hairNode = SCNNode(geometry: hair)
        hairNode.scale = SCNVector3(1, 0.46, 1)
        hairNode.position = SCNVector3(0, 2.00, -0.015)
        character.addChildNode(hairNode)

        for side: Float in [-1, 1] {
            let arm = SCNCapsule(capRadius: 0.115, height: 0.67)
            arm.firstMaterial?.diffuse.contents = shirtColor
            let armNode = SCNNode(geometry: arm)
            armNode.position = SCNVector3(side * 0.39, 1.16, 0)
            armNode.eulerAngles.z = side * -0.10
            character.addChildNode(armNode)

            let leg = SCNCapsule(capRadius: 0.14, height: 0.78)
            leg.firstMaterial?.diffuse.contents = UIColor(red: 0.12, green: 0.13, blue: 0.15, alpha: 1)
            let legNode = SCNNode(geometry: leg)
            legNode.position = SCNVector3(side * 0.17, 0.43, 0)
            character.addChildNode(legNode)

            let shoe = SCNBox(width: 0.31, height: 0.15, length: 0.42, chamferRadius: 0.035)
            shoe.firstMaterial?.diffuse.contents = UIColor(red: 0.10, green: 0.075, blue: 0.055, alpha: 1)
            let shoeNode = SCNNode(geometry: shoe)
            shoeNode.position = SCNVector3(side * 0.17, 0.09, 0.055)
            character.addChildNode(shoeNode)
        }

        let chain = SCNTorus(ringRadius: 0.145, pipeRadius: 0.022)
        chain.firstMaterial?.diffuse.contents = UIColor(red: 0.83, green: 0.62, blue: 0.20, alpha: 1)
        let chainNode = SCNNode(geometry: chain)
        chainNode.eulerAngles.x = .pi / 2
        chainNode.position = SCNVector3(0, 1.48, 0.015)
        character.addChildNode(chainNode)

        // Gold wrist accessories and a subtle shirt detail.
        for side: Float in [-1, 1] {
            let bracelet = SCNTorus(ringRadius: 0.105, pipeRadius: 0.018)
            bracelet.firstMaterial?.diffuse.contents = UIColor(red: 0.88, green: 0.68, blue: 0.25, alpha: 1)
            let braceletNode = SCNNode(geometry: bracelet)
            braceletNode.eulerAngles.x = .pi / 2
            braceletNode.position = SCNVector3(side * 0.39, 0.91, 0)
            character.addChildNode(braceletNode)
        }
        let shirtSeam = SCNBox(width: 0.025, height: 0.56, length: 0.012, chamferRadius: 0)
        shirtSeam.firstMaterial?.diffuse.contents = UIColor.white.withAlphaComponent(0.18)
        let seamNode = SCNNode(geometry: shirtSeam)
        seamNode.position = SCNVector3(0, 1.17, 0.315)
        character.addChildNode(seamNode)

        let idleUp = SCNAction.moveBy(x: 0, y: 0.025, z: 0, duration: 0.8)
        let idleDown = SCNAction.moveBy(x: 0, y: -0.025, z: 0, duration: 0.8)
        character.runAction(.repeatForever(.sequence([idleUp, idleDown])))
        return character
    }

    private func addRoad(width: CGFloat, length: CGFloat, position: SCNVector3, to scene: SCNScene) {
        let road = SCNBox(width: width, height: 0.08, length: length, chamferRadius: 0)
        road.firstMaterial?.diffuse.contents = UIColor.darkGray
        let node = SCNNode(geometry: road)
        node.position = position
        scene.rootNode.addChildNode(node)
    }

    private func addNeighborhoodSign(title: String, at position: SCNVector3, to scene: SCNScene) {
        let board = SCNBox(width: 4.8, height: 0.9, length: 0.12, chamferRadius: 0.04)
        board.firstMaterial?.diffuse.contents = UIColor(red: 0.12, green: 0.10, blue: 0.08, alpha: 1)
        let boardNode = SCNNode(geometry: board)
        boardNode.position = position
        scene.rootNode.addChildNode(boardNode)

        let lettering = SCNText(string: title, extrusionDepth: 0.01)
        lettering.font = UIFont.boldSystemFont(ofSize: 7)
        lettering.flatness = 0.2
        lettering.firstMaterial?.diffuse.contents = UIColor(red: 0.94, green: 0.78, blue: 0.42, alpha: 1)
        let textNode = SCNNode(geometry: lettering)
        let (minimum, maximum) = lettering.boundingBox
        let width = max(maximum.x - minimum.x, 1)
        let height = max(maximum.y - minimum.y, 1)
        let scale = min(0.48 / CGFloat(height), 3.8 / CGFloat(width))
        textNode.scale = SCNVector3(Float(scale), Float(scale), Float(scale))
        let scaledTextWidth = Float(CGFloat(width) * scale)
        let scaledTextHeight = Float(CGFloat(height) * scale)
        let halfTextWidth = scaledTextWidth / 2
        let halfTextHeight = scaledTextHeight / 2
        let textX = position.x - halfTextWidth
        let textY = position.y - halfTextHeight
        let textZ = position.z + Float(0.08)
        textNode.position = SCNVector3(textX, textY, textZ)
        scene.rootNode.addChildNode(textNode)
    }

    private func addTree(at position: SCNVector3, to scene: SCNScene) {
        let trunk = SCNCylinder(radius: 0.22, height: 1.5)
        trunk.firstMaterial?.diffuse.contents = UIColor.brown
        let trunkNode = SCNNode(geometry: trunk)
        trunkNode.position = SCNVector3(position.x, 0.75, position.z)
        scene.rootNode.addChildNode(trunkNode)

        let crown = SCNSphere(radius: 1.05)
        crown.firstMaterial?.diffuse.contents = UIColor(red: 0.12, green: 0.28, blue: 0.16, alpha: 1)
        let crownNode = SCNNode(geometry: crown)
        crownNode.position = SCNVector3(position.x, 2.0, position.z)
        scene.rootNode.addChildNode(crownNode)
    }

    private func addStreetLight(at position: SCNVector3, to scene: SCNScene) {
        let pole = SCNCylinder(radius: 0.07, height: 4.2)
        pole.firstMaterial?.diffuse.contents = UIColor(white: 0.12, alpha: 1)
        let poleNode = SCNNode(geometry: pole)
        poleNode.position = SCNVector3(position.x, 2.1, position.z)
        scene.rootNode.addChildNode(poleNode)

        let lamp = SCNSphere(radius: 0.22)
        lamp.firstMaterial?.diffuse.contents = UIColor.systemYellow
        let lampNode = SCNNode(geometry: lamp)
        lampNode.position = SCNVector3(position.x, 4.2, position.z)
        scene.rootNode.addChildNode(lampNode)
    }

    private func makeArmoredPickup() -> SCNNode {
        if let url = Bundle.main.url(forResource: "armored_pickup", withExtension: "usdz"),
           let loadedScene = try? SCNScene(url: url, options: nil) {
            let importedTruck = loadedScene.rootNode.clone()
            importedTruck.name = "armoredPickup"
            importedTruck.scale = SCNVector3(1, 1, 1)
            return importedTruck
        }

        let truck = SCNNode()
        truck.name = "armoredPickup"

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

        let glassMaterial = SCNMaterial()
        glassMaterial.diffuse.contents = UIColor(red: 0.055, green: 0.09, blue: 0.105, alpha: 1)
        glassMaterial.metalness.contents = 0.25
        glassMaterial.roughness.contents = 0.22
        let windshield = SCNBox(width: 1.52, height: 0.48, length: 0.035, chamferRadius: 0.025)
        windshield.firstMaterial = glassMaterial
        let windshieldNode = SCNNode(geometry: windshield)
        windshieldNode.position = SCNVector3(0, 1.78, 0.675)
        truck.addChildNode(windshieldNode)

        for side: Float in [-1, 1] {
            let sideWindow = SCNBox(width: 0.035, height: 0.46, length: 1.15, chamferRadius: 0.02)
            sideWindow.firstMaterial = glassMaterial
            let windowNode = SCNNode(geometry: sideWindow)
            windowNode.position = SCNVector3(side * 0.965, 1.78, -0.25)
            truck.addChildNode(windowNode)

            let fender = SCNTorus(ringRadius: 0.49, pipeRadius: 0.075)
            fender.firstMaterial?.diffuse.contents = UIColor(white: 0.09, alpha: 1)
            let fenderNode = SCNNode(geometry: fender)
            fenderNode.eulerAngles.y = .pi / 2
            fenderNode.position = SCNVector3(side * 1.105, 0.48, 1.35)
            truck.addChildNode(fenderNode)
        }

        let roof = SCNBox(width: 2.0, height: 0.12, length: 1.95, chamferRadius: 0.06)
        roof.firstMaterial?.diffuse.contents = UIColor(red: 0.10, green: 0.12, blue: 0.115, alpha: 1)
        let roofNode = SCNNode(geometry: roof)
        roofNode.position = SCNVector3(0, 2.17, -0.25)
        truck.addChildNode(roofNode)

        let grille = SCNBox(width: 0.82, height: 0.30, length: 0.045, chamferRadius: 0.025)
        grille.firstMaterial?.diffuse.contents = UIColor(white: 0.055, alpha: 1)
        let grilleNode = SCNNode(geometry: grille)
        grilleNode.position = SCNVector3(0, 0.94, 2.125)
        truck.addChildNode(grilleNode)

        for side: Float in [-1, 1] {
            let headlight = SCNBox(width: 0.36, height: 0.23, length: 0.06, chamferRadius: 0.035)
            headlight.firstMaterial?.diffuse.contents = UIColor(red: 0.92, green: 0.78, blue: 0.48, alpha: 1)
            let lightNode = SCNNode(geometry: headlight)
            lightNode.position = SCNVector3(side * 0.78, 1.05, 2.13)
            truck.addChildNode(lightNode)
        }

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
        return truck
    }
}
