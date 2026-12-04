import CryptoKit
import Foundation
import Network

// All socket callbacks and UI-facing closures run on the main queue.
final class Transport {
    private let token = UUID()
    private(set) var member: Peer?
    let code: String
    let directory: URL
    let key: SymmetricKey
    private var listener: NWListener?
    private var timer: Timer?
    private var task: URLSessionDataTask?
    private var sockets = [ObjectIdentifier: NWConnection]()
    private var seen = [UUID: Date]()
    var onMembership: (Membership?) -> Void = { _ in }
    private var requests: [() -> Void] = []
    var onMessage: (Avatar, String) -> Void = { _, _ in }

    init(code: String, directory: URL) {
        self.code = code
        self.directory = directory
        key = SymmetricKey(data: SHA256.hash(data: Data(("message/" + code).utf8)))
    }

    func start() throws {
        let listener = try NWListener(using: .udp)
        self.listener = listener
        listener.newConnectionHandler = { [weak self] connection in
            guard let self else { connection.cancel(); return }
            self.track(connection, timeout: 12)
            self.receive(connection)
        }
        listener.stateUpdateHandler = { [weak self] state in
            guard let self else { return }
            switch state {
            case .ready:
                self.refresh()
                self.timer?.invalidate()
                self.timer = Timer.scheduledTimer(withTimeInterval: 8, repeats: true) { [weak self] _ in self?.refresh() }
            case .failed:
                self.stop()
                self.onMembership(nil)
            default: break
            }
        }
        listener.start(queue: .main)
    }

    func stop() {
        listener?.cancel()
        listener = nil
        timer?.invalidate()
        requests.removeAll()
        task?.cancel()
        task = nil
        for socket in sockets.values { socket.cancel() }
        sockets.removeAll()
    }

    private func track(_ connection: NWConnection, timeout: Double) {
        let token = ObjectIdentifier(connection)
        sockets[token] = connection
        connection.start(queue: .main)
        DispatchQueue.main.asyncAfter(deadline: .now() + timeout) { [weak self, weak connection] in
            connection?.cancel()
            self?.sockets.removeValue(forKey: token)
        }
    }

    func refresh(character: Avatar? = nil, completion: ((Membership?) -> Void)? = nil) {
        guard let port = listener?.port else { completion?(nil); return }
        if task != nil {
            if character != nil || completion != nil {
                requests.append { [weak self] in self?.refresh(character: character, completion: completion) }
            }
            return
        }
        let room = SHA256.hash(data: Data(("directory/" + code).utf8)).map { String(format: "%02x", $0) }.joined()
        var request = URLRequest(url: directory.appendingPathComponent("v2/peers"), timeoutInterval: 5)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        var registration: [String: Any] = ["room": room, "token": token.uuidString, "port": Int(port.rawValue)]
        if let character, let member {
            registration["character"] = character.rawValue
            registration["member"] = member.id.uuidString
        }
        request.httpBody = try? JSONSerialization.data(withJSONObject: registration)
        task = URLSession.shared.dataTask(with: request) { [weak self] data, response, _ in
            DispatchQueue.main.async {
                guard let self, self.listener != nil else { return }
                let membership: Membership?
                if (response as? HTTPURLResponse)?.statusCode == 200, let data {
                    membership = try? JSONDecoder().decode(Membership.self, from: data)
                } else { membership = nil }
                self.member = membership?.member
                self.onMembership(membership)
                completion?(membership)
                self.task = nil
                if !self.requests.isEmpty { self.requests.removeFirst()() }
            }
        }
        task?.resume()
    }

    private func encode(_ packet: Packet) throws -> Data {
        try AES.GCM.seal(JSONEncoder().encode(packet), using: key).combined!
    }

    private func decode(_ data: Data?) -> Packet? {
        guard let data, data.count <= 8192,
              let box = try? AES.GCM.SealedBox(combined: data),
              let plain = try? AES.GCM.open(box, using: key),
              let packet = try? JSONDecoder().decode(Packet.self, from: plain),
              packet.to == member?.id, abs(packet.time.timeIntervalSinceNow) <= 60 else { return nil }
        return packet
    }

    private func receive(_ connection: NWConnection) {
        connection.receiveMessage { [weak self] data, _, _, error in
            guard let self, error == nil, self.listener != nil else { return }
            if let member = self.member, let p = self.decode(data), !p.ack, !p.message.isEmpty, p.message.utf8.count <= Packet.messageByteLimit {
                self.seen = self.seen.filter { $0.value.timeIntervalSinceNow > -125 }
                if self.seen.updateValue(Date(), forKey: p.id) == nil { self.onMessage(p.character, p.message) }
                let receipt = Packet(id: p.id, from: member.id, to: p.from, character: member.character, message: "", ack: true)
                if let bytes = try? self.encode(receipt) {
                    connection.send(content: bytes, completion: .contentProcessed { _ in })
                }
            }
            self.receive(connection)
        }
    }

    func broadcast(_ message: String, completion: @escaping (Int, Int) -> Void) {
        refresh { [weak self] membership in
            guard let self, let membership, !membership.peers.isEmpty else { completion(0, 0); return }
            let total = membership.peers.count
            var remaining = total
            var delivered = 0
            for peer in membership.peers {
                self.send(message, from: membership.member, to: peer) { success in
                    if success { delivered += 1 }
                    remaining -= 1
                    if remaining == 0 { completion(delivered, total) }
                }
            }
        }
    }

    private func send(_ message: String, from member: Peer, to peer: Peer, completion: @escaping (Bool) -> Void) {
        let p = Packet(id: UUID(), from: member.id, to: peer.id, character: member.character, message: message, ack: false)
        guard !message.isEmpty, message.utf8.count <= Packet.messageByteLimit, let bytes = try? encode(p),
              let port = NWEndpoint.Port(rawValue: peer.port) else { completion(false); return }
        let c = NWConnection(host: NWEndpoint.Host(peer.host), port: port, using: .udp)
        track(c, timeout: 7)
        var finished = false
        func finish(_ success: Bool) {
            guard !finished else { return }
            finished = true
            c.cancel()
            completion(success)
        }
        c.receiveMessage { [weak self] data, _, _, _ in
            let ack = self?.decode(data)
            finish(ack?.ack == true && ack?.id == p.id && ack?.from == peer.id)
        }
        for delay in [0, 1, 3] {
            DispatchQueue.main.asyncAfter(deadline: .now() + .seconds(delay)) {
                guard !finished else { return }
                c.send(content: bytes, completion: .contentProcessed { if $0 != nil { finish(false) } })
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { finish(false) }
    }
}
