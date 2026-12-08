import SwiftUI

private enum GameTeam: String, CaseIterable, Identifiable {
    case cdn = "CDN", metros = "METROS", escorpion = "ESCORPIÓN", mf = "MF"
    case cdjn = "CDJN", cds = "CDS", familia = "LA FAMILIA MICHOACANA"
    var id: String { rawValue }
}

private enum GamePanel: String, Identifiable {
    case shop, wardrobe, house, npc, radio
    var id: String { rawValue }
}

@MainActor
private final class LocalGameProgress: ObservableObject {
    @Published private(set) var cash: Int
    @Published private(set) var visitedPoints: Int
    @Published private(set) var notice: String
    @Published private(set) var outfit: String
    @Published private(set) var npcMessage: String

    private let cashKey = "cartelGameOfflineCash"
    private let visitsKey = "cartelGameVisitedPoints"
    private let outfitKey = "cartelGameSelectedOutfit"

    init() {
        cash = UserDefaults.standard.integer(forKey: cashKey)
        visitedPoints = UserDefaults.standard.integer(forKey: visitsKey)
        outfit = UserDefaults.standard.string(forKey: outfitKey) ?? "Ropa urbana"
        notice = "Explora el barrio y descubre sus lugares."
        npcMessage = "Vecino: ¡Qué onda! Bienvenido al barrio."
    }

    func talkToNeighbor() {
        let lines = [
            "Vecino: ¡Qué onda, compa! Pásale a la tiendita por un refresco.",
            "Vecino: En el taller de la esquina siempre hay troca que arreglar.",
            "Vecino: La taquería prende el carbón cuando cae la tarde.",
            "Vecino: Date una vuelta por el rancho; hay caminos para explorar.",
            "Vecino: En el vestidor puedes armar tu estilo buchón o vaquero.",
            "Vecino: Pon la radio local mientras recorres el barrio, compa."
        ]
        npcMessage = lines.randomElement() ?? lines[0]
        notice = "Hablaste con un vecino."
    }

    func purchaseOutfit(_ name: String, cost: Int) {
        guard outfit != name else { notice = "Ya llevas ese conjunto."; return }
        guard cash >= cost else { notice = "No tienes suficiente dinero del juego."; return }
        cash -= cost
        outfit = name
        UserDefaults.standard.set(cash, forKey: cashKey)
        UserDefaults.standard.set(outfit, forKey: outfitKey)
        notice = "Conjunto equipado: \(name)."
    }

    func visitNextPoint() {
        guard visitedPoints < 5 else {
            notice = "Ya descubriste todos los puntos de esta ruta."
            return
        }
        visitedPoints += 1
        UserDefaults.standard.set(visitedPoints, forKey: visitsKey)
        if visitedPoints == 5 {
            cash += 100
            UserDefaults.standard.set(cash, forKey: cashKey)
            notice = "Ruta completada. Ganaste $100 del juego."
        } else {
            notice = "Punto descubierto: \(visitedPoints) de 5."
        }
    }
}

struct ContentView: View {
    @AppStorage("selectedGameTeam") private var selectedTeam = ""
    @State private var isPlaying = false

    var body: some View {
        ZStack {
            Color(red: 0.035, green: 0.045, blue: 0.055).ignoresSafeArea()
            if isPlaying { GameScreen(teamName: selectedTeam) { isPlaying = false } }
            else { teamSelection }
        }
        .preferredColorScheme(.dark)
        .statusBarHidden(isPlaying)
        .ignoresSafeArea(isPlaying ? .all : [])
    }

