# TrainerSearch

A tiny World of Warcraft addon for the **WoW: Forever** client (`## Interface: 16001`). It adds a search box to the trainer window, so you can find a skill without scrolling through every rank.

## Using it

The box sits at the top of the trainer's skill list, at class, profession and pet trainers alike. Type and the list narrows as you go.

- **What it matches:** a skill's name, its rank text (such as "Rank 4") and its category. Case doesn't matter.
- **Several words** must all match, in any order. `frost 4` finds *Frostbolt (Rank 4)*.
- **Categories:** a category with no matches is hidden. A collapsed category that has matches opens, so they don't stay hidden.
- **Selection:** if the skill you had selected is filtered out, the first match you can train is selected instead. The Train button never acts on a hidden skill.
- **Rank-up button:** the Journeyman/Expert button above a profession list is never filtered.
- **Blizzard's filters** (Available, Unavailable, Used) still apply on top of the search.
- The search clears when you close the trainer. The box never grabs the keyboard by itself, so you can still walk away from the trainer.

## How it works

The list is Blizzard's own (`Blizzard_TrainerUI`). TrainerSearch hooks `ClassTrainerFrame_Update`, which rebuilds the list on every trainer update, and removes the skills that don't match from the list it just built. To make room for the box, the list moves down 24 pixels, so it shows about half a row less than before. TrainerSearch saves nothing.

## Install

Link or copy this folder into `World of Warcraft\_forever_\Interface\AddOns\TrainerSearch`, then `/reload`.

## License

MIT. See [LICENSE](LICENSE).
