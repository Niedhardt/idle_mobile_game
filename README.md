# idle_mobile_game

An idle mobile game inspired by Idle Obelisk Miner, built with Flutter and Flame
for Android and iOS, with a web version mainly for testing. The game is set in a cat kingdom.
A chonky cat fights monsters automatically through 26 stages: slimes on
stages 1 to 13 in a meadow, and bats on 14 to 26 in a cave. The player helps by holding a finger on
them. Gold buys upgrades. Monsters drop materials: each kind of monster drops
its own, gel from slimes and wings from bats, in four colours. Every kill gives experience, which raises the player level.
At player level 5 the transmutationist unlocks: a robed cat who transmutes
each material into orbs of its own, such as green gel into green gel orbs, in
glowing circles, one after another, even while the player is in the battle.
Materials and orbs pay for transmutationist upgrades (faster transmuting,
the next orb, more circles, fewer materials per orb) and hero upgrades (damage, health, gold, materials and the finger).
The game saves itself on the device, and keeps playing at half speed while it
is closed, for up to 24 hours. With Auto off, the hero stays on the chosen
stage while the game is closed, so the player can farm one material. Tapping
the player level shows all of the player's stats. When something new unlocks,
such as the transmutationist, a popup tells the player, and Go takes them there.
At player level 10 the mine unlocks: miner cats dig eight ores, from copper to
mithril, each with five depths, even while the game is closed. Ore pays for
mine upgrades (more miners, digging speed, the next depth, rich veins) and
hero upgrades (attack speed, critical hits and regeneration). Rich veins appear
while the player watches the mine and break with a few taps. Now and then an
event happens, such as a lost kitten or a friendly mole: a banner tells the
player wherever they are, and a small game in the mine gives the reward. The
blacksmith, by the mine's entrance, smelts bars from ore and orbs in forges.
Bars pay for faster smelting, more forges, pickaxes, a sword and armour, and
the lanterns the miners need to reach each new ore.

## Running it

```
flutter pub get
flutter run -d chrome
```

## Planning

Rules and planning live in the separate `idle_mobile_dev` repository, which
should be checked out next to this one.
