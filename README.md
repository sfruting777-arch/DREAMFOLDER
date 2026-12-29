# DREAMFOLDER — Chapters I & II

Playable Godot 4 prototype for Xogot Jam 5 (FOLDABLE).
Open project.godot in Godot/Xogot, then run the main scene.

- Desktop: WASD / arrows to walk, mouse to look (click to capture, Esc releases); F lowers the bridge when nearby; R resets.
- Touch: drag left half to walk, drag right half to look; approach the gap and swipe the fold control down (or tap it) to lower the bridge. Reset button restores the scene.
- Begin in Chapter I: Bridge of Memories. Fold the bridge, awaken the Gates of Time, and walk through the opened portal.
- Chapter II begins in the unsolved dark world. Solve its crossings and rings, flip the world into daylight, and ascend to the final hourglass and book portal.
- Reset restarts the current chapter; the I button in Chapter II returns to Chapter I. Direct chapter preview is opt-in for development only.

Third-person mobile adventure with procedural architecture, original guardian models, interactive fold magic, gravity worlds and a cinematic finale. Device FPS must be tested separately.

## Browser build

Use the Web export preset in Godot with matching Web export templates (single-threaded, Compatibility/WebGL 2). Export to an empty directory and serve the complete output over HTTPS. The native Xogot project uses its original graphics settings. The browser profile limits 3D render resolution adaptively, reduces distant shadow and cloud complexity, and uses a smaller live portal preview. Its HUD reports the requested WEB render scale alongside measured FPS. The setting can slightly soften 3D detail and distant shadows; exact performance must be measured on actual devices.

Touch ownership is assigned on press: the left finger walks, the right finger looks, and each retains its role until release even when crossing the center. A third finger cannot steal the camera. Browser mouse emulation and canceled drags are ignored. Test with two simultaneous fingers, both chapter transitions, and a view back towards the start of Chapter II. The Godot headless regression test is `godot --headless --path . --script tests/web_smoke.gd --fixed-fps 60`; this exercises game logic, not browser GPU performance.

### Higher-resolution Web test

Daylight sample warmup is ON; portal and cinematic-material warmups are unchanged. The Web test starts at up to 100% 3D scale with a 1.5M-pixel Chapter I budget, 1M for Chapter II, and 0.8M for wide shots. Sustained low FPS steps down through 90%, 80%, and 70% of that budget; sustained high FPS steps back up. Resizing is deferred during active cinematics and the existing landing hold. The displayed WEB percentage is the actual requested viewport scale, not a guarantee of the physical framebuffer size. Record it with FPS, device, browser, viewport, power state, and route when comparing builds.

The HUD shows WARM sample count, current FPS, Chapter II load time and mean FPS, and last inversion duration and mean FPS. Existing GATE/FLIP/RITUAL numbers are worst frame/step durations in milliseconds. BOOK ARCH and BOOK FINAL appear after visiting each book region: the first number is the largest frame interval, `world` is the longest entire gravity-world update, and `presence` is the longest combined light-seal/visitor update, all in milliseconds since game start. They are independent maxima, not necessarily the same frame; frame time can include GPU/driver waits and does not prove a cause. Reload to clear the maxima. The same-tab Chapter II recovery checkpoint can resume Chapter II. Headless tests check logic, not actual WebGL compilation, visual parity or GPU performance.

## Music

[And Then We Rest](https://www.scottbuckley.com.au/library/and-then-we-rest/) by Scott Buckley — released under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). www.scottbuckley.com.au. Playback fades in and loops; source MP3 is unchanged.

[Shadows and Dust](https://www.scottbuckley.com.au/library/shadows-and-dust/) by Scott Buckley — released under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). www.scottbuckley.com.au. Transcoded to Ogg Vorbis; playback uses looping and crossfades. Full attribution: [assets/audio/CREDITS.md](assets/audio/CREDITS.md).

[Wayfarer](https://www.scottbuckley.com.au/library/wayfarer/) by Scott Buckley — released under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). www.scottbuckley.com.au. Transcoded to Ogg Vorbis; playback uses looping and crossfades.
