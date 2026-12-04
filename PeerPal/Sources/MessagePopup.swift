import SwiftUI

struct Bubble: View {
    let character: Avatar
    let text: String
    let dismiss: () -> Void
    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            CharacterView(character: character)
                .frame(width: 88, height: 88)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text(character.rawValue).font(.headline).foregroundStyle(.secondary).lineLimit(1)
                    Spacer()
                    Button(action: dismiss) { Image(systemName: "xmark.circle.fill") }
                        .buttonStyle(.plain).foregroundStyle(.secondary).accessibilityLabel("Dismiss")
                }
                ViewThatFits(in: .vertical) {
                    Text(text).fixedSize(horizontal: false, vertical: true)
                    ScrollView { Text(text).frame(maxWidth: .infinity, alignment: .leading) }
                        .frame(height: 96)
                }
                .font(.title3)
                .frame(maxHeight: 96, alignment: .topLeading)
            }
            .padding(16)
            .frame(width: 332, alignment: .leading)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
        }
        .padding(6)
    }
}
