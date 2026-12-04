import Foundation

enum Avatar: String, Codable, CaseIterable {
    case fern = "Fern", ember = "Ember", indigo = "Indigo", sunny = "Sunny", popcat = "Popcat"

    var resource: String { self == .fern ? "character" : rawValue.lowercased() }
}

struct Membership: Codable {
    let member: Peer
    let peers: [Peer]
}

struct Peer: Codable, Identifiable {
    let id: UUID
    let character: Avatar
    let host: String
    let port: UInt16
}

struct Packet: Codable {
    static let messageByteLimit = 600

    let id: UUID
    let from: UUID
    let to: UUID
    let character: Avatar
    let message: String
    let ack: Bool
    var time = Date()
}
