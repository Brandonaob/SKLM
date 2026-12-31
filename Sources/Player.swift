import SwiftUI
import AVFoundation
import MediaPlayer

final class Player: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published var songs: [URL] = []
    @Published var index: Int? = nil
    @Published var playing = false
    private var audio: AVAudioPlayer?
    private let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    var title: String { index.map { songs[$0].deletingPathExtension().lastPathComponent } ?? "" }

    override init() {
        super.init()
        try? AVAudioSession.sharedInstance().setCategory(.playback)
        load()
        let c = MPRemoteCommandCenter.shared()
        c.playCommand.addTarget { [weak self] _ in self?.resume(); return .success }
        c.pauseCommand.addTarget { [weak self] _ in self?.pause(); return .success }
        c.nextTrackCommand.addTarget { [weak self] _ in self?.step(1); return .success }
        c.previousTrackCommand.addTarget { [weak self] _ in self?.step(-1); return .success }
    }
    func load() {
        let all = (try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []
        songs = all.sorted { $0.lastPathComponent < $1.lastPathComponent }
    }
    func add(_ urls: [URL]) {
        let current = index.map { songs[$0] }
        for u in urls {
            let ok = u.startAccessingSecurityScopedResource()
            try? FileManager.default.copyItem(at: u, to: dir.appendingPathComponent(u.lastPathComponent))
            if ok { u.stopAccessingSecurityScopedResource() }
        }
        load()
        index = current.flatMap { c in songs.firstIndex { $0.lastPathComponent == c.lastPathComponent } }
    }
    func play(_ i: Int) {
        guard songs.indices.contains(i), let a = try? AVAudioPlayer(contentsOf: songs[i]) else { return }
        try? AVAudioSession.sharedInstance().setActive(true)
        audio = a; a.delegate = self; index = i; resume()
    }
    func resume() { audio?.play(); playing = audio != nil; info() }
    func pause() { audio?.pause(); playing = false; info() }
    func step(_ d: Int) {
        guard let i = index, !songs.isEmpty else { return }
        play((i + d + songs.count) % songs.count)
    }
    private func info() {
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: title,
            MPMediaItemPropertyPlaybackDuration: audio?.duration ?? 0,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: audio?.currentTime ?? 0,
            MPNowPlayingInfoPropertyPlaybackRate: playing ? 1.0 : 0.0]
    }
    func audioPlayerDidFinishPlaying(_ p: AVAudioPlayer, successfully: Bool) { step(1) }
}
