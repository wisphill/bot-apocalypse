import ImageIO
import SwiftUI

enum CharacterAtlas {
    static let frameDuration = 0.16
    static let frames: [Avatar: [NSImage]] = {
        let rows: [Avatar] = Avatar.allCases
        let columns = 8
        guard let url = Bundle.main.url(forResource: "characters", withExtension: "png"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let sheet = CGImageSourceCreateImageAtIndex(source, 0, nil),
              sheet.width % columns == 0, sheet.height % rows.count == 0 else { return [:] }
        let width = sheet.width / columns
        let height = sheet.height / rows.count
        var animations: [Avatar: [NSImage]] = [:]
        for (row, character) in rows.enumerated() {
            animations[character] = (0..<columns).compactMap { column in
                let rect = CGRect(x: column * width, y: row * height, width: width, height: height)
                return sheet.cropping(to: rect).map { NSImage(cgImage: $0, size: rect.size) }
            }
        }
        return animations
    }()
}

final class CharacterImageView: NSImageView {
    private var character: Avatar?
    private var frames: [NSImage] = []
    private var timer: Timer?
    private var index = 0

    func display(_ avatar: Avatar) {
        guard character != avatar else { return }
        character = avatar
        let custom = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("PeerPal").appendingPathComponent(avatar.resource + ".gif")
        index = 0
        if let override = NSImage(contentsOf: custom) {
            frames = []
            image = override
            animates = true
        } else {
            animates = false
            frames = CharacterAtlas.frames[avatar] ?? []
            image = frames.first
        }
        updateTimer()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        updateTimer()
    }

    private func updateTimer() {
        timer?.invalidate()
        timer = nil
        guard window != nil, frames.count > 1 else { return }
        let timer = Timer(timeInterval: CharacterAtlas.frameDuration, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.index = (self.index + 1) % self.frames.count
            self.image = self.frames[self.index]
        }
        self.timer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    deinit { timer?.invalidate() }
}

struct CharacterView: NSViewRepresentable {
    let character: Avatar

    func makeNSView(context: Context) -> CharacterImageView {
        let view = CharacterImageView()
        view.imageScaling = .scaleProportionallyUpOrDown
        return view
    }

    func updateNSView(_ view: CharacterImageView, context: Context) {
        view.display(character)
    }
}
