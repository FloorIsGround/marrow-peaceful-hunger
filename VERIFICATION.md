# Behavior and verification

## Reference

The reference was [Jason13's Forge 1.20.1 release 2.2.0](https://www.curseforge.com/minecraft/mc-mods/peaceful-hunger/files/7108487), CurseForge project 1034453, file 7108487. Its SHA-256 was `153fc320fbeacc33847c184f44c2a5ff7b296543dcf7bdbed59ac4534ec2adda`. The file was used as an opaque input in isolated games. The port was written from public metadata, the generated settings and game behavior. No reference source, classes, bytecode or artwork were used.

The [published project license](https://www.curseforge.com/minecraft/mc-mods/peaceful-hunger/license) and file metadata identify the Unlicense. A separate CC0 text accompanied the original file. SHA-256 checks for the preserved notices are below.

| Notice | SHA-256 |
| --- | --- |
| [Unlicense](mod/LICENSE), matching [the project's license file](https://github.com/Mods-For-Lupin-OLD/Peaceful-Hunger/blob/1d82299b0aed737cb4bab9f72c5817ea93917c1d/LICENSE) | `b5065838cbac452dfc855ba6e6e031481ad2c68406f70d21ead9321374653e6c` |
| [CC0 1.0 Universal](mod/LICENSE-UPSTREAM-CC0) | `a2010f343487d3f7618affe54f789f5487602331c0a8d03f49e9a7c547cf0499` |

## Black-box observations

The verification set used 19 isolated Forge 47.3.32 server launches. It covered two simultaneous players, all eight combinations of the two settings, clean starts in different difficulties and two launches without the reference mod. A test datapack recorded game time, food, saturation, exhaustion, health, food timer and mode through vanilla commands on synthetic players. The tests used server game time for cadence. All health values below are HP, with 2 HP per heart.

| Experiment | Observed on the reference |
| --- | --- |
| Fresh Survival, Peaceful, default settings | 20 food, 5 saturation and no exhaustion. One second of Hunger amplifier 255 spent the saturation first and left 19 food, 0 saturation and about 1.6 exhaustion. An idle peer remained full. With the mod absent the food bar stayed at 20. |
| Hunger and damage | On 19 food and no saturation the first heal was 1 HP at tick 80, adding 6 exhaustion. With 20 food and 5 saturation the first heal was about 0.833 HP at tick 10. Below 18 food there was no food-based healing. |
| Eating with natural regeneration off | At zero food, four loaves of bread reached 20 food and 20 saturation. A fifth did nothing. Five apples on the Adventure player reached 20 food and 12 saturation. Both players kept their existing health until regeneration was enabled again. |
| Empty bars, default settings | The two bars first reached zero at game ticks 740 and 772. Each player took the first hit on the 80th empty tick, at 819 and 851 respectively. Across 37 hits, every subsequent hit arrived exactly 80 ticks later until death. |
| Difficulty | The configured hunger level applied in every world. Level 3 killed at zero food even in fresh Easy and Normal worlds. Level 1 stopped at 10 HP in Hard. Level 2 stopped at 1 HP. Level 0 spent saturation and exhaustion without reducing food. Loading already-empty players at level 0 reduced 11 HP to 10 and left 2 HP alone. |
| Rapid difficulty changes | With two consecutive one-second Hunger effects on each player and 16 switches between Peaceful and Normal during the second effect, the players each had 13 food at level 3 and 20 at level 0. Remaining exhaustion was about 3.2 in both runs. |
| Bonus regeneration | With the option on, Peaceful replenished food and health only while the world allowed regeneration. Switching away from Peaceful stopped the bonus. With the option off, ordinary food-based healing was still available. |
| Modes and rejoin | Creative and Spectator ignored new Hunger charges and starvation damage. Survival and Adventure took damage again on return. An ordinary rejoin retained 7 food, no saturation and about 1.2 exhaustion. |

To repeat the main control, use a fresh isolated Peaceful world, two Survival clients and the default config. Run `effect give @p minecraft:hunger 1 255 true` on one player. Inspect `foodLevel`, `foodSaturationLevel`, `foodExhaustionLevel`, `Health` and `foodTickTimer` with `data get entity`. Extend the effect until the bar is empty, then record health once per tick. For eating tests turn off `naturalRegeneration`, use normal item inputs and turn it back on. Repeat without the mod and with each setting changed on a fresh start. The 26.4.1 scenarios use the newer `minecraft:natural_health_regeneration` rule name.

## Marrow implementation

On 26.4.1, setting only `HUNGER_RULE_PEACEFUL` stopped the extra regeneration. After saturation ran out, a Peaceful world still consumed exhaustion without lowering food. The same player lost food in Normal. This is why the server hook reads player vitals during simulation.

- Joining, respawning and leaving update a session-local list. An initial scan picks up players already present when the mod loads. There is no persistent player record or scheduler.
- Only this mod's hunger mask changes. Marrow combines masks across slots and clears the slot on unload. The mod leaves game rules, maximum food and ordinary food-based healing unchanged.
- Minecraft supplies exhaustion, spends saturation and handles all item use. Once saturation reaches zero, the mod handles drain while a vulnerable player still has food. It subtracts four exhaustion at most once per running tick when exhaustion is strictly above four. The food delta depends only on the configured level. This keeps a difficulty switch from changing the cost partway through a drain cycle.
- On an empty bar the mod suppresses vanilla starvation and uses one 80-tick counter per player. This avoids a vanilla hit slipping through on the very tick a difficulty change raises the damage limit. A due hit goes through the queued `minecraft:starve` damage path. A separate read-only test mod observed 1 HP of starvation damage at game ticks 197, 277, 357, 437 and 517 while the world cycled through Peaceful, Easy, Normal, Hard and Peaceful. It also confirmed lethal starvation hits at 1 HP in Peaceful, Easy and Normal.
- Refilling the food bar, dying, disconnecting, resetting the world or unloading the pack ends the starvation interval. A live entity replacement, such as returning from the End, retains the interval. Frozen simulation adds no time. Individual simulation steps count.

### Limits

The target game owns food definitions, healing and the optional Peaceful bonus. In particular, 26.4.1 can refill saturation at full food with the bonus on. The corresponding 1.20.1 control held saturation at zero after the Hunger effect. The SDK does not expose the persisted vanilla food timer. A partial starvation interval starts over after rejoin or reload of the pack, and the first hit can differ by a tick around the empty-bar snapshot. Normal food, saturation, exhaustion and health remain game-owned. A config reload retains an active interval.

The slot mask preserves other mods' flags. The SDK does not expose which other slots are replacing the same rules. Combining independent replacements for unsaturated drain or starvation can charge twice. No compatibility claim is made for that combination.

## Results for 0.1.0

- Blood check and lint passed with zero findings. Direct native Blood and Marrow each passed the same 16 tests. Both seeded tests passed 128 cases each. These cover mixed exhaustion inputs and variable-length empty intervals. SimHost tests also exercise masks from another mod slot, a custom food maximum, config changes, entity replacement, unload and freeze.
- Marrow passed strict wiring, sandbox and side checks. Two clean source pack builds matched byte for byte. The 12,222-byte `.marrow` contained nine files. Marrow reported BLAKE3 `ef4e5c7f4cf5f37b6aae92f9d620427dd728d735df4133b2a78c3288a6d4374f`. Both the compiled pack and the release build contained one server mod, zero assets and only the WorldRead and WorldWrite capabilities.
- Default and configured dedicated startup and restart passed on three hosts covering Linux and Windows. The eight real client scenarios below passed 298 driver checks and 36 positive server markers in total, including the control without the mod. The two-client dedicated run also passed. Rejoining preserved food, health stayed constant during a freeze and stepping 80 ticks produced one further starvation hit.
- Local and three-host generic fuzz runs passed with no traps or violations. Each used seed 1034453, 100 episodes of 100 actions and a 5% fault rate. The seeded hunger tests and the live checks provide the behavioral evidence.

The [microbenchmark](tests/bench.blood) compares the pure rule functions with a direct calculation on the same synthetic 320-tick trace. All 72 input phases had matching checksums. In one native `-O3` run with nine samples, median time per trace was 374.9 ns for the rule functions and 389.7 ns for the reference. These timings include synthetic input generation and exclude host calls, rendering and networking. They cannot predict server throughput.

## Reproducing the checks

Run `tests/check.sh` with Marrow 0.3.25, Blood 0.0.26 and a compatible compiler on the path. It stages the SDK and mod in a temporary directory, then runs the direct Blood checks, seeded cases, benchmark, Marrow checks, scenario validation, pack, fuse, inspection and generic fuzzer. The script removes its temporary output on exit.

Use `tests/fleet.sh SUITE HOSTS [OUTPUT]` with Bash, jq and a configured `marrow-fleet` installation. Supply a comma-separated list of available hosts. Test configuration files are staged only in the disposable game directory. The default output is under `build/fleet/`.

| Suite | Required behavior |
| --- | --- |
| `server`, `configured` | Clean dedicated startup and a fresh JVM on the same disposable world. Both settings load, and the game rule the test operator changed from true to false stays false after restart. |
| `control` | Marrow without this mod. Food holds at 20 in Peaceful, drains in Normal, and refills only after returning to Peaceful with regeneration enabled. |
| `survival` | Default drain, slow healing, no free healing, starvation below 10 HP, four real bread uses, no healing with the rule off and saturated healing after it is turned on. |
| `lethal` | Death counter increments and respawns in Peaceful, Easy and Normal, followed by fresh hunger loss. |
| `switch` | Spend exhaustion while alternating Peaceful and Normal every tick. Three successive Hunger effects leave 19, 13 and 6 food. |
| `cadence` | Consecutive 1 HP hits as the world changes from Peaceful through Easy, Normal and Hard and back. |
| `peaceful`, `easy`, `normal` | Custom levels 0, 1 and 2. Check exhaustion without food cost across rapid difficulty switches, the 10 HP cutoff across a switch to Hard, and the 1 HP cutoff with bonus refill enabled. These suites require a client supporting disposable config staging. |
| `multiplayer` | Two synchronized clients. Check Survival, Creative, Spectator and Adventure, exhaustion, rejoin, independent health, freeze and an 80-tick step. |
| `fuzz` | Generic Marrow runtime smoke test with a fixed seed. This mod registers no blocks, so the block-conservation oracle has no hunger coverage. |

Client scenarios require strict input, nonblank screenshots, zero dropped commands, clean game logs and positive server markers. The log exceptions are for offline account and Realms requests. The fleet wrapper requires each marker because command submission can succeed even when an in-game condition was false. Server and multiplayer jobs also reject command failures, traps, reentrant hook warnings and mod errors.
