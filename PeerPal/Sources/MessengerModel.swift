import SwiftUI

@MainActor final class MessengerModel: ObservableObject {
    @Published var membership: Membership?
    @Published var state = "Join a room to send messages."
    @Published var feedback = ""
    @Published var draft = ""
    @Published var busy = false
    @Published var choosing = false
    @Published var setup = true
    @Published var url = UserDefaults.standard.string(forKey: "url") ?? "http://127.0.0.1:8731"
    @Published var code = UserDefaults.standard.string(forKey: "code") ?? UUID().uuidString
    let presenter = Presenter()
    private var transport: Transport?

    func connect() {
        let code = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (12...128).contains(code.count),
              let address = URL(string: url.trimmingCharacters(in: .whitespacesAndNewlines)),
              ["http", "https"].contains(address.scheme?.lowercased()), address.host != nil else {
            feedback = "Enter a server URL and room code (12–128 characters)."
            return
        }
        transport?.stop()
        presenter.dismiss()
        let service = Transport(code: code, directory: address)
        transport = service
        membership = nil
        busy = false
        choosing = false
        service.onMembership = { [weak self, weak service] room in
            guard let self, self.transport === service else { return }
            if self.membership?.member.id != room?.member.id {
                self.presenter.dismiss()
                self.feedback = ""
            }
            self.membership = room
            if let room {
                self.state = room.peers.isEmpty ? "Only you in the room" : "\(room.peers.count + 1) in the room"
            } else {
                self.state = "Directory unavailable. Reconnecting…"
            }
        }
        service.onMessage = { [weak self] in self?.presenter.show($0, $1) }
        do {
            try service.start()
            UserDefaults.standard.removeObject(forKey: "name")
            UserDefaults.standard.set(code, forKey: "code")
            UserDefaults.standard.set(address.absoluteString, forKey: "url")
            state = "Joining room…"
            feedback = ""
            setup = false
        } catch { feedback = error.localizedDescription; setup = true }
    }

    func choose(_ character: Avatar) {
        guard let service = transport, membership != nil, !choosing else { return }
        choosing = true
        service.refresh(character: character) { [weak self, weak service] _ in
            guard let self, self.transport === service else { return }
            self.choosing = false
        }
    }

    var canSend: Bool {
        !busy && !choosing && membership != nil && draft.utf8.count <= Packet.messageByteLimit
            && !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func send() {
        guard canSend, let service = transport else { return }
        let original = draft
        busy = true
        feedback = "Sending…"
        service.broadcast(original.trimmingCharacters(in: .whitespacesAndNewlines)) { [weak self, weak service] delivered, total in
            guard let self, self.transport === service else { return }
            self.busy = false
            if total == 0 {
                self.feedback = self.membership == nil ? "Couldn’t reach the directory." : "Waiting for someone else to join."
            } else {
                self.feedback = "Delivered to \(delivered) of \(total)"
                if delivered == total && self.draft == original { self.draft = "" }
            }
        }
    }
}
