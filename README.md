# MX Relay

Use MX Master 4 gestures and reverse vertical wheel scrolling on the Mac you control through Universal Control. MX Relay runs in the receiving Mac’s menu bar. The mouse stays paired with the other Mac, where Logi Options+ keeps its usual settings.

## Install

1. On the receiving Mac running macOS 13 or later, download **MX-Relay-notarized.zip** from [Releases](https://github.com/salishdev/mx-relay/releases).
2. Unzip it, move **MX Relay.app** to Applications and open it.
3. Allow MX Relay under **System Settings → Privacy & Security → Accessibility**. If needed, enable Input Monitoring too. Quit and reopen the app.
4. Open **MX** in the menu bar to adjust gestures, pause filtering or enable launch at login.

## Gestures

Hold the thumb button and move the mouse. Universal Control forwards this button as Quartz button 6 on the tested MX Master 4. MX Relay reads the receiving Mac’s Mission Control arrow shortcuts and triggers one action per press.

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

Filtering applies to matching input from any device, including local mice and potentially unphased trackpad events. MX Relay does not identify a specific mouse or detect which Mac owns the pointer. It processes events locally without a network service. Pause or quit from the menu to restore normal input.

## Build and test

Install Xcode Command Line Tools on macOS, then run the following from the checkout.

```sh
./build.sh
open "MX Relay.app"
```

The build produces an ad hoc signed universal app and ZIP. It runs gesture, shortcut and synthetic scroll checks without sending input. For a manual check, try all four gestures across two Spaces, verify vertical and horizontal scrolling, then pause and compare.

Maintainers can run `./release.sh` after building to sign, notarize, staple and validate the release using the configured Developer ID and Keychain profile. The distribution archive is `MX-Relay-notarized.zip`.