    private var teamSelection: some View {
        ScrollView {
            VStack(spacing: 22) {
                VStack(spacing: 6) {
                    Text("CARTEL-GAME").font(.system(size: 34, weight: .black, design: .rounded)).tracking(2)
                    Text("ELIGE TU EQUIPO").font(.headline).tracking(3).foregroundStyle(.white.opacity(0.65))
                }
                .padding(.top, 42)
                Text("Tu elección se guarda en este iPhone.").font(.subheadline).foregroundStyle(.white.opacity(0.6))
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(GameTeam.allCases) { team in
                        Button { selectedTeam = team.rawValue } label: {
                            VStack(spacing: 12) {
                                Image(systemName: selectedTeam == team.rawValue ? "checkmark.shield.fill" : "shield.lefthalf.filled")
                                    .font(.system(size: 30))
                                Text(team.rawValue).font(.system(size: 14, weight: .bold))
                                    .multilineTextAlignment(.center).minimumScaleFactor(0.75).lineLimit(2)
                            }
                            .frame(maxWidth: .infinity, minHeight: 104)
                            .background(selectedTeam == team.rawValue ? Color.orange.opacity(0.24) : Color.white.opacity(0.07))
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(selectedTeam == team.rawValue ? Color.orange : Color.white.opacity(0.12), lineWidth: 1.5))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                    }
                }
                Button { isPlaying = true } label: {
                    Text("ENTRAR AL JUEGO").font(.headline.weight(.black)).tracking(1.5)
                        .frame(maxWidth: .infinity).padding(.vertical, 17)
                        .background(selectedTeam.isEmpty ? Color.gray.opacity(0.35) : Color.orange)
                        .foregroundStyle(.black).clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .disabled(selectedTeam.isEmpty).padding(.top, 8)
                Text("MODO SIN CONEXIÓN · PARTIDA LOCAL").font(.caption2.weight(.semibold))
                    .tracking(1.5).foregroundStyle(.white.opacity(0.4)).padding(.bottom, 30)
            }
            .padding(.horizontal, 20)
        }
    }
}

private struct GameScreen: View {
    let teamName: String
    let onExit: () -> Void
    @State private var moveDirection = ""
    @State private var moveTick = 0
    @State private var isDriving = false
    @StateObject private var radio = LocalRadioPlayer()
    @StateObject private var progress = LocalGameProgress()
    @State private var activePanel: GamePanel?

    var body: some View {
        ZStack {
            GameSceneView(moveDirection: moveDirection, moveTick: moveTick, isDriving: isDriving)
                .ignoresSafeArea()
                .overlay {
                    GeometryReader { _ in
                        Color.clear
                            .contentShape(Rectangle())
                            .gesture(
                                DragGesture(minimumDistance: 22)
                                    .onEnded { value in
                                        let dx = value.translation.width
                                        let dy = value.translation.height
                                        guard max(abs(dx), abs(dy)) > 22 else { return }
                                        if abs(dx) > abs(dy) {
                                            moveDirection = dx > 0 ? "right" : "left"
                                        } else {
                                            moveDirection = dy > 0 ? "down" : "up"
                                        }
                                        moveTick += 1
                                    }
                            )
                    }
                }

            VStack(spacing: 0) {
                HStack(spacing: 9) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("CARTEL-GAME").font(.system(size: 13, weight: .black, design: .rounded)).tracking(1.2)
                        Text(teamName).font(.system(size: 9, weight: .bold)).foregroundStyle(.orange)
                    }
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(.black.opacity(0.58), in: Capsule())

                    Text("$\(progress.cash)")
                        .font(.system(size: 12, weight: .heavy, design: .rounded).monospacedDigit())
                        .foregroundStyle(.green)
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(.black.opacity(0.58), in: Capsule())

                    Spacer(minLength: 4)

                    hudButton(isDriving ? "figure.walk" : "car.fill", accessibility: isDriving ? "Bajar de la troca" : "Conducir") {
                        isDriving.toggle()
                    }
                    hudButton("music.note", accessibility: "Radio local") { activePanel = .radio }
                    hudButton("line.3.horizontal", accessibility: "Menú del juego") { activePanel = .house }
                    hudButton("xmark", accessibility: "Salir") { onExit() }
                }

                Spacer()

                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(isDriving ? "CONDUCCIÓN" : "EXPLORACIÓN")
                            .font(.system(size: 9, weight: .black)).tracking(1)
                        Text("DESLIZA PARA MOVERTE")
                            .font(.system(size: 8, weight: .medium)).foregroundStyle(.white.opacity(0.72))
                        Text(progress.notice)
                            .font(.system(size: 9, weight: .medium)).foregroundStyle(.white.opacity(0.85))
                            .lineLimit(2).frame(maxWidth: 190, alignment: .leading)
                    }
                    .padding(.horizontal, 12).padding(.vertical, 9)
                    .background(.black.opacity(0.62), in: RoundedRectangle(cornerRadius: 14))

