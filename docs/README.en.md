# HiScale

A native macOS menu bar utility for switching between existing HiDPI modes and adjusting brightness. The interface is in Simplified Chinese.

[Download](https://github.com/iur33/HiScale/releases/latest) · [简体中文](../README.md) · [MIT](../LICENSE)

![HiScale display modes](main.png)

## Install

Download the arm64 ZIP, unzip it and move HiScale.app to Applications. The deployment target is macOS 26.0 on Apple silicon. Tested on an M3 Mac running macOS 27.3.1. The binary is ad hoc signed and has not been notarized by Apple. macOS may block it. To check the download against the accompanying checksum, run `shasum -a 256 -c SHA256SUMS` in the folder containing both files.

## Use

- Filter by resolution, refresh rate or favorites. Select a mode for a 15-second trial. HiScale attempts to restore the previous configuration on timeout. Confirmed modes last until you quit.
- The menu bar slider shows HiDPI modes matching the current aspect ratio and refresh rate. Move left for larger text, right for more desktop space. Adjust mirrored desktops on the primary display.
- The light-load filter compares rendered pixels per second with the current mode. The menu bar warns above the launch or connection baseline. This is a rendering estimate, not a power measurement.
- Software dimming affects the whole mirrored desktop. It does not control external monitor backlights. Built-in backlight control uses a private DisplayServices interface and may be affected by automatic brightness or OS updates. At 0% the display can go dark. Use the keyboard brightness-up key to recover. Backlight changes can persist after quitting.
- Closing the window leaves the menu bar utility running. Click its power button to quit. In the foreground, use Command–Option–Up/Down for software brightness or Command–Option–0 to reset.

HiScale only lists modes supplied by macOS. It does not create virtual displays or install display overrides.

## Build

From the repository root, run `bash build.sh` then `open HiScale.app`. Full Xcode is required for the icon compiler. Developed with Xcode 27.3. No third-party packages are required.

Run `bash check.sh` in a logged-in graphical session with an active display for read-only checks, simulated backlight tests and UI renders. The optional `--dim` flag briefly applies a 99% dimming overlay setting.

Developed with assistance from OpenAI Codex. The original app icon was AI-generated.
