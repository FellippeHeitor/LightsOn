# Lights On

A puzzle game written in QB64, based on [Lights Out](https://en.wikipedia.org/wiki/Lights_Out_(game)).

Clicking a bulb toggles the four bulbs around it (not the bulb itself). Turn every bulb on to finish the level. Fewer moves earn more rating bulbs and points.

<img src="screenshot.png">

<img src="screenshot2.png">

<img src="screenshot3.png">

## Controls

Click a bulb to press it. `ESC` quits.

## Building

Requires [QB64 Phoenix Edition](https://github.com/QB64-Phoenix-Edition/QB64pe). Tested with **QB64-PE 4.7.0**.
The code uses `_KEYHIT`, `_SNDPLAYCOPY` and `_FILEEXISTS`, so the original QB64 needs at least version 1.1.

From the repository root:

```sh
qb64pe -x lightson.bas -o lightson        # macOS / Linux
qb64pe -x lightson.bas -o lightson.exe    # Windows
```

The executable must run with the repository root as its working directory, because it loads files from `assets/`.

## Running

- **Windows:** double-click `lightson.exe`.
- **macOS:** run `./lightson_start.command` (or double-click it in Finder).
- **Linux:** run `./lightson` from the repository folder.

Progress is saved to `lightson.dat` next to the executable.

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
