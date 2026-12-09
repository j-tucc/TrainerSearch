# TrainerSearch

A tiny World of Warcraft addon for the **WoW: Forever** client (`## Interface: 16001`). It adds a search box to the trainer window, so you can find a skill without scrolling through every rank.

## Using it

The box sits above the skill list, left of the Filter button, at class and pet trainers. At profession trainers the rank bar uses that spot, so the box sits in the bottom bar instead, between your money and the Train button.

Type, and every skill that doesn't match is dimmed, so the matches stand out. Nothing is hidden, reordered or selected for you.

- **What it matches:** a skill's name, its rank text (such as "Rank 4") and its category. Case doesn't matter.
- **Several words** must all match, in any order. `frost 4` finds *Frostbolt (Rank 4)*.
- **Categories:** a category header stays bright if any skill in it matches, even when it's collapsed.
- **No matches:** the search text turns red.
- **Blizzard's filters** (Available, Unavailable, Used) still apply as usual.
- The search clears when you close the trainer. The box never grabs the keyboard by itself, so you can still walk away from the trainer.

## How it works

The list is Blizzard's own (`Blizzard_TrainerUI`). TrainerSearch post-hooks the functions that set up each row (`ClassTrainerFrame_InitServiceButton`, `ClassTrainerFrame_InitCategoryButton`) and changes only the row's transparency. TrainerSearch saves nothing.

### Why it dims instead of filtering

On WoW: Forever, buying a trainer skill only works from Blizzard's own, untainted code. If an addon changes the trainer's list, its selection or its scroll position, or makes Blizzard's trainer code run on its behalf, the Train button stops working: the click is blocked with `ADDON_ACTION_FORBIDDEN` and nothing is learned. Version 0.1 removed rows from the list and resized it, and broke training that way. So TrainerSearch now only reads trainer data and sets the transparency of rows, which doesn't run any Lua code.

## Install

Link or copy this folder into `World of Warcraft\_forever_\Interface\AddOns\TrainerSearch`, then `/reload`.

## License

MIT. See [LICENSE](LICENSE).
