# Bell Foundry

A short 2D coin-flipping roguelike. Dismantle three guardians in an old bell foundry. Choose two coins for each exchange, see both faces, then decide whether to spend your room's one reflip or resolve the attack. The foe's counter is known in advance. Breaking it cancels its strike; otherwise, guard absorbs damage for that exchange only. Guard does not carry over. Staying too long raises the strength of the counter.

After rooms one and two, salvage one new coin and repair up to four integrity. You win when the Hollow Bell falls. No wagering, currency purchases, network calls or runtime AI.

## Play

- Open `project.godot` in Godot **4.6.3** (Compatibility renderer) and press **F5**.
- Click coins or press **1–5** to fill two ordered slots. Click a picked coin or press its number again while selecting to remove it. Rivet's heads does more damage in slot 1.
- **Space** flips both. Once per room, click a flipped coin or press its number during reveal to reflip only that coin.
- **Enter** resolves. Click or press **1–2** to draft after a room.
- **R** retries the displayed seed; **N** starts a fresh seed. Buttons also cover the entire loop.
- For the Web ZIP, extract all files and serve that folder with a local HTTP server (e.g. `python -m http.server 8000 --bind 127.0.0.1`), then open `http://127.0.0.1:8000`. Do not open the HTML as a file. For Linux x86-64, extract and start `./bell-foundry.x86_64` (use `chmod +x` if needed).

**Reproducible seeds in Godot 4.6.3:** use `godot --path . -- --seed=4` for heads/heads on the first exchange or seed **3** for tails/tails. Seed **1** is a verified clear: use Rivet/Ember in room one, reflip Ember on the first exchange, draft Prism, use Rivet/Prism in room two, draft Anvil, then use Rivet/Anvil in room three.

Run `godot --headless --path . --script res://tools/play_smoke.gd` from the project with Godot 4.6.3. It routes mouse and keyboard inputs through a viewport and checks selection, risk and guard, one reflip, both drafts, a complete clear, loss and restart. Export presets support Web and Linux with matching templates. Native graphical and browser playback are not part of the headless smoke test.

All game implementation and in-engine drawing are new. Only export setup and engine notices were adapted from the previous Beam Ledger Godot prototype. No third-party game art, audio or fonts are shipped as project files. The Godot notice file accompanies exported binaries.
