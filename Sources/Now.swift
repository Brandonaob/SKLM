import SwiftUI
import MediaPlayer

extension View {
    @ViewBuilder func glass() -> some View {
        if #available(iOS 26.0, *) { self.glassEffect(.regular.interactive(), in: Capsule()) }
        else { self.background(.ultraThinMaterial, in: Capsule()) }
    }
}
struct Cover: View {
    var art: UIImage?
    var body: some View {
        Color.clear.aspectRatio(1, contentMode: .fit).overlay {
            if let a = art { Image(uiImage: a).resizable().scaledToFill() }
            else { ZStack { LinearGradient(colors: [purple.opacity(0.6), card], startPoint: .top, endPoint: .bottom); Image(systemName: "music.note").font(.title) } }
        }.clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
struct Volume: UIViewRepresentable {
    func makeUIView(context: Context) -> MPVolumeView { MPVolumeView() }
    func updateUIView(_ v: MPVolumeView, context: Context) {}
}
struct Group_: Identifiable { let id: String; let songs: [URL] }

struct NowPlaying: View {
    @EnvironmentObject var p: Player
    @State var naming = false
    @State var name = ""
    @State var group: Group_? = nil
    @State var details = false
    @State var showQueue = false

    func clock(_ s: Double) -> String { String(format: "%d:%02d", Int(s) / 60, Int(s) % 60) }

    var body: some View {
        if let u = p.current {
            let t = p.tag(u)
            let n = u.lastPathComponent
            VStack(spacing: 22) {
                Spacer()
                Cover(art: t.art)
                HStack {
                    VStack(alignment: .leading) {
                        Text(t.title).font(.title2.bold()).lineLimit(1)
                        Text(t.artist).foregroundColor(.secondary).lineLimit(1)
                    }
                    Spacer()
                    Button { p.toggle(u, like: true) } label: { Image(systemName: p.liked.contains(n) ? "heart.fill" : "heart").frame(width: 44, height: 44) }.glass()
                    menu(u, t)
                }
                TimelineView(.periodic(from: .now, by: 0.5)) { _ in
                    VStack {
                        Slider(value: Binding(get: { p.time }, set: { p.seek($0) }), in: 0...max(p.duration, 1))
                        HStack { Text(clock(p.time)); Spacer(); Text("-" + clock(p.duration - p.time)) }.font(.caption).foregroundColor(.secondary)
                    }
                }
                HStack(spacing: 56) {
                    Button { p.step(-1) } label: { Image(systemName: "backward.fill") }
                    Button { p.playing ? p.pause() : p.resume() } label: { Image(systemName: p.playing ? "pause.fill" : "play.fill").font(.system(size: 54)).frame(width: 60) }
                    Button { p.step(1) } label: { Image(systemName: "forward.fill") }
                }.font(.system(size: 34))
                Volume().frame(height: 30)
                Button { showQueue = true } label: { Image(systemName: "list.bullet").font(.title2) }
                Spacer()
            }
            .padding(.horizontal, 26).tint(.white).foregroundColor(.white)
            .background {
                ZStack {
                    bg
                    if let a = t.art { Image(uiImage: a).resizable().scaledToFill().blur(radius: 60).opacity(0.6) }
                    else { LinearGradient(colors: [purple.opacity(0.45), bg], startPoint: .top, endPoint: .bottom) }
                }.ignoresSafeArea()
            }
            .presentationDragIndicator(.visible)
            .alert("Nuevo álbum", isPresented: $naming) {
                TextField("Nombre", text: $name)
                Button("Crear") { p.addToList(name, u); name = "" }
                Button("Cancelar", role: .cancel) {}
            }
            .alert("Información", isPresented: $details) { Button("OK") {} } message: { Text("\(t.title)\n\(t.artist)\n\(t.album)\n\(clock(p.duration))\n\(n)") }
            .sheet(item: $group) { g in SongList(title: g.id, songs: g.songs) }
            .sheet(isPresented: $showQueue) { SongList(title: "En cola", songs: p.queue) }
        }
    }
    func menu(_ u: URL, _ t: Tag) -> some View {
        Menu {
            Button { p.toggle(u, like: true) } label: { Label("Me gusta", systemImage: "star") }
            Button { p.toggle(u, like: false) } label: { Label(p.disliked.contains(u.lastPathComponent) ? "Quitar No me gusta" : "No me gusta", systemImage: "heart.slash") }
            ShareLink(item: u) { Label("Compartir", systemImage: "square.and.arrow.up") }
            Divider()
            Menu {
                Button("Nuevo álbum…") { naming = true }
                ForEach(p.lists.keys.sorted(), id: \.self) { k in Button(k) { p.addToList(k, u) } }
            } label: { Label("Añadir a la lista", systemImage: "text.badge.plus") }
            Button { p.queue.insert(u, at: 0) } label: { Label("Reproducir después", systemImage: "text.insert") }
            Button { p.queue.append(u) } label: { Label("Agregar a la cola", systemImage: "text.append") }
            Button { group = Group_(id: t.album, songs: p.songs.filter { p.tag($0).album == t.album }) } label: { Label("Abrir álbum", systemImage: "square.stack") }
            Button { group = Group_(id: t.artist, songs: p.songs.filter { p.tag($0).artist == t.artist }) } label: { Label("Abrir artista", systemImage: "music.mic") }
            Button { details = true } label: { Label("Información", systemImage: "info.circle") }
            Picker("Velocidad", selection: $p.speed) { ForEach([Float(0.75), 1, 1.25, 1.5], id: \.self) { Text("\($0, specifier: "%.2f")×").tag($0) } }.pickerStyle(.menu)
            Menu {
                ForEach([15, 30, 60], id: \.self) { m in Button("\(m) minutos") { p.sleep(Double(m)) } }
                Button("Desactivar") { p.sleep(0) }
            } label: { Label("Temporizador", systemImage: "moon.zzz") }
        } label: { Image(systemName: "ellipsis").frame(width: 44, height: 44) }.glass()
    }
}
struct SongList: View {
    @EnvironmentObject var p: Player
    var title: String
    var songs: [URL]
    var body: some View {
        NavigationStack {
            List(Array(songs.enumerated()), id: \.offset) { _, u in
                Button(p.tag(u).title) { p.play(u) }
            }.navigationTitle(title)
        }
    }
}
