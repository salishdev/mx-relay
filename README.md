# MX Relay

Use MX Master 4 gestures and reverse vertical wheel scrolling on the Mac you control through Universal Control. MX Relay runs in the receiving Mac’s menu bar. The mouse stays paired with the other Mac, where Logi Options+ keeps its usual settings.

## Install

With Homebrew: `brew install --cask salishdev/tap/mx-relay`, then continue from step 3.

1. On the receiving Mac running macOS 13 or later, download **MX-Relay-notarized.zip** from [Releases](https://github.com/salishdev/mx-relay/releases).
2. Unzip it, move **MX Relay.app** to Applications and open it.
3. Allow MX Relay under **System Settings → Privacy & Security → Accessibility**. If needed, enable Input Monitoring too. Quit and reopen the app.
4. Open **MX** in the menu bar to adjust gestures, pause filtering or enable launch at login.

## Using both Macs

Run version 0.2 on both Macs with **Automatic Handoff** enabled. Enable **Launch at Login** on each Mac if desired. After moving a receiver or switching Bluetooth connections, allow a second for the menu to refresh.

MX Relay accepts events attributed to Apple's Universal Control process. For events without that attribution, it checks for a physical USB or Bluetooth mouse on the receiving Mac. With a mouse connected, it leaves those events alone. With no mouse detected, it handles matching events. If detection fails it passes unattributed events through unchanged.

This fallback works best when a single receiver moves between Macs. A parked receiver or another mouse can keep filtering off. If the MX menu shows a local mouse while you are receiving input, disable **Automatic Handoff** on that Mac to restore the original always-on filtering. Conversely, a device that does not register as a physical mouse can still have its scrolling reversed. The MX menu shows the last vertical scroll source and whether it was reversed.

## Mouse buttons

Open **MX → Mouse Buttons** on the receiving Mac. Each button can pass through unchanged, send Back or Forward, act as a middle click, trigger Look Up, run a gesture action or do nothing. Button mappings work with gestures turned off.

| MX Master 4 button | Quartz number | Default |
| --- | --- | --- |
| Wheel click | 2 | Pass through (native middle click and drag) |
| Back | 3 | Command-[ |
| Forward | 4 | Command-] |
| Gesture button (the small button in front of Back and Forward) | 5 | Look Up (Control-Command-D) |
| Thumb pad (haptic sense panel) | 6 | Gestures |

Extra buttons appear when pressed and stay listed once configured. The thumb pad is reserved for gestures.

The Mode Shift button below the wheel can't be mapped. When the pointer leaves the Mac running Logi Options+, Options+ releases it and the mouse uses it to switch the wheel between ratchet and free-spin, so the receiving Mac gets no event. See the [Mode Shift investigation](docs/mode-shift.md).

## Gestures

Hold the thumb pad and move the mouse. Universal Control forwards it as Quartz button 6 on the tested MX Master 4. MX Relay reads the receiving Mac’s Mission Control arrow shortcuts and triggers one action per press.

| Swipe | Default action |
| --- | --- |
| Left | Next Space |
| Right | Previous Space |
| Up | Mission Control |
| Down | Application Windows |

Pick an action for each direction in the menu. Lower the default threshold of 100 counts for shorter swipes. **Hold Pointer Still** suppresses motion during the gesture, with a four-second timeout if the release event gets lost.

If a shortcut fails, test it on the receiving keyboard. Restart MX Relay after changing Mission Control shortcuts. Disabled shortcuts and bindings to other keys are skipped. Missing settings default to Control plus the corresponding arrow.

## Scrolling and privacy

**Reverse Vertical Wheel** is on by default. Scroll once and check the event type in the MX menu. If it says Smooth, try **Include Smooth Wheels**. Horizontal scrolling, phased events and momentum are left alone.

Automatic handoff is a heuristic. Matching local input, including unphased trackpad events, may still be affected. It processes events locally without a network service. Pause or quit from the menu to restore normal input.

## Build and test

Install Xcode Command Line Tools on macOS, then run the following from the checkout.

```sh
./build.sh
open "MX Relay.app"
```

The build produces an ad hoc signed universal app and ZIP. It runs gesture, shortcut, button and synthetic scroll checks without sending input. For a manual check, try all four gestures across two Spaces, verify vertical and horizontal scrolling, then pause and compare.

Maintainers can run `./release.sh` after building to sign, notarize, staple and validate the release using the configured Developer ID and Keychain profile. The distribution archive is `MX-Relay-notarized.zip`. Then `./publish.sh NOTES.md` creates the GitHub release from it and points the Homebrew cask in [salishdev/homebrew-tap](https://github.com/salishdev/homebrew-tap) at the new version. Bump `CFBundleShortVersionString` in `build.sh` first. Try `--dry-run` to see the cask change without publishing anything.
