# Omegarin Rebirth · Last Call

**Isometric stealth action with short, replayable rescue missions.** Rin follows her sister's recorded voice through a restaurant, a listening station and a foundry. Every room asks the same question. How much danger will you put a stranger in to get closer to the truth?

The three rooms have fixed layouts. Replaying one teaches you its routines, sightlines and timing. For a first attempt, follow the cook from the counter to the table. Watch who can see that table and who will be left in the firing line if you break the screen. The witness needs a safe path to the exit even after you have reached them.

## The first decision

- **Listen.** Hold Shift outside Midnight Koi. The room keeps moving. Decide whether to isolate the guard or make an opening with the door.
- **Slip in.** Use C, take the first guard from behind with E and cut the telephone line. The keeper goes to investigate. Lure him away with Q, then take the witness to the lift.
- **Break in.** Use E to split the door. Knock out the phone before a call goes through. The nearest table can shield the evacuation route, stagger the keeper or trap Rin against a wall.
- **Recover.** A gold arc means the keeper can block a direct attack. You can bait his counter, step around his guard or skip a blade off the wall. Blue is a chance to return fire. Red means get clear.

The measure of a good room is whether getting spotted creates another interesting decision. The direct attack should be tempting, the quiet route should be learnable, and a rescue should be possible either way. Compare the [first-room tests](MIDNIGHT_KOI.md) against a new player's first three tries before increasing the guard count.

## References and what we took from them

| Reference | Design choice in Last Call |
| --- | --- |
| [Hades](https://www.supergiantgames.com/games/hades/) and [Jen Zee on gameplay-led art direction](https://mcvuk.com/business-news/behind-the-art-of-hades-we-value-artistic-integrity-and-excellence-in-artistic-craft-at-supergiant-however-were-first-and-foremost-a-game-design-lead-team/) | Compose for the high camera. Use the brightest small shapes for decisions. Keep the warm kitchen and the blue canal at different values so the door, telephone and guard stand out. |
| [Katana ZERO](https://store.steampowered.com/app/460950/Katana_ZERO/?l=english) | Slow time gives the player a moment to line up a return. A clean return immediately gives back the dash, so defense creates a new route across the room. |
| [Enter the Gungeon](https://store.steampowered.com/app/311690/) | Turn furniture into cover during gunfire. The same table starts as a civilian's work surface and can change the keeper's approach once it tips. |
| [Intravenous development notes](https://store.steampowered.com/news/posts/?enddate=1701349425&feed=steam_community_announcements) | Let a disturbance change what a guard is doing. The first room gives a visible response to a disconnected phone and shows who can hear a lure. |

The focus here is learning a place and getting its occupants out alive. The main progression in this preview is route knowledge, a fuller account of the story and separate one-hit times. There is no randomized loot campaign.

## Where the lighting comes from

1. **World.** The Stage scene uses desktop Forward+ with a generated HDR panorama of the night district. The panorama supplies diffuse and reflected color. The directional key shapes soft shadows. Screen-space ambient occlusion adds contact under boots, tables and lanterns. ACES, color adjustment, glow and distant blur act on the 3D image. The HUD is drawn separately. The optional indirect-light setting enables screen-space bounce lighting.
2. **Materials.** The silk and cedar shaders combine surface normals, roughness, metallic response, fine grain and larger noise variation. Skin and leaves use subsurface scattering. The HDRI and normal maps ship with the project. Their generator lives in [surface_maps.py](source/surface_maps.py). The original lantern is built in Blender by [lantern.py](source/lantern.py). All runtime assets are local.
3. **Canal.** [Garden](garden.gd) places instanced reeds, lanterns and GPU fireflies along the restaurant. Wind bends the blades near their tips. [Water](canal.gdshader) combines Gerstner displacement with a smaller ripple, foam and a moving caustic pattern. A mirrored camera samples selected bank geometry at reduced resolution and cadence. Watch the lanterns to see the reflection. The canal is scenery and does not simulate fluid physics.
4. **Motion.** Camera damping, brief impact stops, modest squash, planted feet and a trailing braid carry the sense of weight. A pool of twelve wet foot marks keeps decal count bounded. This is a grounded game, so the useful equivalent of platformer coyote time is 80 ms to flip a table just after leaving reach. Attack, throw and dash inputs also have short buffers.

## Tune and verify

Start in Midnight Koi. Hold Shift to compare the entrance, then open F1 > Light. Change one value on Night lighting, Garden or Response. Return to the same position, inspect the guard's gold arc against the deck and check that the blue return cue is still legible. Use Escape > Rendering > Light for a cheaper preset. Test in Motion for close shots, then in Field to judge the gameplay view.

On a laptop RTX 3050 in Godot 4.8 Vulkan, the five-guard garden benchmark at 1920 × 1080 internal resolution averaged 69.7 FPS with a 23.03 ms 99th-percentile frame. The Windows window was 1920 × 1055. This short sample used 40 warm-up frames and 180 measured frames. Some frames exceeded the 16.7 ms target for 60 FPS. The benchmark uses scripted movement and invulnerability. It cannot establish a minimum GPU or predict difficulty. See the [README](../README.md) for reproduction commands.