                    Spacer()

                    HStack(spacing: 8) {
                        hudButton("bubble.left", accessibility: "Hablar con vecino") { activePanel = .npc }
                        hudButton("storefront", accessibility: "Tienda") { activePanel = .shop }
                        hudButton("tshirt", accessibility: "Vestidor") { activePanel = .wardrobe }
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 10)
            .padding(.bottom, 16)
        }
        .background(Color.black)
        .ignoresSafeArea()
        .sheet(item: $activePanel) { panel in
            GameLocationSheet(panel: panel, progress: progress, radio: radio)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    private func hudButton(_ symbol: String, accessibility: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 39, height: 39)
                .background(.black.opacity(0.62), in: Circle())
                .overlay(Circle().stroke(.white.opacity(0.18), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibility)
    }

    private func panelButton(_ title: String, icon: String, panel: GamePanel) -> some View {
        Button { activePanel = panel } label: {
            Label(title, systemImage: icon)
                .font(.system(size: 10, weight: .bold))
                .frame(maxWidth: .infinity).padding(.vertical, 10)
                .background(Color.white.opacity(0.09))
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
    }

    private var activityPanel: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Label("RUTA DE EXPLORACIÓN", systemImage: "map").font(.caption.bold()).foregroundStyle(.orange)
                Spacer()
                Text("\(progress.visitedPoints)/5 lugares").font(.caption2.monospacedDigit()).foregroundStyle(.white.opacity(0.7))
            }
            ProgressView(value: Double(progress.visitedPoints), total: 5).tint(.orange)
            HStack {
                Text(progress.notice).font(.system(size: 10)).foregroundStyle(.white.opacity(0.65)).lineLimit(2)
                Spacer(minLength: 6)
                Button("DESCUBRIR PUNTO") { progress.visitNextPoint() }
                    .font(.system(size: 10, weight: .bold)).tint(.orange)
                    .disabled(progress.visitedPoints >= 5)
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 9)
        .background(Color.white.opacity(0.055))
    }

    private var radioPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("RADIO LOCAL", systemImage: "music.note").font(.caption.bold()).foregroundStyle(.orange)
                Spacer()
                Button(radio.isPlaying ? "PAUSAR" : "REANUDAR") { radio.togglePlayback() }
                    .font(.caption2.bold()).disabled(radio.currentTrack == nil)
                Button("DETENER") { radio.stop() }.font(.caption2.bold()).disabled(radio.currentTrack == nil)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(radio.tracks) { track in
                        Button { radio.play(track) } label: {
                            Text(track.title).font(.caption2.weight(.semibold)).lineLimit(1)
                                .padding(.horizontal, 10).padding(.vertical, 8)
                                .background(radio.currentTrack?.id == track.id ? Color.orange.opacity(0.28) : Color.white.opacity(0.09))
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            Text(radio.status).font(.system(size: 10)).foregroundStyle(.white.opacity(0.55)).lineLimit(1)
        }
        .padding(.horizontal, 14).padding(.top, 10).padding(.bottom, 8)
        .background(Color.black.opacity(0.72))
    }

    private func moveButton(_ direction: String, symbol: String) -> some View {
        Button {
            moveDirection = direction
            moveTick += 1
        } label: {
            Image(systemName: symbol).font(.system(size: 20, weight: .bold)).foregroundStyle(.white)
                .frame(width: 54, height: 54).background(.black.opacity(0.68))
                .overlay(Circle().stroke(Color.white.opacity(0.55), lineWidth: 1)).clipShape(Circle())
        }
        .buttonStyle(.plain)
    }
}


