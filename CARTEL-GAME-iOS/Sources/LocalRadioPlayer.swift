import Foundation
import AVFoundation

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
    @Published private(set) var status = "Agrega los audios a Resources para escuchar la radio."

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
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
            player = try AVAudioPlayer(contentsOf: url)
            player?.prepareToPlay()
            player?.play()
            currentTrack = track
            isPlaying = true
            status = "Reproduciendo desde el almacenamiento del iPhone."
        } catch {
            status = "No se pudo reproducir este audio."
            isPlaying = false
        }
    }

    func stop() {
        player?.stop()
        isPlaying = false
        status = "Radio pausada."
    }
}
