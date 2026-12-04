# PeerPal

PeerPal is a native macOS 13+ menu bar messenger. The floating input bubble stays available across Spaces. Drag its top handle to move it. The menu bar icon can focus the composer, preview an incoming message, or quit the app.

## Join and chat

1. Run `make run` in the DiscoveryServer folder on a computer reachable from each Mac. Use this release of the server and client together.
2. Open PeerPal on each Mac. Enter the same directory address (for example `http://192.168.1.25:8731`) and room code. Use **Copy room code** to share the generated code. Click **Connect** and allow local network access and incoming connections when prompted.
3. The directory assigns a random character. Open the character menu in the composer to select **Fern**, **Ember**, **Indigo**, **Sunny**, or **Popcat**. Each character has its own animation.
4. Type in the composer and press Return or click **Send**. Each send refreshes the room roster and sends the message directly to every other member. The receipt count shows how many peers accepted it.
5. Incoming messages appear in the center of the composer’s display. A new message immediately replaces the previous bubble and interrupts its speech. The latest message stays visible until replaced or dismissed. The composer starts below it.

Directory and room-code preferences stay on the Mac. Anonymous member IDs and character assignments live in the directory’s memory. The app automatically rejoins after a directory restart and receives a fresh assignment. Members who disconnect expire after 35 seconds. A random draw can produce the same character again. Peers see character names and each other’s network endpoints.

Use a LAN or VPN with mutually reachable IPv4 addresses. The server listens on TCP 8731 by default, and clients receive encrypted UDP on automatically selected ports. Messages are limited to 600 UTF-8 bytes. An awake Mac running PeerPal can request display wake on receipt.

## Two clients on one Mac

With the discovery server running, connect the first client to the room. Choose **New Client** from its menu bar icon, or run `make run` again in the PeerPal folder. Each launch opens a separate process with its own composer, anonymous identity, and UDP port. The second client uses the last saved directory and room code. If both clients are already on the setup screen, enter the same room details in both.

## Character sprite sheet

The client loads `Resources/characters.png` once. This transparent 1152 × 720 PNG contains five rows, top to bottom: Fern, Ember, Indigo, Sunny, Popcat. Each row has eight 144 × 144 frames, ordered left to right. Each frame plays for 160 ms before the animation loops. Edit the sheet and run `make build` to update the bundled artwork.

## Customize a character

Place a replacement animated GIF in `~/Library/Application Support/PeerPal/`. The filenames are `character.gif` (Fern), `ember.gif`, `indigo.gif`, `sunny.gif`, and `popcat.gif`. A replacement changes the animation on that Mac.

## Build and run

With Apple’s Command Line Tools installed, run these commands in this folder.

| Command | Action |
| --- | --- |
| `make build` | Build and ad-hoc sign a universal Apple Silicon and Intel app. |
| `make run` | Build if needed and launch a new PeerPal client. |
| `make check` | Verify the bundle signature, architectures, and property list. |
| `make clean` | Remove the generated app and intermediate binaries. |
