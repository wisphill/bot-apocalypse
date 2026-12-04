import SwiftUI

private struct DragHandle: NSViewRepresentable {
    final class Grip: NSView {
        override func mouseDown(with event: NSEvent) { window?.performDrag(with: event) }
        override func resetCursorRects() { addCursorRect(bounds, cursor: .openHand) }
    }
    func makeNSView(context: Context) -> Grip { Grip() }
    func updateNSView(_ view: Grip, context: Context) {}
}

struct MessengerView: View {
    @ObservedObject var model: MessengerModel
    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Capsule().fill(.secondary.opacity(0.45)).frame(width: 32, height: 4)
                .frame(maxWidth: .infinity).frame(height: 12).overlay(DragHandle()).help("Drag to move")
            if model.setup {
                Text("Join a room").font(.headline)
                Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 6) {
                    GridRow { Text("Directory"); TextField("http://server:8731", text: $model.url) }
                    GridRow { Text("Room code"); TextField("Shared code", text: $model.code) }
                }
                HStack {
                    Button("Connect") { model.connect() }.keyboardShortcut(.defaultAction)
                    Button("Copy room code") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(model.code, forType: .string)
                    }
                    if model.membership != nil { Button("Cancel") { model.setup = false } }
                }
            } else {
                HStack {
                    if let avatar = model.membership?.member.character {
                        Menu {
                            ForEach(Avatar.allCases, id: \.self) { choice in
                                Button { model.choose(choice) } label: {
                                    if choice == avatar { Label(choice.rawValue, systemImage: "checkmark") }
                                    else { Text(choice.rawValue) }
                                }
                            }
                        } label: {
                            HStack { CharacterView(character: avatar).frame(width: 28, height: 28); Text(avatar.rawValue) }
                        }
                        .fixedSize().disabled(model.choosing || model.busy).help("Choose your character")
                    }
                    Text(model.state).font(.callout).foregroundStyle(.secondary)
                    Spacer()
                    Button { model.setup = true; model.feedback = "" } label: { Image(systemName: "gearshape") }
                        .accessibilityLabel("Room settings")
                }
                HStack {
                    TextField("Message the room…", text: $model.draft)
                        .textFieldStyle(.roundedBorder).onSubmit { model.send() }
                    Button("Send") { model.send() }.disabled(!model.canSend)
                }
                if model.draft.utf8.count > Packet.messageByteLimit {
                    Text("Message exceeds the \(Packet.messageByteLimit)-byte limit.").foregroundStyle(.secondary)
                }
            }
            if !model.feedback.isEmpty { Text(model.feedback).font(.caption) }
        }
        .padding(.horizontal, 18).padding(.top, 6).padding(.bottom, 14)
        .frame(width: 420)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
    }
}
