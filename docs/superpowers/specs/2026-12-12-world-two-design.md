# World 2: The Great Tree (1.2)

**Asked for:** "make world two. the entire world two should be climbing a christmas tree to fix the corrupted star.
Please use the same philosophies as before."

## Story
Old Drift blew the star out and relit it, but a crack was left behind. Gloom seeps in: the star turns purple and
crooked, the great tree shoots up past the clouds and all its lights go out. Old Drift (a friend now) can't fly near it.
Pom climbs from the lowest boughs to the top, lighting each part of the tree, and heals the star.
It isn't a villain: it is hurt and frightened.

## The same philosophies
- Six stages and a boss; every stage has ideas of its own, and the last stage before the boss remixes them.
- Hand-made rooms, each used once. One power-up stretch per stage, lasting one section.
- Fair but tough: a checkpoint every room, at most 14 s of perfect play apart; every stage 78–125 s at its very quickest.
- Nothing optional on the signed route, every ornament and peppermint reachable (proved by the Pathfinder).
- Whatever a stage uses is taught in Snowman School first: new sixth lesson "Tree Climbing" (w0-6), still optional.
- World and boss open with a cutscene. All art, music and sound made in code. Always snowing.

## Climbing levels (`"climb": true`)
The map is narrow and up to 320 rows tall. Progress (respawn point, power-up stretches, which checkpoint is "ahead")
goes by height, not distance. Dropping more than 9 rows below the last checkpoint puts Pom back there, like a pit.

## Stages
| id | name | its own idea | enemy | power |
|---|---|---|---|---|
| w2-1 | The Lowest Boughs | swinging baubles | – | Sticky Mittens |
| w2-2 | Candlelight Climb | warm air over candles | – | Gust Scarf |
| w2-3 | The Hollow Trunk | paper lanterns that rise; darkness | cone-dropping squirrels | Sticky Mittens |
| w2-4 | Tangled Lights | fairy lights that blink in turn | tangles | Gust Scarf |
| w2-5 | Frosted Needles | ice, and gloom rising from below | gloomlings | Sticky Mittens |
| w2-6 | The Last Branches | everything | all | both |
| w2-7 | The Crooked Star | boss: light the bulbs, five points to heal | | |

**Sticky Mittens** (new power-up): hold toward a wall to cling, jump to spring off it.

**Boss.** One screen. The star throws shards and fires beams (always shown first) while Pom lights every big bulb on
the branches. Each full set heals one of its five points. Falling restarts the current set only.
