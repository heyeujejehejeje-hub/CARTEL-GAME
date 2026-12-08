import Foundation
import AVFoundation
import Combine

@MainActor
final class LocalRadioPlayer: ObservableObject {
    struct Track: Identifiable {
        let id: String
        let title: String
        let fileName: String
        let fileExtension: String
    }

    @Published private(set) var currentTrack: Track?
    @Published private(set) var isPlaying = false
    @Published private(set) var status = "Agrega los archivos de audio a Resources para activar la radio."

    let tracks = [
        Track(id: "two-six", title: "Two Six — El Makabelico", fileName: "el_makabelico_two_six", fileExtension: "m4a"),
        Track(id: "anthony", title: "Anthony Lopez V1 — El Makabelico", fileName: "el_makabelico_anthony_lopez_v1", fileExtension: "mp3"),
        Track(id: "alex", title: "El Alex V6 — El Makabelico", fileName: "el_makabelico_el_alex_v6", fileExtension: "m4a")
    ]

    private var player: AVAudioPlayer?

    func play(_ track: Track) {
        guard let url = Bundle.main.url(forResource: track.fileName, withExtension: track.fileExtension) else {
            status = "Falta el archivo: \(track.fileName).\(track.fileExtension)"
            isPlaying = false
            return
        }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)
            player = try AVAudioPlayer(contentsOf: url)
            player?.prepareToPlay()
            isPlaying = player?.play() ?? false
            currentTrack = track
            status = isPlaying ? "Reproduciendo: \(track.title)" : "No se pudo iniciar la reproducción."
        } catch {
            isPlaying = false
            status = "Error al reproducir el audio."
        }
    }

    func togglePlayback() {
        guard let player else { return }
        if player.isPlaying {
            player.pause()
            isPlaying = false
            status = "Radio en pausa."
        } else {
            isPlaying = player.play()
            status = isPlaying ? "Reproduciendo: \(currentTrack?.title ?? "radio")" : "No se pudo reanudar."
        }
    }

    func stop() {
        player?.stop()
        player = nil
        isPlaying = false
        currentTrack = nil
        status = "Radio detenida."
    }
}
