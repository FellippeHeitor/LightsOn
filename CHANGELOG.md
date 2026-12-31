# Changelog

## 1.1 (2026-12-31)

### Fixes
- The first rating bulb always lit up, whatever the number of moves.
- The level timer could overflow, showed a huge number on the first frame, and broke around midnight.
- Choosing "No" at the tutorial prompt didn't stick: the prompt came back on every launch.
- Holding the mouse button froze the screen and used 100% CPU.
- "Try again" and "Restart level" gave a different board instead of the same one.
- Replaying a level added to the total score again. The total is now the sum of each level's best score.
- Move targets were hard-coded and far from the real minimums (for example 230 on 20x20, where the real minimum is around 150). They are now computed for every board by a solver.
- The "Strategy master" bonus couldn't be earned. It now goes to solves in the minimum number of moves.
- Some 2x2 boards started already solved.
- Bulbs switched just before midnight could stay invisible.

### Changes
- Rating bulbs light up at 2x, 1.5x and exactly the minimum number of moves.
- Boards are scrambled with more presses, so they no longer start almost entirely off.
- Levels are ordered by difficulty (10x10 now comes after 7x11).
- The status bar shows the move target and total score.
- ESC opens a pause menu (Resume / Restart / Quit) instead of quitting.

### New
- Hints (`H`): highlights one bulb from an optimal solution. Using a hint forfeits that attempt's bonus.
- Undo (`Z` or right-click). An undo counts as a move.
- Keyboard play: arrow keys and Space/Enter.
- Progress is saved, and the game offers to continue from the highest level reached.
- Bulbs fade out as well as in.
- Fullscreen toggle (F11 or Alt+Enter); the window can be resized.
- In the macOS app, progress is saved in `~/Library/Application Support/LightsOn`.
- macOS `.app` bundle script, Linux launcher, and a GitHub Actions workflow that builds all three platforms.

## 1.0 (2017)
- Initial release.
