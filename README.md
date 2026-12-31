# Omegarin Rebirth · Last Call

**Godot 4.8 · Playable preview 0.4.1 · Windows x64**

Omegarin Rebirth is an isometric stealth-action game about getting a witness out alive. Scout a room, choose a quiet entry or a breach, and change course when guards react. The preview has three hand-built rooms and a one-hit mode with separate best times.

![Rin scouts patrols and objectives at Midnight Koi](screenshots/midnight-koi.png)

## Play or edit

- **Windows:** Open the repository’s Releases tab, select `v0.4.1`, and download `Omegarin Rebirth 0.4.1 - Windows.zip`. Extract the whole archive and run `Omegarin Rebirth.exe`. The local staging copy of the ZIP is in `release-assets/`.
- **Godot:** Import [project.godot](project.godot) in Godot 4.8, let the assets import, and press **F5**. The project includes the GLB assets. Set Escape → Rendering to Light for a cheaper rendering preset.

**Try Midnight Koi first.** Hold **Shift** to scout. Press **C** at the paper door to slip inside, or **E** to breach. The full controls and both approaches are below.

## Inside the project

- [Encounter simulation](rebirth/night.gd) runs guard suspicion, the call box, combat and witness extraction on the ground plane.
- [Projection](rebirth/ink.gd) maps the floor to the camera and converts mouse aim back to floor coordinates. [Stage](rebirth/stage.tscn) renders the 3D world in an orthographic viewport.
- The [Night Shift workshop](rebirth/workshop.gd) exposes live encounter tuning, rig inspection, and combat practice. The [Midnight Koi playtest](rebirth/MIDNIGHT_KOI.md) and [rendering notes](rebirth/IDENTITY.md) describe what the tests cover.

**Credits:** Parsa, Mohammad Shayan and Ariana. The project uses Godot and Blender. Audio layers and effects carry forward from Omegarin. See [release notes](RELEASE_NOTES.md) for the Windows package details.

## Player and developer guide

| Control | Action |
| --- | --- |
| Enter / H | Start / toggle three lives or one hit |
| Shift before entry | Survey the room and patrol cones without draining focus |
| E or C at the paper door | Breach with a forward slash or slip inside quietly |
| WASD / mouse | Move relative to the screen / aim |
| Left mouse | Cut, parry a blue attack or fire the equipped gun. Hold to repeat. |
| Right mouse | Throw a shuriken. One bounce increases its damage. |
| Q while unseen | Toss a lure near the guard you want to distract |
| Space / Shift | Dash through danger / hold for focus and a shuriken bank preview |
| E inside | Disarm from behind, cut the call box quietly, flip a table, take a gun, free a captive or leave by lift |
| X / R | Discard gun / retry room |
| Escape / F1 | Pause and options / Night Shift workshop |

**Try the quiet route.** Press C at the paper door. In Midnight Koi, get behind the first guard and press E. Approach the red call box along the left wall and cut the line with E. The keeper in the red-rimmed hat will check the dead line. Aim at open floor to the right of the first table and use Q to lure him away. A thin line shows which guard will hear it. The Warden cannot be disarmed. Watch the amber cones and the individual suspicion gauges. Free the witness and keep their route to the lift out of sight. Once the witness escapes with the line cut, you can leave without fighting the remaining guards.

**If you're spotted.** You can also choose to start the fight by breaking the door, attacking, dashing or flipping a table. Hit the red call box with a shuriken before backup arrives. Cover blocks sight, so change direction behind a flipped table to shake a pursuing guard.

**The relay keeper.** A gold arc marks his guard. He blocks a frontal hit and answers with a blue lunge. Step outside the arc, parry the lunge, bank a shuriken off a wall or reflect a shot into him. A flipped table can stagger him. When the call ends he leaves his post.

**In a fight.** Face incoming blue rounds and cut just before impact. A perfectly timed return recharges the dash. Red attacks demand a dodge or cover. A flat table stops movement. Flip it from either long side to catch five projectiles. E picks up a fallen guard's gun. The last trigger pull throws it. The Warden's circular red warning builds toward a sweep followed by blue rounds. Let him commit, escape the radius and return the shots. Clear the hostiles, free the captive, and let them reach the lift before taking it yourself.

## Rendering

Use Godot 4.8 with Forward+ on desktop. Escape > Rendering switches between Full and Light. F1 > Light opens the Night lighting, Garden and Response controls. The canal garden is in Midnight Koi. [Design, influences and rendering notes](rebirth/IDENTITY.md) cover the graphics settings and test results.

## Night Shift workshop

