APP := PeerPal.app
CONTENTS := $(APP)/Contents
SOURCES := $(wildcard Sources/*.swift)
ARCHS := arm64 x86_64
SLICES := $(addprefix .build/,$(ARCHS))

.PHONY: build run check clean
.DELETE_ON_ERROR:

build: $(CONTENTS)/_CodeSignature/CodeResources

$(SLICES): .build/%: $(SOURCES) Makefile
	@mkdir -p .build
	xcrun swiftc -swift-version 5 -O -target $*-apple-macos13.0 $(SOURCES) -o $@

$(CONTENTS)/MacOS/PeerPal: $(SLICES)
	@mkdir -p "$(@D)"
	lipo -create $^ -output "$@"

$(CONTENTS)/Info.plist: Info.plist
	@mkdir -p "$(@D)"
	cp "$<" "$@"

$(CONTENTS)/Resources/characters.png: Resources/characters.png
	@mkdir -p "$(@D)"
	cp "$<" "$@"

$(CONTENTS)/_CodeSignature/CodeResources: $(CONTENTS)/MacOS/PeerPal $(CONTENTS)/Info.plist $(CONTENTS)/Resources/characters.png
	@cd "$(CONTENTS)/Resources" && rm -f character.gif ember.gif indigo.gif sunny.gif
	codesign --force --sign - "$(APP)"
	@touch "$@"

run: build
	open -n "$(APP)"

check: build
	plutil -lint "$(CONTENTS)/Info.plist"
	set -e; for arch in $(ARCHS); do lipo -verify_arch "$$arch" "$(CONTENTS)/MacOS/PeerPal"; done
	codesign --verify --strict "$(APP)"

clean:
	rm -rf .build "$(APP)"
