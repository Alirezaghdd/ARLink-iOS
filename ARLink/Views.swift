import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255)
    }
}

enum Theme {
    static let bg1 = Color(hex: 0x1D1848), bg2 = Color(hex: 0x0D0E24)
    static let card = Color(hex: 0x1A1B3A), line = Color(hex: 0x2C2E5C), field = Color(hex: 0x12132C)
    static let mint = Color(hex: 0x4DF0C8), rose = Color(hex: 0xFF5C7A), violet = Color(hex: 0x8B7CFF)
    static let text = Color(hex: 0xEDEEFF), sub = Color(hex: 0x9A9CC8)
}

// MARK: - building blocks
struct Page<Content: View>: View {
    let content: Content
    init(@ViewBuilder _ c: () -> Content) { content = c() }
    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.bg1, Theme.bg2], startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea()
            ScrollView { content.padding(20).foregroundColor(Theme.text) }
        }
    }
}

struct Card<Content: View>: View {
    let content: Content
    init(@ViewBuilder _ c: () -> Content) { content = c() }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(Theme.card)
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line))
            .cornerRadius(16)
    }
}

struct Field: View {
    let label: String
    @Binding var text: String
    var kb: UIKeyboardType = .default
    var secure = false
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.caption).foregroundColor(Theme.sub)
            Group {
                if secure { SecureField("", text: $text) } else { TextField("", text: $text).keyboardType(kb) }
            }
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .padding(12)
            .background(Theme.field)
            .cornerRadius(10)
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line))
            .environment(\.layoutDirection, .leftToRight)
        }
    }
}

struct Seg<T: Hashable>: View {
    let items: [(T, String)]
    @Binding var sel: T
    var body: some View {
        HStack(spacing: 4) {
            ForEach(items.indices, id: \.self) { i in
                Text(items[i].1)
                    .font(.system(size: 13, weight: .medium))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(sel == items[i].0 ? Color(hex: 0x41397C) : Color.clear)
                    .foregroundColor(sel == items[i].0 ? .white : Theme.sub)
                    .cornerRadius(9)
                    .onTapGesture { withAnimation(.easeOut(duration: 0.15)) { sel = items[i].0 } }
            }
        }
        .padding(3).background(Theme.field).cornerRadius(11)
    }
}

struct Pill: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .foregroundColor(Color(hex: 0x08122A))
            .padding(.horizontal, 18).padding(.vertical, 12)
            .background(Theme.mint).cornerRadius(10)
            .shadow(color: Theme.mint.opacity(0.35), radius: 8)
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

struct Logo: View {
    var size: CGFloat = 44
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.24)
                .fill(LinearGradient(colors: [Color(hex: 0x342C7C), Color(hex: 0x0C0D24)], startPoint: .topLeading, endPoint: .bottomTrailing))
            VStack(spacing: size * 0.03) {
                Text("AR").font(.system(size: size * 0.44, weight: .heavy, design: .rounded))
                    .foregroundColor(Theme.mint).shadow(color: Theme.mint.opacity(0.7), radius: size * 0.1)
                Capsule().fill(Theme.violet).frame(width: size * 0.4, height: size * 0.05)
            }
        }.frame(width: size, height: size)
    }
}

struct Orb: View {
    let on: Bool
    @State private var pulse = false
    @State private var spin = false
    var body: some View {
        let c = on ? Theme.mint : Theme.rose
        ZStack {
            Circle().stroke(c, style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [1.5, 9]))
                .frame(width: 214, height: 214)
                .rotationEffect(.degrees(spin ? 360 : 0))
                .opacity(on ? 0.8 : 0)
            Circle()
                .fill(RadialGradient(colors: [Color(hex: 0x2B2658), Color(hex: 0x141436)], center: .center, startRadius: 0, endRadius: 90))
                .overlay(Circle().stroke(c, lineWidth: 4))
                .frame(width: 168, height: 168)
                .shadow(color: c.opacity(on ? 0.9 : 0.4), radius: on ? (pulse ? 34 : 14) : 14)
            Image(systemName: "power").font(.system(size: 58, weight: .semibold)).foregroundColor(c)
        }
        .frame(height: 220)
        .animation(.easeInOut(duration: 0.4), value: on)
        .onAppear {
            withAnimation(.linear(duration: 16).repeatForever(autoreverses: false)) { spin = true }
            withAnimation(.easeInOut(duration: 1.7).repeatForever(autoreverses: true)) { pulse = true }
        }
    }
}

// MARK: - screens
struct ContentView: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        TabView {
            ConnectView().tabItem { Label(m.t("nav_connect"), systemImage: "power") }
            SitesView().tabItem { Label(m.t("nav_sites"), systemImage: "globe") }
            SettingsView().tabItem { Label(m.t("nav_settings"), systemImage: "gearshape") }
        }
        .accentColor(Theme.mint)
        .preferredColorScheme(.dark)
        .environment(\.layoutDirection, m.s.lang == "fa" ? .rightToLeft : .leftToRight)
        .overlay(alignment: .bottom) {
            if let msg = m.toast {
                Text(msg).font(.system(size: 14)).foregroundColor(Theme.text)
                    .padding(.horizontal, 18).padding(.vertical, 11)
                    .background(Color(hex: 0x2A2554)).cornerRadius(12)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.mint.opacity(0.6)))
                    .padding(.bottom, 90).transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: m.toast)
    }
}