- **Director / Rules** opens seventeen pages. Midnight Koi controls the keeper and chef. Service controls door timing, the phone investigation, steam and the alley light. Footwork controls leg planting and movement. Scouting controls the survey camera, sight cues and night atmosphere. Save setup and Load setup hold one snapshot for the current session. Reset page restores just that page. For guard decisions, turn on AI intent, then use Display to see routes, last sightings and combat vision. Frame stats, shadows and 3D resolution are on Display too.
- **Motion** has an orbiting turntable, an eight-model lineup, solo inspection, speed control, playback, a draggable timeline and frame stepping. Select Attack to demonstrate the action. Select Blade then Guard for the two-handed keeper stance. Motion has shortcuts to the Koi, Footwork and Scouting pages. Civilians flee. Switch Rin's weapon with the button below All models.
- **Rin**, **Combat**, **Enemies** and **Light** change movement, attack timing, guard behavior, alert settings, cloth, camera and hit effects. Spawn health, initial lives and alarm duration take effect when the room restarts.
- **Trials** has three optional rules. A dash can leave a delayed cutting echo, a ricochet can relocate Rin, or a dash at zero ammunition can trade focus for shuriken. Keep and Skip save a preference locally in user://trials.cfg. No vote is sent anywhere.
- **Field** starts any of the three practice rooms. After entering, reopen the workshop to spawn the selected guard, equip a weapon, freeze guards or refill resources. Gameplay changes disable progression and records. Reset & restart restores standard rules. Tuning is session-only. Progress and normal settings live in user://last_call.cfg.

## Godot and Blender

Open [Night](rebirth/night.tscn) for the entry scene. The rooms array contains editable [room scenes](rebirth/rooms). Each Cast marker stores a role and delay. The Cover rectangles supply both the table dimensions and the collision surfaces. Keep clear of the entrance, call box and lift. The three environments use the chapter index to choose a deck, architecture and score.

[Simulation](rebirth/night.gd) runs on the ground plane. [Projection](rebirth/ink.gd) maps the floor to the camera and inverts the transform for movement and aim. [Stage](rebirth/stage.tscn) renders the 3D world, lights and articulated characters into an orthographic viewport. [Architecture](rebirth/venue.gd) batches repeated geometry by shape and finish. [Effects](rebirth/view.gd) draws combat cues over the viewport. [Workshop](rebirth/workshop.gd) drives separate instances of the actual character rigs.

The separate Blender archive contains eight characters and a stone lantern. [lantern.py](rebirth/source/lantern.py) builds the lantern. [surface_maps.py](rebirth/source/surface_maps.py) generates the night panorama and normal maps. [cast.py](rebirth/source/cast.py) rebuilds the quad meshes and named joint hierarchy in Blender 5.3. Run only in a fresh background process. Pass an existing external output directory after -- for the blend files. It writes the matching GLBs to rebirth/models. Blender source faces are quads. GLBs use triangles for playback. [Puppet](rebirth/puppet.gd) drives the rigid joints, procedural stance and attack poses, off-hand grip and spring motion. There is no baked animation library or facial performance capture. [weave.py](rebirth/source/weave.py) optionally regenerates the packed texture with NumPy and Pillow. Audio layers and effects are adapted from the earlier Omegarin project.

## Verification

Run the following from the Godot project folder with Godot 4.8 on PATH. The GPU tests need a graphics device. The scripted runs disable profile writes. Screenshots go to user://reviews unless REBIRTH_REVIEW points to a different directory.

~~~sh
godot --headless --import
godot --headless --script res://rebirth/tests/duel.gd
godot --headless --script res://rebirth/tests/quiet.gd
godot --headless --script res://rebirth/tests/field.gd
godot --headless --script res://rebirth/tests/clearance.gd
godot --fixed-fps 60 --script res://rebirth/tests/checks.gd
godot --fixed-fps 60 --script res://rebirth/tests/input.gd
godot --fixed-fps 60 --script res://rebirth/tests/koi.gd
godot --fixed-fps 60 --script res://rebirth/tests/lab.gd
godot --disable-vsync --resolution 1920x1080 --script res://rebirth/tests/benchmark.gd -- --garden --native
~~~

The duel compares inactivity, sword pressure and a mobile rescue strategy. It exercises gameplay with simulated decisions. The rig check samples weapon paths, hand separation, grip reach and braid clearance. This preview covers three authored encounters. It has no procedural campaign, controller support or full-body collision solver. Audio, difficulty and animation still benefit from human playtests.

[Midnight Koi playtest and technical notes](rebirth/MIDNIGHT_KOI.md) / [Previous playtests and review workflow](rebirth/REVIEW.md)
