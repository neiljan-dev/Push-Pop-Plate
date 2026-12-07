# Push, Pop & Plate

Open `project.godot` in Godot 4.7.2 and press **F5**. Press any key or mouse button at the title, then choose **Start**. Press **F11** anywhere to toggle fullscreen and return to your previous window. The options menu also controls fullscreen and sound effects.

## Working a shift

On Android, hold the on-screen arrows to move and tap **USE** to interact. Tap the cooking controls directly. The Android preset exports a landscape APK for ARM64 and x86-64.

1. Move with **WASD** or the **arrow keys**. The chef starts inside the cashier counter. Press **E** when the first customer reaches the till. You can accept up to three waiting orders.
2. Stand with your feet inside the glowing strip at the bottom of the diner for 0.3 seconds. The oldest ticket determines which station can prepare food. In the kitchen, approach the upper-left grill, right-hand fryer, or lower-left brick oven and press **E**.
3. Use the mouse, or **Tab** and **Enter**, to operate station controls. **Esc** closes the station and retains its progress. Patience, frying and baking continue while you walk between rooms.
4. Carry the plate through the glowing doorway in the kitchen's north wall. Walk around the right side of the register to the customer with the matching ticket number and press **E**. Their reaction resolves the ticket. An expired ticket also releases its place in the queue.

| Station | How to play |
| --- | --- |
| Burger | Select a platform, then a destination. Move one top layer at a time. Only a smaller layer can cover a larger one. Rebuild the ticket’s burger on Plate C. |
| Fried Chicken | Coat and load three baskets. Each starts its own clock at loading. Lift the front basket between 4 and 8.5 seconds. An early or burnt basket affects the whole plate. |
| Pizza | Prepare the front dough to its ticket. Click a topping again to remove it. Bake each of the three recipes in belt order. You can top the next dough while the oven is occupied. |

## Project layout

| Location | Purpose |
| --- | --- |
| `game/ui/Title.tscn`, `game/ui/hud.gd` | Photoshop title and menu, interactive menu actions, tickets, carried food, prompts and feedback. |
| `game/world/Shift.tscn`, `Diner.tscn`, `Kitchen.tscn` | Persistent room instances, glowing passages, furniture footprints, depth sorting, customer lanes and service positions. |
| `game/world/Chef.tscn`, `Customer.tscn` | Four-direction chef movement and reusable customers with tagged walking, idle and reaction animations. |
| `game/model/Session.tscn`, `session.gd` | Shared shift clock, order queue, food quality, carrying and delivery. Select the Session node in the scene to tune arrival intervals, patience, batch size, burger layers and cooking times in the Inspector. |
| `game/model/cooking_job.gd` | Persistent recipe and cooking state for a single ticket. |
| `game/model/queue.gd`, `ingredient_stack.gd` | FIFO operations for the customer line, tickets, fryer and pizza belt. LIFO push, pop and top operations for the three burger platforms. An expired ticket can withdraw from any queue position. |
| `game/stations/` | Separate Burger, Chicken and Pizza scenes with a shared station panel. |
| `assets/`, `tools/extract_art.py` | Runtime artwork, animation resources and effects. The optional Python/Pillow extractor reads the Photoshop and Aseprite sources. Exported assets are included for normal play. |

## Artwork and scope

The four screen textures come from the flattened Photoshop designs at 1980 × 1080. Furniture silhouettes use layer alpha at the original positions. The base resolution is 1920 × 1080. A narrow strip of upper wall or background fills the extra height at 16:9. Rooms, characters, and controls scale together with nearest-neighbor texture filtering. Character atlases retain the supplied frame alignment, tag order and timing at gameplay scale.

The original collection supplies rooms, characters and menu artwork. Ingredient icons, station controls and short sound cues were created for this implementation. Each pizza ticket uses a three-pizza batch to demonstrate FIFO, and each chicken ticket uses multiple baskets. The default burger has three layers, with a four-layer option. A shift persists across rooms for the current run.

The old root kitchen scene and script, chef sheets, `puzzle/` panel and GDExtension, and the prototype's native build and test files were removed. The independent GDScript-to-C++ editor tool remains available. The new gameplay runs in GDScript. Godot skips the original `Game Assets New` directory during import via a `.gdignore` marker.

## Verification

With Godot on PATH, run the following from the project root.

```powershell
godot --headless --editor --import
godot --headless --fixed-fps 60 res://tests/ShiftTest.tscn
```

The integration scene exercises menu navigation, collisions, customer arrivals, station controls, all three physical deliveries, ordering constraints, quality failures, expiring tickets and customer departure. It also checks that partially topped pizza survives a round trip between rooms. To capture the rendered screens under `.godot/`, run the test without `--headless` and append `-- --screenshots --display-checks`. This also exercises F11 and the Options toggle, multiple window sizes, and pointer input after restoring the window.
