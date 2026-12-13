# Codenames TV

A local webpage for playing Codenames on a TV. Guessers see a 5×5 word board. Each team's cluemaster scans their own QR code and gets the colored key on their phone, labeled with their color.

## Requirements

- Python 3
- A browser on the TV (or the computer driving the TV)
- Phones for the two cluemasters, on the same Wi-Fi as the computer

Optional: [cloudflared](https://github.com/cloudflare/cloudflared), so the QR codes use a public HTTPS link. That helps when the phone cannot open the computer's local address (guest Wi-Fi, VPN, or AP isolation).

```bash
mkdir -p ~/.local/bin
curl -fsSL -o ~/.local/bin/cloudflared \
  https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64
chmod +x ~/.local/bin/cloudflared
```

On macOS, `brew install cloudflared` is enough. The script looks for `cloudflared` on `PATH` or at `~/.local/bin/cloudflared`.

## Start a game

```bash
./serve.sh
```

Open the printed LAN address on the TV, for example `http://192.168.1.20:8765/`. Hard-refresh if you restarted the server and the QR codes look stale.

## How to play

1. Pick a word pack at the bottom: **Original** or **Deep Cover**.
2. The red cluemaster scans the red QR. The blue cluemaster scans the blue QR. Those phones show the answer key and which color they are. Keep them away from guessers.
3. The screen says which color starts. That team has 9 words; the other has 8. There is 1 assassin and 7 civilians.
4. A cluemaster gives a one-word clue plus a number (for example `messy 3`).
5. That team's guessers pick words on the TV. A tap reveals the color:
   - Your color: keep guessing.
   - The other color or a civilian: the turn ends.
   - The assassin: that team loses.
6. Teams alternate until one team finds all of its words, or someone hits the assassin.

**Start** / **Pause** and **Reset** control a 1-minute timer. **New game** deals a new board. Switching word packs also deals a new board.

## Files

`./serve.sh` is the only command you need. It serves `src/` as the website root, so the TV address stays `http://<this-computer>:<port>/`.

| File | Role |
| --- | --- |
| `serve.sh` | Local server and optional public tunnel |
| `src/index.html` | TV board |
| `src/key.html` | Phone answer key |
| `src/game.js` | Shared board generation |
| `src/words/original.js` | Original word list |
| `src/words/deep.js` | Deep Cover word list |
| `src/vendor/qrcode.min.js` | QR drawing ([qrcode](https://github.com/soldair/node-qrcode), MIT) |
| `src/config.json` | Written at startup with this machine's URLs; not committed |
