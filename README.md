# Lights On

A puzzle game written in QB64, based on [Lights Out](https://en.wikipedia.org/wiki/Lights_Out_(game)).

Clicking a bulb toggles the four bulbs around it (not the bulb itself). Turn every bulb on to finish the level. Fewer moves earn more rating bulbs and points.

<img src="screenshot.png">

<img src="screenshot2.png">

<img src="screenshot3.png">

## Controls

| Input | Action |
|---|---|
| Left click, or Space / Enter | Press a bulb |
| Arrow keys | Move the keyboard cursor |
| `Z` or right-click | Undo the last press (counts as a move) |
| `H` | Hint: highlights one bulb from an optimal solution. Forfeits the bonus for that attempt. |
| `R` | Restart the level (same board) |
| `ESC` | Pause menu: Resume / Restart / Quit |
| `F11` or `Alt+Enter` | Toggle fullscreen |

## Scoring

Each board's move target is the real minimum, computed by a solver when the level starts.
Rating bulbs light up when you finish within 2x, 1.5x and exactly the minimum.
Finishing in the minimum without a hint earns a +50 bonus.
The total score is the sum of your best score on each level, so replaying a level can only raise it to your new best.

## Building

Requires [QB64 Phoenix Edition](https://github.com/QB64-Phoenix-Edition/QB64pe). Tested with **QB64-PE 4.7.0**.
Older QB64 releases may not compile it: it uses newer keywords such as `_MAX`, `_SHL` and `_TRIM$`.

From the repository root:

```sh
qb64pe -x lightson.bas -o lightson        # macOS / Linux
qb64pe -x lightson.bas -o lightson.exe    # Windows
```

Build the executable into the repository root: it loads files from the `assets/` folder next to it.

## Running

- **Windows:** double-click `lightson.exe`.
- **macOS:** run `./lightson_start.command` (or double-click it in Finder), or build an app bundle with `tools/make_macos_app.sh [qb64pe path]`.
- **Linux:** run `./lightson_start.sh`.

Progress is saved to `lightson.dat` next to the executable. The macOS app saves it in `~/Library/Application Support/LightsOn` instead.

GitHub Actions (`.github/workflows/build.yml`) builds Windows, macOS and Linux packages on every push, and attaches them to a release when a `v*` tag is pushed.

## Tools

- `tools/solver.py`: reference GF(2) solver used to check the in-game solver. Run `python3 tools/solver.py`.
- `tools/check_solver.sh [qb64pe path]`: builds the in-game `SolveBoard` as a console program and checks it against `tools/solver.py` on random boards.

## Credits

Game by Fellippe Heitor. Original Lights Out concept by Avi Olti, Gyora Benedek, Zvi Herman, Revital Bloomberg, Avi Weiner and Michael Ganor.

Assets:

- Light bulb images: https://blog.1000bulbs.com/home/flip-the-switch-how-an-incandescent-light-bulb-works
- End level background: http://blog-sap.com/analytics/2013/06/14/sap-lumira-new-software-update-general-availability-of-cloud-version-and-emeauk-flash-sale-at-bi2013/
- Ding sound: https://www.freesound.org/people/Flo_Rayen/sounds/191835/
- Bonus sound: http://freesound.org/people/LittleRobotSoundFactory/sounds/274183/
- Piano sound: https://www.freesound.org/people/FoolBoyMedia/sounds/352655/
- Switch sound: https://www.freesound.org/people/Mindloop/sounds/253659/
- App icon: http://www.iconarchive.com/show/small-n-flat-icons-by-paomedia/light-bulb-icon.html
- Restart icon: http://www.iconarchive.com/show/windows-8-icons-by-icons8/Computer-Hardware-Restart-icon.html
- Mouse cursor icon: http://www.iconarchive.com/show/windows-8-icons-by-icons8/Very-Basic-Cursor-icon.html

## License

See [LICENSE.md](LICENSE.md).
