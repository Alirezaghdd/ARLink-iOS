import SwiftUI
import CFNetwork

enum Mode: String, CaseIterable, Codable { case all, only, skip }

struct Settings: Codable {
    var host = ""
    var port = ""
    var ssid = ""
    var mode: Mode = .all
    var sites: [String] = []
    var lang = Locale.preferredLanguages.first?.hasPrefix("fa") == true ? "fa" : "en"
    var keepAlive = true
}

final class AppModel: ObservableObject {
    @Published var s: Settings { didSet { persist(); refreshServer() } }
    @Published var password = "" { didSet { refreshServer() } }
    @Published var connected = false
    @Published var toast: String? = nil
    @Published var showInstall = false
    @Published var showDisconnect = false

    private let server = LocalServer()
    private let keep = KeepAlive()
    private var timer: Timer?
    private let storeKey = "arlink.settings"
    private let uuid1: String
    private let uuid2: String

    init() {
        let ud = UserDefaults.standard
        if let d = ud.data(forKey: "arlink.settings"), let v = try? JSONDecoder().decode(Settings.self, from: d) { s = v } else { s = Settings() }
        if ud.string(forKey: "arlink.u1") == nil {
            ud.set(UUID().uuidString, forKey: "arlink.u1"); ud.set(UUID().uuidString, forKey: "arlink.u2")
        }
        uuid1 = ud.string(forKey: "arlink.u1") ?? UUID().uuidString
        uuid2 = ud.string(forKey: "arlink.u2") ?? UUID().uuidString
        server.start()
        refreshServer()
        applyKeepAlive()
        timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in self?.checkProxy() }
        checkProxy()
    }

    // MARK: text
    func t(_ k: String) -> String { STR[s.lang]?[k] ?? STR["en"]?[k] ?? k }

    func show(_ msg: String) {
        toast = msg
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.8) { [weak self] in
            if self?.toast == msg { self?.toast = nil }
        }
    }

    // MARK: persistence / server content
    private func persist() {
        if let d = try? JSONEncoder().encode(s) { UserDefaults.standard.set(d, forKey: storeKey) }
    }
    private func refreshServer() { server.update(pac: pacScript(), profile: Data(profileXML().utf8)) }
    func applyKeepAlive() { if s.keepAlive { keep.start() } else { keep.stop() } }

    // MARK: sites
    func normalizeSite(_ raw: String) -> String? {
        var x = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let r = x.range(of: "://") { x = String(x[r.upperBound...]) }
        if let i = x.firstIndex(where: { "/?#:".contains($0) }) { x = String(x[..<i]) }
        if x.hasPrefix("*.") { x.removeFirst(2) }
        if x.hasPrefix("www.") { x.removeFirst(4) }
        let pattern = "^[a-z0-9]([a-z0-9-]*[a-z0-9])?(\\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)+$"
        return x.range(of: pattern, options: .regularExpression) != nil ? x : nil
    }
    func addSites(_ text: String) {
        var added = 0, bad = 0
        for raw in text.components(separatedBy: CharacterSet(charactersIn: " ,;\n\t")) where !raw.isEmpty {
            if let n = normalizeSite(raw) {
                if !s.sites.contains(n) { s.sites.append(n); added += 1 }
            } else { bad += 1 }
        }
        if bad > 0 { show(t("skipped").replacingOccurrences(of: "{n}", with: "\(bad)")) }
        else if added > 0 { show(t("added").replacingOccurrences(of: "{n}", with: "\(added)")) }
    }
    func removeSite(_ site: String) { s.sites.removeAll { $0 == site } }

    // MARK: PAC + profile
    func pacScript() -> String {
        let list = "[" + s.sites.map { "\"\($0)\"" }.joined(separator: ",") + "]"
        let hit = s.mode == .skip ? "D" : "P"
        let miss = s.mode == .skip ? "P" : "D"
        return """
        var P = "PROXY \(s.host):\(s.port)"; var D = "DIRECT"; var L = \(list);
        function FindProxyForURL(url, host) {
          host = host.toLowerCase();
          if (isPlainHostName(host) || host == "localhost" || /^(127\\.|10\\.|192\\.168\\.|169\\.254\\.|172\\.(1[6-9]|2[0-9]|3[01])\\.)/.test(host)) return D;
          for (var i = 0; i < L.length; i++) { if (host == L[i] || dnsDomainIs(host, "." + L[i])) return \(hit); }
          return \(miss);
        }
        """
    }

    private func esc(_ x: String) -> String {
        x.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;").replacingOccurrences(of: ">", with: "&gt;")
    }

    func profileXML() -> String {
        let proxyKeys: String
        if s.mode == .all {
            proxyKeys = "<key>ProxyType</key><string>Manual</string><key>ProxyServer</key><string>\(esc(s.host))</string><key>ProxyServerPort</key><integer>\(Int(s.port) ?? 0)</integer>"
        } else {
            proxyKeys = "<key>ProxyType</key><string>Auto</string><key>ProxyPACURL</key><string>http://127.0.0.1:\(LocalServer.port)/arlink.pac</string><key>ProxyPACFallbackAllowed</key><true/>"
        }
        let enc = password.isEmpty
            ? "<key>EncryptionType</key><string>Any</string>"
            : "<key>EncryptionType</key><string>WPA</string><key>Password</key><string>\(esc(password))</string>"
        return """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0"><dict>
        <key>PayloadContent</key><array><dict>
        <key>AutoJoin</key><true/>
        \(enc)
        <key>HIDDEN_NETWORK</key><false/>
        <key>SSID_STR</key><string>\(esc(s.ssid))</string>
        \(proxyKeys)
        <key>PayloadType</key><string>com.apple.wifi.managed</string>
        <key>PayloadIdentifier</key><string>com.arlink.wifi.\(uuid2)</string>
        <key>PayloadUUID</key><string>\(uuid2)</string>
        <key>PayloadVersion</key><integer>1</integer>
        <key>PayloadDisplayName</key><string>ARLink Wi-Fi</string>
        </dict></array>
        <key>PayloadDisplayName</key><string>ARLink</string>
        <key>PayloadDescription</key><string>ARLink proxy settings</string>
        <key>PayloadIdentifier</key><string>com.arlink.profile.\(uuid1)</string>
        <key>PayloadRemovalDisallowed</key><false/>
        <key>PayloadType</key><string>Configuration</string>
        <key>PayloadUUID</key><string>\(uuid1)</string>
        <key>PayloadVersion</key><integer>1</integer>
        </dict></plist>
        """
    }

    // MARK: actions
    func validate() -> Bool {
        if s.host.range(of: "^\\d{1,3}(\\.\\d{1,3}){3}$", options: .regularExpression) == nil { show(t("err_ip")); return false }
        if let p = Int(s.port), (1...65535).contains(p) {} else { show(t("err_port")); return false }
        if s.ssid.trimmingCharacters(in: .whitespaces).isEmpty { show(t("err_wifi")); return false }
        if s.mode != .all && s.sites.isEmpty { show(t("err_sites")); return false }
        return true
    }
    func requestConnect() { if validate() { showInstall = true } }

    func openProfile() {
        server.start(); refreshServer()
        var bg = UIBackgroundTaskIdentifier.invalid
        bg = UIApplication.shared.beginBackgroundTask { UIApplication.shared.endBackgroundTask(bg) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            if let url = URL(string: "http://127.0.0.1:\(LocalServer.port)/ARLink.mobileconfig") { UIApplication.shared.open(url) }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 60) { UIApplication.shared.endBackgroundTask(bg) }
    }

    /// Reads the proxy that iOS is really using right now.
    func checkProxy() {
        guard let d = CFNetworkCopySystemProxySettings()?.takeRetainedValue() as? [String: Any] else { connected = false; return }
        var on = false
        if (d["HTTPEnable"] as? Int) == 1, let h = d["HTTPProxy"] as? String, !s.host.isEmpty, h == s.host { on = true }
        if (d["ProxyAutoConfigEnable"] as? Int) == 1, let u = d["ProxyAutoConfigURLString"] as? String, u.contains("127.0.0.1:\(LocalServer.port)") { on = true }
        if connected != on { connected = on }
    }
}

