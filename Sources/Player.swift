import SwiftUI
import AVFoundation
import MediaPlayer

struct Tag { var title: String; var artist = "Artista desconocido"; var album = "Sin álbum"; var art: UIImage? = nil }

final class Player: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published var songs: [URL] = []
    @Published var current: URL? = nil
    @Published var playing = false
    @Published var queue: [URL] = []
    @Published var tags: [String: Tag] = [:]
    @Published var liked = UserDefaults.standard.stringArray(forKey: "liked") ?? [] { didSet { UserDefaults.standard.set(liked, forKey: "liked") } }
    @Published var disliked = UserDefaults.standard.stringArray(forKey: "disliked") ?? [] { didSet { UserDefaults.standard.set(disliked, forKey: "disliked") } }
    @Published var lists = (UserDefaults.standard.dictionary(forKey: "lists") as? [String: [String]]) ?? [:] { didSet { UserDefaults.standard.set(lists, forKey: "lists") } }
    @Published var speed: Float = 1 { didSet { audio?.rate = speed; info() } }
    private var audio: AVAudioPlayer?
    private var sleeper: DispatchWorkItem?
    private let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    var time: Double { audio?.currentTime ?? 0 }
    var duration: Double { audio?.duration ?? 0 }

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
    func tag(_ u: URL) -> Tag { tags[u.lastPathComponent] ?? Tag(title: u.deletingPathExtension().lastPathComponent) }
    func load() {
        let all = (try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []
        songs = all.filter { !$0.hasDirectoryPath }.sorted { $0.lastPathComponent < $1.lastPathComponent }
        for u in songs { readTag(u) }
    }
    private func readTag(_ u: URL) {
        Task { @MainActor in
            var t = Tag(title: u.deletingPathExtension().lastPathComponent)
            let items = (try? await AVURLAsset(url: u).load(.commonMetadata)) ?? []
            for i in items {
                if i.commonKey == .commonKeyTitle, let s = try? await i.load(.stringValue) { t.title = s }
                if i.commonKey == .commonKeyArtist, let s = try? await i.load(.stringValue) { t.artist = s }
                if i.commonKey == .commonKeyAlbumName, let s = try? await i.load(.stringValue) { t.album = s }
                if i.commonKey == .commonKeyArtwork, let d = try? await i.load(.dataValue) { t.art = UIImage(data: d) }
            }
            tags[u.lastPathComponent] = t
        }
    }
    func add(_ urls: [URL]) {
        for u in urls {
            let ok = u.startAccessingSecurityScopedResource()
            try? FileManager.default.copyItem(at: u, to: dir.appendingPathComponent(u.lastPathComponent))
            if ok { u.stopAccessingSecurityScopedResource() }
        }
        load()
    }
    func play(_ u: URL) {
        guard let a = try? AVAudioPlayer(contentsOf: u) else { return }
        try? AVAudioSession.sharedInstance().setActive(true)
        audio?.stop()
        a.enableRate = true; a.rate = speed; a.delegate = self
        audio = a; current = u; resume()
    }
    func resume() { audio?.play(); playing = audio != nil; info() }
    func pause() { audio?.pause(); playing = false; info() }
    func seek(_ t: Double) { audio?.currentTime = t; info() }
    func step(_ d: Int) {
        if d > 0, !queue.isEmpty { play(queue.removeFirst()); return }
        let ok = songs.filter { !disliked.contains($0.lastPathComponent) || $0.lastPathComponent == current?.lastPathComponent }
        guard !ok.isEmpty else { return }
        let i = ok.firstIndex { $0.lastPathComponent == current?.lastPathComponent } ?? 0
        play(ok[(i + d + ok.count) % ok.count])
    }
    func sleep(_ minutes: Double) {
        sleeper?.cancel()
        let w = DispatchWorkItem { [weak self] in self?.pause() }
        sleeper = w
        if minutes > 0 { DispatchQueue.main.asyncAfter(deadline: .now() + minutes * 60, execute: w) }
    }
    func toggle(_ u: URL, like: Bool) {
        let n = u.lastPathComponent
        if like { disliked.removeAll { $0 == n }; if liked.contains(n) { liked.removeAll { $0 == n } } else { liked.append(n) } }
        else { liked.removeAll { $0 == n }; if disliked.contains(n) { disliked.removeAll { $0 == n } } else { disliked.append(n) } }
    }
    func addToList(_ name: String, _ u: URL) {
        let n = name.trimmingCharacters(in: .whitespaces)
        if n.isEmpty || lists[n]?.contains(u.lastPathComponent) == true { return }
        lists[n, default: []].append(u.lastPathComponent)
    }
    private func info() {
        guard let u = current else { return }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: tag(u).title,
            MPMediaItemPropertyArtist: tag(u).artist,
            MPMediaItemPropertyPlaybackDuration: duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: time,
            MPNowPlayingInfoPropertyPlaybackRate: playing ? Double(speed) : 0.0]
    }
    func audioPlayerDidFinishPlaying(_ p: AVAudioPlayer, successfully: Bool) { step(1) }
}
