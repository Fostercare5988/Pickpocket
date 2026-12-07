# Pickpocket

One key picks every pocket in reach.

For **World of Warcraft 1.12.1** with [ClassicAPI](https://github.com/brues-code/ClassicAPI) and [NamPower](https://github.com/brues-code/nampower). Rogues only.

- **One press, the whole pack.** In stealth, press the key: Pick Pocket goes to each humanoid in reach in turn (your target first, then the mob under your mouse, then the rest) and the loot goes into your bags. Your target does not change.
- **Only what can be picked.** Players, the dead, mobs in combat, friendly mobs, non-humanoids and mobs out of reach are passed over.
- **No mob twice.** A mob you picked, or that had no pockets left, is passed over for ten minutes or until it dies and comes back. A pick that fails (out of reach, out of sight) is tried again on the next press.
- **It stops by itself** when nothing is left in reach, when you leave stealth, or when you press again. With full bags the loot window stays open; close it and the next mob is picked.

## Install

[Download Pickpocket](https://github.com/Fostercare5988/Pickpocket/releases/latest/download/Pickpocket.zip) and extract it into `Interface/AddOns/`. The folder should be `Interface/AddOns/Pickpocket/`.

## Use

Set a key in **Key Bindings > Pickpocket > Pick every pocket in reach**, or put **`/pickpocket`** in a macro.

It finds mobs by their nameplates, so keep enemy nameplates on (your target and the mob under your mouse count without one).

## What it calls

ClassicAPI: `CastSpellByID` with a unit, `C_NamePlate.GetNamePlateGUIDs`, `C_Spell.IsSpellInRange`, `C_Spell.GetSpellCooldown`, `GetSpellInfo` by name, `IsStealthed`, GUIDs as unit tokens, `C_Timer`.

NamPower: the `SPELL_GO_SELF`, `SPELL_FAILED_SELF` and `UNIT_DIED` events.

The client: `LootSlot`, `GetNumLootItems` and the loot events.

Nothing runs between presses but a note when a mob dies.
