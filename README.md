# Louisiana museum interactive game

A third-person 3D walkthrough of the Louisiana Museum of Modern Art grounds and interior, built in Godot 4.7. Everything you see is generated from code and baked data. Explore the museum, talk to visitors, take photographs, and follow a short story that ends in a sunset finale, followed by free roam.

**▶ [Play in your browser](https://peihannnn.github.io/louisiana-game/)** (desktop Chrome, Edge or Firefox recommended; about 45 MB to load)

![Demo: walking from the grounds into the museum entrance](docs/demo.gif)

## Running locally

1. Install [Godot 4.7](https://godotengine.org/) (Forward+ renderer).
2. Open `project.godot` in the editor and press Run.

The web version uses Godot's Compatibility renderer, so it skips screen-space reflections and looks slightly flatter than the desktop build. To rebuild it, export the "Web" preset to `build/web/` and push that folder to the `gh-pages` branch.

## Controls

- WASD or arrow keys to move, Shift to run, mouse to look, scroll wheel to zoom
- E to talk or inspect; 1-4 to pick a dialogue answer
- F to toggle photo mode, Space or click to take a photo
- M to toggle the map

## Status

Work in progress. Known issues: photos can include the HUD and the camera flash, and a fast double press of the shutter can capture twice.

## Data and credits

- Building footprints: © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors, available under the Open Database License (ODbL).
- Terrain and building heights: derived from Denmark's national elevation model (laser scan data from the Danish Agency for Climate Data).
- Built with [Godot Engine](https://godotengine.org/) (MIT licence).

This is an independent fan project and is not affiliated with the Louisiana Museum of Modern Art.
