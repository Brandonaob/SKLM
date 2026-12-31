import SwiftUI
import UniformTypeIdentifiers

@main struct FlarialMApp: App {
    @StateObject var player = Player()
    var body: some Scene { WindowGroup { Root().environmentObject(player).preferredColorScheme(.dark) } }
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
    let tabs = [("Inicio","house.fill"),("Explorar","safari"),("Biblioteca","music.note"),("Buscar","magnifyingglass")]

    var body: some View {
        ZStack {
            bg.ignoresSafeArea()
            VStack(spacing: 0) {
                ScrollView { VStack(alignment: .leading, spacing: 14) { header; content }.padding(.horizontal, 18) }
                if p.index != nil { bar }
                HStack {
                    ForEach(0..<4) { i in
                        Button { tab = i; query = "" } label: {
                            VStack(spacing: 5) { Image(systemName: tabs[i].1).font(.title2); Text(tabs[i].0).font(.caption) }
                                .frame(maxWidth: .infinity).foregroundColor(tab == i ? purple : .gray)
                        }
                    }
                }.padding(.top, 10)
            }
        }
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
            Image("logo").resizable().frame(width: 48, height: 48)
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
        ForEach(Array(p.songs.enumerated()), id: \.element) { i, u in
            let name = u.deletingPathExtension().lastPathComponent
            if query.isEmpty || name.localizedCaseInsensitiveContains(query) {
                Button { p.play(i) } label: { Label(name, systemImage: "music.note").frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 8) }
            }
        }
        Button("Importar canciones") { importing = true }.buttonStyle(.borderedProminent).tint(purple)
    }
    var bar: some View {
        HStack(spacing: 22) {
            Text(p.title).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
            Button { p.step(-1) } label: { Image(systemName: "backward.fill") }
            Button { p.playing ? p.pause() : p.resume() } label: { Image(systemName: p.playing ? "pause.fill" : "play.fill") }
            Button { p.step(1) } label: { Image(systemName: "forward.fill") }
        }.foregroundColor(.white).padding(14).background(card)
    }
}
