# Profession Skills

A Project Zomboid (Build 42) mod: professions start with the skills of someone who did
the job for a living. A Carpenter can build, a Mechanic can fix cars, a Tailor can sew.

[Steam Workshop page](https://steamcommunity.com/sharedfiles/filedetails/?id=3856906193)

- Main trade skills start at 8 (First Aid 9 for the Doctor), with related skills raised to match.
  The full table is in [workshop.txt](workshop.txt).
- Skills are only raised, never lowered. Fitness, Strength and point costs are unchanged.
- Works in single player and multiplayer (server and players both need the mod).

## How it works

[ProfessionalStartingSkills.lua](Contents/mods/ProfessionalStartingSkills/42/media/lua/shared/ProfessionalStartingSkills.lua)
raises the XP boosts on the game's profession definitions at boot. The game turns those boosts
into starting levels (summed with trait boosts, capped at 10), so character creation needs no
other changes. It runs in `shared`, so the server and every client agree. To change the levels,
edit the `Levels` table at the top of that file.

## Layout

```
workshop.txt                      Workshop title, description, item id
preview.png                       Workshop preview image
publish.sh                        Upload with steamcmd
set-tags.py                       Set the Workshop tags
Contents/mods/ProfessionalStartingSkills/
  common/                         Required by Build 42 (empty)
  42/mod.info, poster.png, icon.png
  42/media/lua/shared/ProfessionalStartingSkills.lua
```

## Publishing an update

```bash
STEAM_USER=<steam login> ./publish.sh "What changed"
```

steamcmd cannot set tags, so `publish.sh` ignores the `tags=` line in workshop.txt. This sets them,
and nothing else, through the running Steam client (it replaces all existing tags):

```bash
./set-tags.py 3856906193 "Build 42" Skills Balance Multiplayer
```

For local testing, link this folder into `~/Zomboid/Workshop/` and enable the mod in game.
