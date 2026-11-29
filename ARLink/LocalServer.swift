import Foundation
import Network

/// Tiny HTTP server on 127.0.0.1 that serves the PAC script and the Wi-Fi profile.
final class LocalServer {
    static let port: UInt16 = 18973
    private var listener: NWListener?
    private let lock = NSLock()
    private var pac = ""
    private var profile = Data()

    func update(pac: String, profile: Data) {
        lock.lock(); self.pac = pac; self.profile = profile; lock.unlock()
    }

    func start() {
        if listener != nil { return }
        do {
            let params = NWParameters.tcp
            params.requiredInterfaceType = .loopback
            let l = try NWListener(using: params, on: NWEndpoint.Port(rawValue: LocalServer.port)!)
            l.newConnectionHandler = { [weak self] conn in self?.handle(conn) }
            l.stateUpdateHandler = { [weak self] state in
                if case .failed = state {
                    self?.listener = nil
                    DispatchQueue.global().asyncAfter(deadline: .now() + 2) { self?.start() }
                }
            }
            l.start(queue: .global())
            listener = l
        } catch {
            DispatchQueue.global().asyncAfter(deadline: .now() + 2) { [weak self] in self?.start() }
        }
    }

    private func handle(_ c: NWConnection) {
        c.start(queue: .global())
        c.receive(minimumIncompleteLength: 1, maximumLength: 8192) { [weak self] data, _, _, error in
            guard let self = self, let data = data, error == nil,
                  let req = String(data: data, encoding: .utf8) else { c.cancel(); return }
            let first = req.components(separatedBy: "\r\n").first ?? ""
            let parts = first.split(separator: " ")
            let path = parts.count > 1 ? String(parts[1]) : "/"
            self.lock.lock(); let pac = self.pac; let prof = self.profile; self.lock.unlock()
            var type = "text/plain; charset=utf-8"
            var body = Data("ARLink".utf8)
            if path.hasPrefix("/arlink.pac") {
                type = "application/x-ns-proxy-autoconfig"; body = Data(pac.utf8)
            } else if path.hasPrefix("/ARLink.mobileconfig") {
                type = "application/x-apple-aspen-config"; body = prof
            }
            let head = "HTTP/1.1 200 OK\r\nContent-Type: \(type)\r\nContent-Length: \(body.count)\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n"
            var out = Data(head.utf8); out.append(body)
            c.send(content: out, completion: .contentProcessed { _ in c.cancel() })
        }
    }
}
