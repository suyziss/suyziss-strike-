# Suyziss Strike

An original 3D competitive arena FPS for Android, built with Godot 4.

## Project target

- Release target: **1.0.0**
- Platform: Android (ARM64)
- Engine: Godot 4.x
- Visual target: high-fidelity 3D with scalable quality settings
- Initial game mode: offline round-based objective match against bots

## Original IP

Suyziss Strike uses original maps, names, UI, characters, audio, and visual assets. It is inspired by the broad structure of competitive round-based shooters, not a reproduction of Counter-Strike assets or branding.

## Current development status

The current source prototype has a playable offline round loop: plant the relay, survive or eliminate the defending bots, and win a best-of-13 match. The player has a rifle magazine, reserve ammunition, armor, and health; defenders fire back and can defuse an armed relay. Desktop keyboard/mouse and a basic Android touch HUD are included. This is not a release build: navigation, animation, audio, buying/economy, settings, and device performance still need production work and testing.

## Open in Godot

1. Install Godot 4.x.
2. Import this repository as a project (select `project.godot`).
3. Press F6/F5 to run the main scene.
4. Desktop controls: WASD to move, mouse to look, left mouse button to fire, R to reload, hold E at the site to plant, and Esc to release the mouse.

Android export requires the Godot Android export templates and Android SDK/JDK configured in the editor. On Android, use the on-screen movement/action buttons and swipe the right side of the screen to aim.
