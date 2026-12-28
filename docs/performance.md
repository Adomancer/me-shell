# Performance report, 28 December 2026

me-shell now uses almost no CPU while music plays behind a tiled window: about 0.2% of one core, down from about 21%. With the desktop in view, it uses about a quarter less than before.

## Results

Music was playing in Firefox throughout. The desktop had the clock, date, mirror visualizer, flap lyrics, and tasks widgets. CPU is the share of one core (the laptop has 12 threads); GPU is render time on the Intel GPU.

### Desktop covered by a tiled window

| | Before | After |
|---|---|---|
| Shell (`qs`) CPU | 11.7% | 0.1% |
| `playhead.sh` CPU | 7.7% | 0.1% |
| `cava` CPU | 1.7% | not running |
| Hyprland CPU | 5.9% | 0.7% |
| Shell GPU | 13% | 0% |
| Hyprland GPU | 17% | 1% |

### Desktop drawing

Measured by switching the new pause off, behind a window, with the visualizer at each frame rate.

| | 60 fps (old) | 30 fps (new) |
|---|---|---|
| Shell (`qs`) CPU | 15.2% | 11.7% |
| `cava` CPU | 1.9% | 1.2% |
| Hyprland CPU | 5.9% | 4.7% |
| Shell GPU | 8% | 6% |

Each number is one 20-second sample. The shell's CPU moved between 11.7% and 17% in samples of the old version, depending on the song and the lyrics, so small differences mean little.

## What changed

1. **Song position (`daemons/playhead.sh`).** Firefox was reporting position 0 for the whole song. The script kept looking for the moment the number changed, about 25 calls a second, without ever getting an answer. It now waits longer after each failed try, up to 4 seconds, and measures again as soon as the position moves.
2. **Covered desktop (`modules/desktop/Desktop.qml`).** Widgets only stopped behind fullscreen windows. Now the visualizer, lyrics, and system readings also pause when tiled windows cover at least 80% of the screen. They stop after 0.6 seconds, so nothing disappears during a workspace switch, and resume as soon as the desktop shows. Floating windows do not trigger the pause.
3. **Visualizer frame rate (`assets/cava/config`).** 30 fps instead of 60, everywhere the visualizer appears. The peak dots fall at the same speed as before. Movement is slightly less smooth.

## What you may notice

- Behind a transparent window, the visualizer and lyrics now disappear. The switch is in Settings, Desktop page, "Pause behind windows" (`desktopPause`).
- If a player starts reporting its position late, the lyrics can take up to about 4 seconds longer to line up.
- For the smoother visualizer, set `framerate = 60` in `assets/cava/config` and the fall speed in `components/DotColumns.qml` back to `0.0006`.

## Testing

- All 184 automated tests pass, including 7 new ones for the song position script and the covered-desktop rule.
- Pausing behind a real tiled window works. Resuming was tested with a simulated trigger: the visualizer process stopped and came back within about a second each time.
- Not tested: resuming by actually closing a window or switching to an empty workspace, how the 30 fps visualizer looks by eye, multiple monitors, and the pause in the music ring and system widgets.

## Left alone

- Memory: about 290 MB (PSS) before the changes, with an earlier peak of 909 MB (RSS). The cause of the peak is unknown.
- The NVIDIA GPU had not slept since boot. Hyprland and Firefox had it open, not me-shell. It may cost battery life.
- Usage with no music playing was not measured.
