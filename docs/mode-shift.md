# MX Master 4 Mode Shift

The Mode Shift button below the wheel can't reach the Mac receiving Universal Control input, so MX Relay doesn't map it.

## Why

Logi Options+ claims ("diverts") the MX Master 4's Back, Forward, gesture button, thumb pad and Mode Shift over HID++, the Logitech protocol. When the pointer crosses to the receiving Mac, Options+ releases them all. The first four then send ordinary mouse buttons, which Universal Control forwards. Mode Shift has no ordinary button: the mouse uses it to switch the wheel between ratchet and free-spin, and no host sees a click.

Read-only HID++ logging on the sending Mac confirmed this. With the pointer away, a Mode Shift press shows up only as a wheel mode change. Synthetic events posted on the sending Mac don't help either: Universal Control forwards only real hardware input.

## Native button numbers on the receiving Mac

| Control | Number |
| --- | --- |
| Wheel click | 2 |
| Back | 3 |
| Forward | 4 |
| Gesture button (in front of Back and Forward) | 5 |
| Thumb pad (haptic sense panel) | 6 |
| Mode Shift | none |

## If you want it later

Carrying Mode Shift across needs a second path from the sending Mac, such as MX Relay running on both Macs and talking over the local network, or a virtual HID device that Universal Control treats as hardware. Neither is built.