// MARK: - strings
let STR: [String: [String: String]] = [
 "en": [
  "nav_connect": "Connect", "nav_sites": "Sites", "nav_settings": "Settings", "tagline": "Proxy switch",
  "st_on": "Connected", "st_off": "Disconnected", "st_idle": "Tap the orb to install the proxy profile",
  "server": "Proxy server", "host": "IP address", "port": "Port", "wifi": "Wi-Fi name", "wifi_pw": "Wi-Fi password (optional)",
  "routing": "Routing", "m_all": "Everything", "m_only": "Only listed", "m_skip": "Skip listed",
  "hint_all": "All traffic on this Wi-Fi goes through the proxy.",
  "hint_only": "Only the sites on your list use the proxy.",
  "hint_skip": "Everything uses the proxy except the sites on your list.",
  "hint_apply": "Changed the server or routing mode? Tap the orb again to update the profile.",
  "how_disc": "How to disconnect",
  "sites_title": "Sites", "sites_h_all": "Set Routing to Only listed or Skip listed to use this list.",
  "sites_h_only": "These sites use the proxy. Subdomains are included.", "sites_h_skip": "These sites skip the proxy. Subdomains are included.",
  "add": "Add", "add_ph": "Domains, like youtube.com", "sites_empty": "No sites yet.",
  "added": "Added {n} site(s)", "skipped": "{n} entries skipped - use domains like example.com",
  "lang": "Language", "keep": "Keep running in background", "keep_d": "Plays silent audio so the site rules keep working when the app is closed.",
  "about_t": "Good to know",
  "about": "Only the Wi-Fi network you enter is affected. HTTP proxies only. The app must stay installed and, for site rules, keep running. With a free Apple ID, reinstall it every 7 days.",
  "inst_t": "Install the profile", "s1": "Tap Continue. Safari opens and asks to allow a configuration profile. Tap Allow.",
  "s2": "Open Settings. Tap Profile Downloaded near the top, then Install.", "s3": "Come back here. The orb turns green when the proxy is active.",
  "continue": "Continue", "cancel": "Cancel", "disc_t": "Disconnect",
  "d1": "Open Settings > General > VPN & Device Management.", "d2": "Tap the ARLink profile, then Remove Profile.", "open_settings": "Open Settings",
  "err_ip": "Enter a valid IP address, like 192.168.43.1", "err_port": "Port must be a number from 1 to 65535",
  "err_wifi": "Enter the Wi-Fi name this proxy is used on", "err_sites": "Add at least one site first."
 ],
 "fa": [
  "nav_connect": "اتصال", "nav_sites": "سایت‌ها", "nav_settings": "تنظیمات", "tagline": "کلید سریع پروکسی",
  "st_on": "متصل", "st_off": "متصل نیست", "st_idle": "برای نصب پروفایل پروکسی روی دایره بزنید",
  "server": "سرور پروکسی", "host": "آدرس IP", "port": "پورت", "wifi": "نام Wi-Fi", "wifi_pw": "رمز Wi-Fi (اختیاری)",
  "routing": "مسیریابی", "m_all": "همه‌چیز", "m_only": "فقط لیست", "m_skip": "به‌جز لیست",
  "hint_all": "همه ترافیک این Wi-Fi از پروکسی عبور می‌کند.",
  "hint_only": "فقط سایت‌های لیست شما از پروکسی استفاده می‌کنند.",
  "hint_skip": "همه‌چیز از پروکسی عبور می‌کند به‌جز سایت‌های لیست شما.",
  "hint_apply": "سرور یا حالت مسیریابی را عوض کردید؟ برای به‌روزرسانی پروفایل دوباره روی دایره بزنید.",
  "how_disc": "راهنمای قطع اتصال",
  "sites_title": "سایت‌ها", "sites_h_all": "برای استفاده از این لیست، مسیریابی را روی «فقط لیست» یا «به‌جز لیست» بگذارید.",
  "sites_h_only": "این سایت‌ها از پروکسی استفاده می‌کنند. زیردامنه‌ها هم شامل می‌شوند.", "sites_h_skip": "این سایت‌ها از پروکسی عبور نمی‌کنند. زیردامنه‌ها هم شامل می‌شوند.",
  "add": "افزودن", "add_ph": "دامنه‌ها، مثل youtube.com", "sites_empty": "هنوز سایتی اضافه نشده.",
  "added": "{n} سایت اضافه شد", "skipped": "{n} مورد نامعتبر بود - دامنه‌ای مثل example.com وارد کنید",
  "lang": "زبان", "keep": "ماندن در پس‌زمینه", "keep_d": "صدای بی‌صدا پخش می‌کند تا قوانین سایت‌ها با بسته شدن برنامه هم کار کنند.",
  "about_t": "نکات مهم",
  "about": "فقط روی شبکه Wi-Fi که وارد می‌کنید اثر دارد. فقط پروکسی HTTP پشتیبانی می‌شود. برنامه باید نصب بماند و برای قوانین سایت‌ها در حال اجرا باشد. با Apple ID رایگان، هر ۷ روز باید دوباره نصبش کنید.",
  "inst_t": "نصب پروفایل", "s1": "روی ادامه بزنید. Safari باز می‌شود و اجازه نصب پروفایل می‌خواهد. روی Allow بزنید.",
  "s2": "Settings را باز کنید. بالای صفحه روی Profile Downloaded و بعد Install بزنید.", "s3": "به اینجا برگردید. وقتی پروکسی فعال شود دایره سبز می‌شود.",
  "continue": "ادامه", "cancel": "انصراف", "disc_t": "قطع اتصال",
  "d1": "به Settings > General > VPN & Device Management بروید.", "d2": "روی پروفایل ARLink و بعد Remove Profile بزنید.", "open_settings": "باز کردن Settings",
  "err_ip": "یک آدرس IP معتبر وارد کنید، مثلاً 192.168.43.1", "err_port": "پورت باید عددی بین 1 تا 65535 باشد",
  "err_wifi": "نام Wi-Fi که این پروکسی روی آن استفاده می‌شود را وارد کنید", "err_sites": "اول حداقل یک سایت اضافه کنید."
 ]
]
