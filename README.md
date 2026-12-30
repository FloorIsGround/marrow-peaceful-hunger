# Peaceful Hunger for Marrow

An unofficial server-side port of Jason13’s [Peaceful Hunger 2.2.0](https://www.curseforge.com/minecraft/mc-mods/peaceful-hunger/files/7108487). You can play on Peaceful and still need to eat. The mod targets Minecraft 26.4.1 with Marrow 0.3.25. The source package is [`mod/`](mod) and its ID is `peaceful-hunger`.

**The default hunger difficulty is Hard in every world.** Starvation can kill a player on Peaceful, Easy or Normal too. Changing the world difficulty still controls mobs. To keep a health cutoff, choose hunger difficulty 1 or 2 below.

<!-- release-gallery -->
![On Peaceful, the food bar stays partly empty after exhaustion.](docs/media/hungry.png)

[Download 0.1.0](https://github.com/FloorIsGround/marrow-peaceful-hunger/releases/tag/v0.1.0) · Server or single-player host · [Release checks](release/README.md)

<details>
<summary>More gameplay screenshots</summary>

![Eating a loaf restores food and takes one bread from the stack.](docs/media/meal.png)

Eating a loaf restores food and takes one bread from the stack.

![The player starts the test with full health and food.](docs/media/full.png)

The player starts the test with full health and food.

</details>

<!-- /release-gallery -->

## Playing

- Survival and Adventure use normal exhaustion, saturation, meals and food-based healing. In Peaceful, running out of saturation can now cost food. The free Peaceful refill and healing are disabled by default.
- With an empty food bar, starvation can take 1 health point (half a heart) every 80 simulation ticks. Creative and Spectator players are exempt from the mod's food charges and damage.
- The mod leaves the world's natural health regeneration rule alone. Turning that rule off stops food-based healing. Players can still eat and starve.

## Configuration

Both settings are optional. To change them, use plain text in the server or integrated game's `config/peaceful-hunger.bcfg`. The defaults are shown here.

```text
hunger_difficulty = 3
natural_regen_in_peaceful = false
```

| `hunger_difficulty` | After saturation runs out | Starvation hits when health is |
| --- | --- | --- |
| 0 · Peaceful | Exhaustion costs no food | Above 10 HP if already empty |
| 1 · Easy | Exhaustion costs food | Above 10 HP |
| 2 · Normal | Exhaustion costs food | Above 1 HP |
| 3 · Hard | Exhaustion costs food | Above 0 HP |

The cutoff is checked **before** each hit. For example, 1.5 HP can drop to 0.5 HP at level 2. The mod does not raise low health to the cutoff.

Set `natural_regen_in_peaceful = true` to allow Minecraft's extra Peaceful refill and healing when the world also permits natural regeneration. This option has no effect outside Peaceful. A restart loads the file. The mod also handles Marrow's config reload event. An invalid setting logs a warning and falls back to its own default.

## Build and test

Use Blood 0.0.26 with its compatible Clang and a Marrow 0.3.25 CLI, SDK and runtime from the same installation. If your compiler is installed separately, set `BLOOD_CC` to its executable. There are no external mod or scheduler dependencies.

```sh
marrow check mod --sandbox --strict-wiring --blood
marrow test mod
mkdir -p build
marrow pack mod -o build
(cd build && marrow fuse ../mod --compile --sandbox --check-sides -o peaceful-hunger.clot)
```

For a source pack, include the directory containing [`marrow.blood`](mod/marrow.blood) in the pack's mods directory and fuse it with the rest of the pack. The mod runs on the server, including a single-player integrated server. It adds no client interface, resources or commands.

Rejoining starts a new starvation interval. Combining this mod with another replacement for hunger drain or starvation can charge twice.

Run [`tests/check.sh`](tests/check.sh) for the extended local checks. See [verification and compatibility notes](VERIFICATION.md) for the game scenarios, black-box results and known differences.

## Credit and license

This is an independent Blood implementation. It has no official affiliation with Jason13 or MarrowMC. The original project is [Peaceful Hunger](https://www.curseforge.com/minecraft/mc-mods/peaceful-hunger) by Jason13 (jason13official). No upstream implementation, JAR, icon or media is distributed.

The new code uses the [Unlicense](LICENSE). The [attribution notice](mod/LICENSE-NOTICE) identifies the original project's [published license](https://www.curseforge.com/minecraft/mc-mods/peaceful-hunger/license) and the separate [CC0 1.0 notice](mod/LICENSE-UPSTREAM-CC0) included with the reference file. Both texts ship with the mod.