struct ConnectView: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        Page {
            VStack(spacing: 16) {
                HStack(spacing: 12) {
                    Logo(size: 42)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("ARLink").font(.system(size: 22, weight: .semibold))
                        Text(m.t("tagline")).font(.caption).foregroundColor(Theme.sub)
                    }
                    Spacer()
                }
                Orb(on: m.connected).onTapGesture { m.requestConnect() }.padding(.top, 6)
                Text(m.connected ? m.t("st_on") : m.t("st_off")).font(.system(size: 26, weight: .semibold))
                Text(m.connected ? "\(m.s.host):\(m.s.port)" : m.t("st_idle"))
                    .font(.subheadline).foregroundColor(Theme.sub).multilineTextAlignment(.center)
                if m.connected {
                    Button(m.t("how_disc")) { m.showDisconnect = true }.font(.subheadline).foregroundColor(Theme.mint)
                }
                Card {
                    Text(m.t("server")).font(.system(size: 16, weight: .semibold))
                    HStack(alignment: .top, spacing: 12) {
                        Field(label: m.t("host"), text: $m.s.host, kb: .decimalPad)
                        Field(label: m.t("port"), text: $m.s.port, kb: .numberPad).frame(width: 104)
                    }
                    Field(label: m.t("wifi"), text: $m.s.ssid)
                    Field(label: m.t("wifi_pw"), text: $m.password, secure: true)
                }
                Card {
                    Text(m.t("routing")).font(.system(size: 16, weight: .semibold))
                    Seg(items: [(Mode.all, m.t("m_all")), (Mode.only, m.t("m_only")), (Mode.skip, m.t("m_skip"))], sel: $m.s.mode)
                    Text(m.t("hint_" + m.s.mode.rawValue)).font(.footnote).foregroundColor(Theme.sub)
                    Text(m.t("hint_apply")).font(.footnote).foregroundColor(Theme.sub)
                }
            }
        }
        .sheet(isPresented: $m.showInstall) { InstallSheet() }
        .sheet(isPresented: $m.showDisconnect) { DisconnectSheet() }
    }
}

struct InstallSheet: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        Page {
            VStack(alignment: .leading, spacing: 16) {
                Text(m.t("inst_t")).font(.title2.bold())
                ForEach(["s1", "s2", "s3"], id: \.self) { k in
                    Card { Text(m.t(k)).font(.subheadline) }
                }
                HStack(spacing: 12) {
                    Button(m.t("continue")) { m.showInstall = false; m.openProfile() }.buttonStyle(Pill())
                    Button(m.t("cancel")) { m.showInstall = false }.foregroundColor(Theme.sub)
                }
            }
        }
        .environment(\.layoutDirection, m.s.lang == "fa" ? .rightToLeft : .leftToRight)
    }
}

struct DisconnectSheet: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        Page {
            VStack(alignment: .leading, spacing: 16) {
                Text(m.t("disc_t")).font(.title2.bold())
                Card { Text(m.t("d1")).font(.subheadline) }
                Card { Text(m.t("d2")).font(.subheadline) }
                HStack(spacing: 12) {
                    Button(m.t("open_settings")) {
                        if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) }
                    }.buttonStyle(Pill())
                    Button(m.t("cancel")) { m.showDisconnect = false }.foregroundColor(Theme.sub)
                }
            }
        }
        .environment(\.layoutDirection, m.s.lang == "fa" ? .rightToLeft : .leftToRight)
    }
}

struct SitesView: View {
    @EnvironmentObject var m: AppModel
    @State private var input = ""
    var body: some View {
        Page {
            VStack(alignment: .leading, spacing: 14) {
                Text(m.t("sites_title")).font(.largeTitle.bold())
                Text(m.t("sites_h_" + m.s.mode.rawValue)).font(.subheadline).foregroundColor(Theme.sub)
                Seg(items: [(Mode.all, m.t("m_all")), (Mode.only, m.t("m_only")), (Mode.skip, m.t("m_skip"))], sel: $m.s.mode)
                HStack(alignment: .bottom, spacing: 10) {
                    Field(label: m.t("add_ph"), text: $input, kb: .URL)
                    Button(m.t("add")) { m.addSites(input); input = "" }.buttonStyle(Pill())
                }
                Card {
                    if m.s.sites.isEmpty {
                        Text(m.t("sites_empty")).font(.subheadline).foregroundColor(Theme.sub)
                    } else {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), spacing: 8)], alignment: .leading, spacing: 8) {
                            ForEach(m.s.sites, id: \.self) { site in
                                HStack(spacing: 8) {
                                    Text(site).font(.system(size: 13)).lineLimit(1)
                                    Image(systemName: "xmark").font(.system(size: 10, weight: .bold)).foregroundColor(Theme.sub)
                                        .onTapGesture { m.removeSite(site) }
                                }
                                .padding(.horizontal, 12).padding(.vertical, 7)
                                .background(Color(hex: 0x2A2554)).clipShape(Capsule())
                            }
                        }
                    }
                }
            }
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        Page {
            VStack(alignment: .leading, spacing: 14) {
                Text(m.t("nav_settings")).font(.largeTitle.bold())
                Card {
                    Text(m.t("lang")).font(.system(size: 16, weight: .semibold))
                    Seg(items: [("en", "English"), ("fa", "فارسی")], sel: $m.s.lang)
                }
                Card {
                    Toggle(isOn: $m.s.keepAlive) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(m.t("keep")).font(.system(size: 15, weight: .semibold))
                            Text(m.t("keep_d")).font(.footnote).foregroundColor(Theme.sub)
                        }
                    }
                    .tint(Theme.mint)
                    .onChange(of: m.s.keepAlive) { _ in m.applyKeepAlive() }
                }
                Card {
                    Text(m.t("about_t")).font(.system(size: 16, weight: .semibold))
                    Text(m.t("about")).font(.footnote).foregroundColor(Theme.sub)
                }
            }
        }
    }
}