private struct GameLocationSheet: View {
    let panel: GamePanel
    @ObservedObject var progress: LocalGameProgress
    @ObservedObject var radio: LocalRadioPlayer

    var body: some View {
        NavigationStack {
            List {
                if panel == .radio {
                    Section("RADIO LOCAL · SIN CONEXIÓN") {
                        ForEach(radio.tracks) { track in
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(track.title)
                                    Text(radio.currentTrack?.id == track.id ? radio.status : "Audio local")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                if radio.currentTrack?.id == track.id && radio.isPlaying {
                                    Button("Pausar") { radio.togglePlayback() }
                                } else {
                                    Button("Reproducir") { radio.play(track) }
                                }
                            }
                        }
                        Text("Los archivos de audio deben estar dentro de Resources para reproducirse.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                } else if panel == .npc {
                    Section("CONVERSACIÓN CON UN VECINO") {
                        Text(progress.npcMessage).foregroundStyle(.primary)
                        Button("Hablar de nuevo") { progress.talkToNeighbor() }
                        Text("Conversaciones sencillas sin conexión. Los vecinos todavía no tienen diálogo por proximidad.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                } else if panel == .shop {
                    Section("TIENDA DEL BARRIO · DINERO: $\(progress.cash)") {
                        Label("Refresco — $5", systemImage: "waterbottle").foregroundStyle(.primary)
                        Label("Botana — $10", systemImage: "takeoutbag.and.cup.and.straw").foregroundStyle(.primary)
                        Label("Accesorios y ropa — visita el vestidor", systemImage: "tshirt").foregroundStyle(.primary)
                        Text("La tiendita ya tiene identidad de barrio; las compras de consumibles todavía están pendientes.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                } else if panel == .wardrobe {
                    Section("VESTIDOR · DINERO: $\(progress.cash)") {
                        outfitRow("Ropa urbana de barrio", cost: 0)
                        outfitRow("Look buchón · cadena y esclava de oro", cost: 120)
                        outfitRow("Look vaquero norteño · botas y tejana", cost: 90)
                        outfitRow("Look deportivo", cost: 60)
                        outfitRow("Look táctico ficticio", cost: 75)
                        outfitRow("Look de fiesta · camisa y botas", cost: 100)
                    }
                } else {
                    Section("CASA DEL PERSONAJE") {
                        Label("Descanso", systemImage: "bed.double")
                        Text("Este es el primer menú del interior. La exploración física dentro de las habitaciones todavía está pendiente.")
                            .font(.caption).foregroundStyle(.secondary)
                        Label("Guardar progreso", systemImage: "externaldrive")
                        Text("El dinero, los puntos de exploración y el conjunto equipado se guardan localmente.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                Section("ESTADO") {
                    Text(progress.notice).font(.caption)
                    Text("Conjunto actual: \(progress.outfit)").font(.caption)
                }
            }
            .navigationTitle(panel == .radio ? "Radio local" : panel == .npc ? "Vecino" : panel == .shop ? "Tienda" : panel == .wardrobe ? "Vestidor" : "Casa")
            .navigationBarTitleDisplayMode(.inline)
        }
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private func outfitRow(_ name: String, cost: Int) -> some View {
        HStack {
            VStack(alignment: .leading) {
                Text(name)
                Text(cost == 0 ? "Gratis" : "$\(cost)").font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if progress.outfit == name {
                Label("Equipado", systemImage: "checkmark").font(.caption.bold()).foregroundStyle(.green)
            } else {
                Button(cost == 0 ? "Equipar" : "Comprar") {
                    progress.purchaseOutfit(name, cost: cost)
                }
                .font(.caption.bold())
            }
        }
    }
}
