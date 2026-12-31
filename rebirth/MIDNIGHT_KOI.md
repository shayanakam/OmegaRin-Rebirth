# Midnight Koi / 0.4.0

## What the first room teaches

The paper screen gives Rin a choice. Hold Shift to read the room at normal speed while you are still outside. Try watching the cook carry two bowls from the counter to the table. The decision to enter changes that routine. The screen slides aside for C or splits under a forced entry with E. Staff drop what they are doing, duck and run. The guard near the door remains vulnerable to the opening strike.

The second blade guard wears two enamel carp and a red rim on his hat. His post is between the booth and the telephone. Disconnecting the phone quietly draws his attention. A lure or being seen can replace that investigation. During combat he holds his position until Rin approaches or the call ends. His gold arc shows the defended angle. The reply to a blocked hit has a blue tell. Interrupt it after the brief block immunity, parry it, or avoid ever striking the guard from the front.

## First-room experiments

| Godot scripted route | 0.3.0 | 0.4.0 |
| --- | --- | --- |
| Direct sword pressure with automatic defensive reactions | 3.63 s, 2 returns | 6.83 s, 5 returns |
| Mobile rescue | 6.50 s | 6.52 s |
| Stand still after breach | Defeat | Defeat |

Those times come from the in-game encounter clock and exclude hit pauses and pre-entry observation. They compare repeated routes, not human reaction times. The faster attack no longer sweeps the room before the call completes. Using the furniture and a dropped gun is competitive with a sword rush. There is still a quick route along the counter for a player who knows the patrol.

## Editable parts

- In [koi.tscn](rooms/koi.tscn), move the RelayKeeper marker to change his post. The keeper flag assigns the role. The Cook marker has a delivery point in room coordinates. The two Cover rectangles define flippable tables. Verify that a moved post or destination remains walkable.
- [night.gd](night.gd) runs the encounter. Sight checks, table collisions and projectile provenance decide who can block a hit. A banked or returned projectile bypasses the guard. On retry the patrol clock starts at zero. Waiting before entry changes the patrol angle.
- [puppet.gd](puppet.gd) measures displacement, projects it into the facing frame and solves a 22 / 23 unit leg chain for Rin and the blade guard. The upper body can turn separately. The keeper and chef use separate two-handed targets for the hilt and the tray. Articulated parts remain rigid. Dash, strike and knockdown use their own poses. Extreme turns and high custom stride values can still slide.
- [cast.py](source/cast.py) is the Blender generator. The revised Rin, Blade and Chef are in the matching Blender package with the five unchanged characters. Use a fresh Blender background process. Set CAST_ONLY to a comma-separated selection such as Rin,Blade,Chef to rebuild just those sources. Clear it to rebuild the whole cast.
- [rules.gd](rules.gd) supplies 119 tuning entries to F1. Health bonuses apply on spawn. Use Reset and restart to return to standard play. The editable Godot project runs without Blender.

## How to verify

[The Koi checks](tests/koi.gd) exercise the cook, both doors, guard response, counters, broken phone, scouting and the planted ankle during steady runs in four directions. The ankle check excludes direction changes. The broader [clearance check](tests/clearance.gd) samples the weapon relative to the body and ground. Neither test certifies every possible mesh contact.

Use [quiet](tests/quiet.gd) and [field](tests/field.gd) with a graphics device and the user argument --koi-only to capture the first room. Give each a different REBIRTH_REVIEW directory outside the project. Each writes one image every second simulation frame. Encode at 30 fps. The quiet test expects the first disarm as well as an unseen witness extraction. The field driver knows the map and observes simulation state. Both use the running game, with scripted decisions and muted audio. Human play and a listening pass remain separate checks.
