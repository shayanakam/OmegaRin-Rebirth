# Last Call · 0.3.0 playtest notebook

## Design decision

Keep Midnight Koi as the reference room. Before another district, a player who has never seen the controls should be able to read a guard's gaze, make a plan, change it when a guest bolts across the room, and understand why the plan succeeded or failed. The same room needs a satisfying loud solution. The high angled camera and the short time to retry suit both.

The studio workflow in the supplied notes is most useful as a way to test decisions. Build one interaction in a playable room, record it at normal speed, inspect the contact frames, then change the most important failure. Keep the same route as a control. Save expensive sculpting, secondary animation and environment work for silhouettes that still fail in the gameplay view. Keep review footage and editable Blender masters outside the runtime project.

## What changed in three passes

1. **Entry.** In the first recording the room responded almost in unison. Breaking a door now sends a disturbance through the room. Distance changes reaction time. Staff and guests flinch, duck and find a way out. Quiet entry has per-guard awareness, investigation and decay. The closest guard in earshot checks a tossed lure. A quiet disarm can draw attention if someone sees the target fall. The rescued witness can be seen as well.
2. **Counterplay.** Aiming through cover made evasive movement hard to read. Ranged guards lead a visible target and commit to the final angle before firing. After losing a clear lane, guards search their last information or attack the cover. The Warden punishes staying close. A perfect return gives the player a fresh dash. Focus previews one bank. Rin takes a shorter step into a strike and banks into a strafe. Civilians recoil before running.
3. **Routes and feedback.** Two runs stalled at extraction. A live shot could kill a witness after the last guard fell, and the driver waited for a dead witness. The game now cancels live attacks on clear and protects a freed witness by default. The driver also handles a casualty. A single-corner detour failed at the next table in the foundry. The new route follows a graph of clear corners and invalidates paths when cover changes. The Director exposes tuning, perception, route and performance overlays.

## Reproduce the review

Use the commands in [README](../README.md). Field and quiet run the simulation with scripted controls. They know the map and use game state. They are useful for repeatability and cannot measure whether a new player understands the game. The input suite separately drives real Godot key and mouse events. Review movies were captured without audio.

| Test | Result on the 0.3.0 clean import |
| --- | --- |
| Quiet | All three witnesses extracted without an alert. One disarm in the first two rooms, none in the foundry. |
| Field | Eight-direction movement with decisions every 4, 6, 9 or 13 ticks. Eleven rescues and one foundry defeat in twelve attempts. No timeouts. |
| Duel | Standing still lost in all three rooms. Sword pressure and mobile rescue each cleared all three. The fastest sword-only opening took 3.63 seconds. |
| Checks and input | 35 mechanics and projection checks, 27 interaction checks. |
| Clearance | Five armed characters, five actions and 88 samples per action. No threshold failures. The tests sample grip reach and joint distances, so they cannot rule out every mesh intersection. |

For a useful side-by-side, compare the room at entry, the first second after the breach, the first table flip and the lift. Inspect the listening room's long fire lanes and the Warden's sweep separately. The matching workshop view is **F1 → Motion → Game angle**. For guard decisions open **Director / Rules**, turn on **AI intent**, then use **Display** for paths, memory and combat vision. Combat contact checks clear lanes in all directions once alerted. Only stealth uses the narrow sight cone for detection.

## Frame budget

Godot 4.8 Compatibility, RTX 3050 Laptop, VSync off, audio disabled. Windows clamped the output window to 1920 × 1055. The 3D viewport sizes below were measured separately. Each group in the foundry ran for 40 warmup and 180 measured frames with invulnerability, no capture and a 60 Hz simulation increment. The values show average FPS and 99th percentile frame interval in ms. The earlier sample predates the shared material update cache.

| Guards | Earlier 864p | Revised 864p | Revised 1080p | Peak calls at 1080p |
| --- | --- | --- | --- | --- |
| 1 | 119.8 / 8.73 | 119.9 / 8.63 | 117.0 / 14.53 | 382 |
| 5 | 119.7 / 8.71 | 119.8 / 8.69 | 108.0 / 16.16 | 599 |
| 10 | 106.1 / 14.35 | 119.7 / 8.96 | 117.0 / 11.40 | 858 |
| 20 | 96.7 / 16.11 | 92.9 / 18.09 | 100.0 / 15.03 | 1375 |

The 1080p sample met the 16.67 ms target at p99. Revised 864p missed it at twenty guards. Differences between short runs are noisy. These intervals include scheduling and rendering. They do not isolate GPU time, shader compilation, thermal throttling or low-end hardware. Measure longer sessions before raising encounter counts.

## What still needs work, in priority order

These are proposed experiments. Start each as an optional workshop trial with a reset and the same three test routes.

1. **First fight ends too quickly under direct sword pressure.** Have one guard cover the call box instead of running into the doorway. Test whether a new player can still interrupt the call.
2. **An informed driver knows too much.** Add a perception-limited driver and compare missed threats with a blind human playtest before increasing damage.
3. **Quiet solutions can become a memorized run along one wall.** Give the chef a short delivery route that opens a different safe crossing on a visible cue.
4. **Witness agency is limited.** Allow one stop or follow signal. Give a clear warning when the next crossing enters a cone.
5. **Combat alert grants broad knowledge.** Experiment with short, directional shouted reports that share one last-known position and go stale.
6. **Fast strafes expose rigid hips and feet.** Try planted-foot blending on Rin first. Separate the torso aim layer from the gait and compare a running reversal frame by frame.
7. **HUD tags can collide beside a counter.** Give action prompts priority, offset witness tags, and suppress repeated chatter before adding any more labels.
8. **Table choices are similar.** Test a heavy table that takes longer to flip but stops a rifle shot and a light tray that can slide into a guard.
9. **Sound still needs a listening pass.** Compare a muffled knock, a directional call-box click and footsteps on the far side of the door. Test on headphones and speakers with the score on.
10. **Crowd rendering has a long tail.** Profile material changes, repeated weapon parts and shadow passes across several minutes. Compare batches against the same seed before reducing silhouette detail.

## Art and verification routine

- Keep the warm wood, coral architecture and dark negative space. Reserve cyan for player timing and returns, amber for attention and red for urgent danger. Test the screen in motion at 720p, then inspect the highest resolution.
- In Blender, check the eight directions, wireframe, normals, UVs and grip spacing before export. Keep the editable source and runtime GLB separate. In Godot, compare eight directions in the workshop and read the action again in a busy room. This build retains articulated rigid models. Skinning, facial controls, planted feet and a full topology audit remain future work.
- Time the anticipation, contact and recovery against the simulation. Keep the attack trail attached to the weapon, even while the player turns. Review silhouette, lighting and audio separately before adding particles.
- Keep the ten tuning pages in [rules.gd](rules.gd) in sync with play. Test minimum, default and maximum values. Capture a clean run without debugging marks and a diagnostic run with paths and state visible.
- Keep the test route, review notes and version together. Make a clean import, run the input suite and launch the release executable before handing it to a player.
