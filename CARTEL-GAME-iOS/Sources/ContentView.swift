import SwiftUI

private enum GameTeam: String, CaseIterable, Identifiable {
    case cdn = "CDN"
    case metros = "METROS"
    case escorpion = "ESCORPIÓN"
    case mf = "MF"
    case cdjn = "CDJN"
    case cds = "CDS"
    case familia = "LA FAMILIA MICHOACANA"
    var id: String { rawValue }
}

struct ContentView: View {
    @AppStorage("selectedGameTeam") private var selectedTeam = ""
    @State private var isPlaying = false

    var body: some View {
        ZStack {
            Color(red: 0.035, green: 0.045, blue: 0.055).ignoresSafeArea()
            if isPlaying {
                GameScreen(teamName: selectedTeam) { isPlaying = false }
            } else {
                teamSelection
            }
        }
        .preferredColorScheme(.dark)
    }

    private var teamSelection: some View {
        ScrollView {
            VStack(spacing: 22) {
                VStack(spacing: 6) {
                    Text("CARTEL-GAME")
                        .font(.system(size: 34, weight: .black, design: .rounded))
                        .tracking(2)
                    Text("ELIGE TU EQUIPO")
                        .font(.headline)
                        .tracking(3)
                        .foregroundStyle(.white.opacity(0.65))
                }
                .padding(.top, 42)

                Text("Tu elección se guarda en este iPhone.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.6))

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(GameTeam.allCases) { team in
                        Button {
                            selectedTeam = team.rawValue
                        } label: {
                            VStack(spacing: 12) {
                                Image(systemName: selectedTeam == team.rawValue ? "checkmark.shield.fill" : "shield.lefthalf.filled")
                                    .font(.system(size: 30))
                                Text(team.rawValue)
                                    .font(.system(size: 14, weight: .bold))
                                    .multilineTextAlignment(.center)
                                    .minimumScaleFactor(0.75)
                                    .lineLimit(2)
                            }
                            .frame(maxWidth: .infinity, minHeight: 104)
                            .background(selectedTeam == team.rawValue ? Color.orange.opacity(0.24) : Color.white.opacity(0.07))
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(selectedTeam == team.rawValue ? Color.orange : Color.white.opacity(0.12), lineWidth: 1.5))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                    }
                }

                Button {
                    isPlaying = true
                } label: {
                    Text("ENTRAR AL JUEGO")
                        .font(.headline.weight(.black))
                        .tracking(1.5)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 17)
                        .background(selectedTeam.isEmpty ? Color.gray.opacity(0.35) : Color.orange)
                        .foregroundStyle(.black)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .disabled(selectedTeam.isEmpty)
                .padding(.top, 8)

                Text("MODO SIN CONEXIÓN · PARTIDA LOCAL")
                    .font(.caption2.weight(.semibold))
                    .tracking(1.5)
                    .foregroundStyle(.white.opacity(0.4))
                    .padding(.bottom, 30)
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
    @StateObject private var radio = LocalRadioPlayer()

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("CARTEL-GAME").font(.headline.bold())
                    Text("EQUIPO: \(teamName)").font(.caption.bold()).foregroundStyle(.orange)
                }
                Spacer()
                Button("CAMBIAR EQUIPO", action: onExit)
                    .font(.caption.bold())
                    .tint(.orange)
            }
            .padding(.horizontal)
            .padding(.vertical, 10)

            GameSceneView(moveDirection: moveDirection, moveTick: moveTick)
                .overlay(alignment: .bottom) {
                    HStack(spacing: 12) {
                        moveButton("left", symbol: "arrow.left")
                        VStack(spacing: 8) {
                            moveButton("up", symbol: "arrow.up")
                            moveButton("down", symbol: "arrow.down")
                        }
                        moveButton("right", symbol: "arrow.right")
                    }
                    .padding(.bottom, 14)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            radioPanel
        }
    }

    private var radioPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("RADIO LOCAL", systemImage: "music.note")
                    .font(.caption.bold())
                    .foregroundStyle(.orange)
                Spacer()
                Button(radio.isPlaying ? "PAUSAR" : "REANUDAR") {
                    radio.togglePlayback()
                }
                .font(.caption2.bold())
                .disabled(radio.currentTrack == nil)
                Button("DETENER") { radio.stop() }
                    .font(.caption2.bold())
                    .disabled(radio.currentTrack == nil)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(radio.tracks) { track in
                        Button {
                            radio.play(track)
                        } label: {
                            Text(track.title)
                                .font(.caption2.weight(.semibold))
                                .lineLimit(1)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(radio.currentTrack?.id == track.id ? Color.orange.opacity(0.28) : Color.white.opacity(0.09))
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Text(radio.status)
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.55))
                .lineLimit(1)
        }
        .padding(.horizontal, 14)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(Color.black.opacity(0.72))
    }

    private func moveButton(_ direction: String, symbol: String) -> some View {
        Button {
            moveDirection = direction
            moveTick += 1
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 54, height: 54)
                .background(.black.opacity(0.68))
                .overlay(Circle().stroke(Color.white.opacity(0.55), lineWidth: 1))
                .clipShape(Circle())
        }
        .buttonStyle(.plain)
    }
}
