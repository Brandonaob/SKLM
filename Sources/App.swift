import SwiftUI
import UniformTypeIdentifiers

@main struct FlarialMApp: App {
    @StateObject var player = Player()
    var body: some Scene { WindowGroup { Launch().environmentObject(player).preferredColorScheme(.dark) } }
}
let purple = Color(red: 0.72, green: 0.3, blue: 1)
let card = Color(red: 0.11, green: 0.09, blue: 0.15)
let bg = Color(red: 0.03, green: 0.024, blue: 0.047)

struct Root: View {
    @EnvironmentObject var p: Player
    @State var tab = 0
    @State var query = ""
    @State var importing = false
    @State var settings = false
    @State var full = false
    @State var opened: Group_? = nil
    let tabs = [("Inicio","house.fill"),("Explorar","safari"),("Biblioteca","music.note"),("Buscar","magnifyingglass")]

    var body: some View {
        ZStack {
            bg.ignoresSafeArea()
            VStack(spacing: 0) {
                ScrollView { VStack(alignment: .leading, spacing: 14) { header; content }.padding(.horizontal, 18) }
            }
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 8) {
                if p.current != nil { bar }
                HStack(spacing: 0) {
                    ForEach(0..<4) { i in
                        Button { tab = i; query = "" } label: {
                            VStack(spacing: 4) { Image(systemName: tabs[i].1).font(.title3); Text(tabs[i].0).font(.caption2) }
                                .frame(maxWidth: .infinity).padding(.vertical, 8)
                                .background(Capsule().fill(.white.opacity(tab == i ? 0.12 : 0)))
                                .foregroundColor(tab == i ? purple : .white)
                        }
                    }
                }.padding(6).glass()
            }.padding(.horizontal, 16)
        }
        .sheet(isPresented: $full) { NowPlaying() }
        .sheet(item: $opened) { g in SongList(title: g.id, songs: g.songs) }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.audio], allowsMultipleSelection: true) { r in
            if case .success(let u) = r { p.add(u) }
        }
        .sheet(isPresented: $settings) {
            NavigationStack {
                List {
                    Button { settings = false; DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { importing = true } } label: { Label("Importar canciones", systemImage: "square.and.arrow.down") }
                    Text("Cuentas y listas en línea: pendiente").foregroundColor(.gray)
                }.navigationTitle("⚙️ Ajustes")
            }
        }
    }
    @ViewBuilder var header: some View {
        HStack {
            Image("logo").resizable().frame(width: 48, height: 48).cornerRadius(9)
            Spacer()
            Button { settings = true } label: {
                Image(systemName: "person.fill").font(.title2).foregroundColor(.white).frame(width: 46, height: 46).background(Circle().fill(purple.opacity(0.25)))
            }
        }
        Text("¿Qué quieres escuchar hoy?").font(.custom("Sacramento", size: 36)).lineLimit(1).minimumScaleFactor(0.6)
            .foregroundColor(Color(red: 0.9, green: 0.86, blue: 0.96)).shadow(color: purple.opacity(0.8), radius: 8).frame(maxWidth: .infinity)
        HStack { Image(systemName: "magnifyingglass"); TextField("Buscar música...", text: $query) }
            .padding(18).background(Capsule().fill(card))
    }
    @ViewBuilder var content: some View {
        if !query.isEmpty || tab == 2 || tab == 3 { library }
        else if tab == 1 { Text("Aquí irá la música en línea.").foregroundColor(.gray) }
        else {
            row("Recientes", [("Tu Mix Diario","","r1"),("Favoritas 💜","","r2"),("Verano 2025","","r3"),("Para entrenar","","r4")])
            row("Álbumes", [("UTOPIA","Travis Scott",""),("Pink Tape","Frank Ocean",""),("Random Access Memories","Daft Punk",""),("Starboy","The Weeknd","")])
            row("Singles", [("yes, and?","Ariana Grande",""),("Beautiful Things","Benson Boone",""),("Too Sweet","Hozier",""),("Lose Control","Teddy Swims","")])
            title("Álbumes y singles nuevos")
            VStack(alignment: .leading, spacing: 4) {
                Text("Nuevos lanzamientos").font(.caption).foregroundColor(purple)
                Text("Novedades de la semana").bold()
                Text("Descubre lo último en música").font(.caption).foregroundColor(.gray)
            }.frame(maxWidth: .infinity, alignment: .leading).padding(18)
             .background(RoundedRectangle(cornerRadius: 16).fill(LinearGradient(colors: [purple.opacity(0.5), card], startPoint: .leading, endPoint: .trailing)))
        }
    }
    func title(_ t: String) -> some View {
        HStack { Text(t).font(.title3.bold()); Spacer()
            Button("Ver todos ›") { tab = 2 }.font(.subheadline).foregroundColor(.gray) }.padding(.top, 8)
    }
    @ViewBuilder func row(_ name: String, _ items: [(String,String,String)]) -> some View {
        title(name)
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 14) {
                ForEach(items, id: \.0) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        Group {
                            if item.2.isEmpty {
                                ZStack { LinearGradient(colors: [purple.opacity(0.5), card], startPoint: .top, endPoint: .bottom); Image(systemName: "music.note").font(.largeTitle) }
                            } else { Image(item.2).resizable() }
                        }.frame(width: 120, height: 120).cornerRadius(12)
                        Text(item.0).font(.footnote.bold()).lineLimit(2)
                        Text(item.1).font(.caption).foregroundColor(.gray)
                    }.frame(width: 120, alignment: .leading)
                }
            }
        }
    }
    @ViewBuilder var library: some View {
        title("Tu biblioteca")
        if query.isEmpty {
            Button { opened = Group_(id: "Favoritas", songs: p.songs.filter { p.liked.contains($0.lastPathComponent) }) } label: { Label("Favoritas", systemImage: "heart.fill") }
            ForEach(p.lists.keys.sorted(), id: \.self) { k in
                Button { opened = Group_(id: k, songs: p.songs.filter { p.lists[k]?.contains($0.lastPathComponent) == true }) } label: { Label(k, systemImage: "square.stack") }
            }
        }
        ForEach(p.songs, id: \.self) { u in
            let t = p.tag(u)
            if query.isEmpty || (t.title + t.artist).localizedCaseInsensitiveContains(query) {
                Button { p.play(u) } label: {
                    HStack { Cover(art: t.art).frame(width: 48); VStack(alignment: .leading) { Text(t.title); Text(t.artist).font(.caption).foregroundColor(.gray) }; Spacer() }
                }.foregroundColor(.white)
            }
        }
        Button("Importar canciones") { importing = true }.buttonStyle(.borderedProminent).tint(purple)
    }
    @ViewBuilder var bar: some View {
        if let u = p.current {
            HStack(spacing: 18) {
                Button { full = true } label: {
                    HStack { Cover(art: p.tag(u).art).frame(width: 40); VStack(alignment: .leading) { Text(p.tag(u).title).font(.subheadline.bold()); Text(p.tag(u).artist).font(.caption).foregroundColor(.gray) }.lineLimit(1); Spacer() }.contentShape(Rectangle())
                }
                Button { p.playing ? p.pause() : p.resume() } label: { Image(systemName: p.playing ? "pause.fill" : "play.fill").font(.title2) }
                Button { p.step(1) } label: { Image(systemName: "forward.fill").font(.title2) }
            }.foregroundColor(.white).padding(.horizontal, 16).padding(.vertical, 8).glass()
        }
    }
}
