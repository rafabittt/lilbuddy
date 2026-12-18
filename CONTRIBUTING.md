# Contributing to LilBuddy

Thanks for helping! Bug reports, fixes and new pets are all welcome.

## Before you start

- Open an [issue](https://github.com/rafabittt/lilbuddy/issues) for bigger changes so we can talk first.
- LilBuddy has one job: a small pet walking around the notch while using as little CPU as possible. Changes that make it heavier are unlikely to be merged.
- Run `swift test` and `./build.sh --run` before opening a pull request, and say in the PR what you tested on (Mac model, macOS version, notch or no notch).
- If you change `Overlay.swift`, `EdgePath.swift` or `NotchGeometry.swift`, watch every pet do a full walk (left wall, bottom, right wall, the corners) and attach a short screen recording if you can. Tip: macOS screenshots don't show the black notch; `open LilBuddy.app --args --debug` outlines it in green.

## Drawing a new pet

Every pet is a grid of letters in `Sources/LilBuddy/Mascots.swift`. It's the easiest way to contribute and needs no drawing software.

1. Copy one of the `static let` pets (for example `cat`) and give it a new `id` and `name`.
2. Draw the `head`: **exactly 10 lines of 11 characters**. `.` is empty; every other letter is a color from your `palette`.
3. Use `O` for the outline and `B` for the body color, because the legs (shared by every pet) use those two letters.
4. Put the eye letters in `eyeKeys`: they become holes in the menu bar icon.
5. Add your pet to `Mascot.all`.
6. Check how it looks on a dark and a light background:

   ```bash
   swift build
   .build/debug/LilBuddy --snapshot /tmp/pets.png && open /tmp/pets.png
   ```

7. Run it for real with `./build.sh --run` and pick your pet in the menu.

Please keep pets original (no characters from games, films or brands).

## License

By contributing you agree that your work is released under the [MIT License](LICENSE).
