# Don't Wake Him

A first-person incremental cleaning game. An evil wizard filled the town's guardian giant with cursed moss. Pull it off, feed it to the cauldron, make better tools, and have the town wizard ask the sleeping giant to turn over.

The full game is being built in Godot in [`godot/`](godot). What the game is and where it is going: [GAME_BIBLE.md](GAME_BIBLE.md).

## Godot version
Install Godot 4.7, choose **Import**, pick `godot/project.godot`, then press **F5**.

Click the game to capture the mouse (Esc releases it). WASD walk, Shift run, Space jump, click or E to use your tool, F to buy the next tool. T skips to the next tool, for testing only.

Tools, each replacing the last: bare hand, quick hands, handfuls, armfuls, wooden rake, iron rake, pixies, bright pixies, power washer.

**The wizard.** Click next to him, then press a number to choose which part the giant turns: a hand, arm, leg, or chest and belly. The part must be 75% clean, and bigger parts need more power (every tuft you feed a cauldron gives 1 power; tools never spend it). Turning shows a fresh coat. Turn and clean all seven, then ask him to wake the giant.

Not in this version yet: saving.

Self-test: `godot --headless --path godot --import`, then `godot --headless --path godot -s res://tests/selftest.gd`

## Browser prototype

Open `index.html` in a browser. It needs an internet connection to load three.js.

- WASD to walk, Space to jump, mouse to look
- Click or E to pull moss or speak to the wizard
- 1 to 5 to make tools, Q to switch between hands and rake
- On a phone: left thumb walks, right thumb looks
