# HiScale

A native macOS menu bar utility for switching between existing HiDPI modes and adjusting brightness. The interface is in Simplified Chinese.

[Download](https://github.com/iur33/HiScale/releases/latest) · [简体中文](../README.md) · [MIT](../LICENSE)

## What can I do with HiScale?

If text looks too small on an external monitor, HiScale helps you find a comfortable desktop size while keeping your preferred refresh rate. It works with built-in displays too.

| Goal | How to do it |
| --- | --- |
| Make text larger or fit more windows | Move the menu bar resolution slider left for larger text or right for more space. |
| Keep a high refresh rate | The slider matches the current refresh rate and aspect ratio. Filter by refresh rate in the main window to see other combinations. |
| Try a mode without getting stuck | Select it for a 15-second preview. HiScale attempts to restore the previous mode if you do not confirm. |
| Find a favorite setup | Star a row and use the favorites filter. Each display has its own favorites. |
| Reduce glare at night | Dim the desktop in software or adjust the Mac’s built-in backlight separately. |

**Limits:** HiScale switches between modes macOS already provides. It cannot create missing HiDPI modes, add unsupported refresh rates, create virtual displays or control external monitor backlights.

## Example: larger text at 120 Hz

![HiScale display modes](main.png)

<img src="menu.png" width="270" align="right" alt="Menu bar controls">

In the screenshot, the desktop fits **1600 × 900** points of content. macOS draws it at **3200 × 1800** pixels. HiDPI uses those extra pixels to draw finer edges. The panel’s physical resolution stays the same.

1. Select the display. For a mirrored desktop, select the primary display.
2. Enable HiDPI and filter by **120 Hz**. If **1344 × 756** is available, preview it for larger text at the same refresh rate. We tested switching between these two modes and restoring the original on one external monitor.
3. Confirm to keep the mode until you quit, or restore it immediately. The menu bar slider starts a preview when you release it.

Missing a mode? Open the main window, clear the search, select all refresh rates and turn off favorites and the light-load filter. Turn off the HiDPI filter to include standard modes.

<br clear="right">

## Install

Download the arm64 ZIP, unzip it and move HiScale.app to Applications. The deployment target is macOS 26.0 on Apple silicon. Tested on an M3 Mac running macOS 27.3.1. The binary is ad hoc signed and has not been notarized by Apple. macOS may block it. To check the download against the accompanying checksum, run `shasum -a 256 -c SHA256SUMS` in the folder containing both files.

## Rendering load and brightness

- The light-load filter compares rendered pixels per second with the current mode. The menu bar warns above the launch or connection baseline. This is a rendering estimate, not a power measurement.
- Software dimming ranges from 25% to 100% and affects the whole mirrored desktop. It does not control external monitor backlights. Built-in backlight control uses a private DisplayServices interface and may be affected by automatic brightness or OS updates. At 0% the display can go dark. Use the keyboard brightness-up key to recover. Backlight changes can persist after quitting.
- Closing the window leaves the menu bar utility running. Click its power button to quit. In the foreground, use Command–Option–Up/Down for software brightness or Command–Option–0 to reset.

## Build

From the repository root, run `bash build.sh` then `open HiScale.app`. Full Xcode is required for the icon compiler. Developed with Xcode 27.3. No third-party packages are required.

Run `bash check.sh` in a logged-in graphical session with an active display for read-only checks, simulated backlight tests and UI renders. The optional `--dim` flag briefly applies a 99% dimming overlay setting.

Developed with assistance from OpenAI Codex. The original app icon was AI-generated.
