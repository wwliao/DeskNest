# DeskNest

*A little company for your Mac.*

DeskNest puts a small bird on your desktop. Pick Sanko or Yaya and watch
your companion turn toward the pointer, hop after it, or settle into a nest
in the corner of your screen.

<p align="center">
  <img src="docs/images/DeskNest.gif" width="267" alt="Sanko and Yaya taking turns in the nest, blinking and looking around">
</p>

DeskNest lives in the menu bar and works entirely offline. All artwork is
included. You can use the app in English or Traditional Chinese.

## Meet the pets

| <img src="Tools/Art/Sanko.png" width="80" alt="Sanko"> | <img src="Tools/Art/Yaya.png" width="80" alt="Yaya"> |
| :---: | :---: |
| **Sanko** has a swept-back crest and bright turquoise eye rings. | **Yaya** is a green parrot with a curved orange bill and a yellow-tipped tail. |

One bird joins you at a time. Click the portrait in the menu bar and choose
**Switch Pet** to change companions. Each bird remembers its size, position,
mode and preferences for Auto Relax and Click Through.

## Features

| Mode | What your bird does |
| --- | --- |
| **Observe** | Stays in place and turns its head to follow the pointer in 16 directions. |
| **Follow** | Runs or hops toward the pointer. Pause on another display to bring the bird across. |
| **Relax** | Blinks, looks around and occasionally tilts its head on its own. |

With **Auto Relax** on, your bird takes a break when the pointer stops moving.
Move it again to resume Observe or Follow. You can adjust the delay in Settings.

Click the bird to make it jump, drag it to a new spot, or choose **Return to Nest**
to bring it back to the lower right of the main display. You can hide the nest
without moving the bird.

## Requirements

macOS 13 or later on a Mac with Apple silicon or an Intel processor.

## Installation

1. In **Releases**, look for the Mac download named `DeskNest-Mac-<version>.zip`.
   If there is no release yet, [build from source](#building-from-source).
2. Unzip the download and drag `DeskNest.app` into **Applications**.
3. Open DeskNest, choose a language and a bird, then click **Start DeskNest**.

This development build is signed locally and has not been notarized by Apple.
If macOS blocks the first launch, see the [installation guide](docs/Installation.txt)
for help interpreting the alert and deciding whether to use **Open Anyway**.
The Mac ZIP includes the same guide as `Read Me.txt` in English and Traditional Chinese.

## Building from source

With the Xcode Command Line Tools installed, run these commands from the
project root on macOS.

```sh
./test.sh
./build.sh
open build/DeskNest.app
```

See the [development guide](DEVELOPMENT.md) for the project layout, artwork
previews, bundle checks and packaging instructions.
