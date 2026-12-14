# Time together

Open **Cats → Time together** before service. Pick anyone at this café, including a manager or a cat on paid rest. Tap their portrait to pet them, sit quietly, or offer a treat or toy. Each cat can pass on an offer. Everything is free, with no timers, care debt, resource use or effect on work. Repeating an activity is always fine.

Two different activities the cat accepts reveal a story in **Memories** and a talent. For instance, pet Ollie and sit quietly, then choose **Save a sunny seat** and invite Freddie. Both cats remember. Each talent can also be shared with just the player. The play button beside a memory recalls the original moment, even when friends now live at different cafés.

## Interfaces for integration

- The only UI entry is in `StaffPanel` in `ManagementPanels.swift`. Preserve the welcome book height and the preparation check when integrating management changes. `CatTimeView` uses the active team, saves through `GameStore.perform`, and keeps the selected cat, page and replay local to the view.
- `CatStaff.memories` is an optional Codable array. Old saves omit it. Keep this field when moving or editing staff. Existing transfers move the whole value, so no change to `Neighborhood`, migration or the save version is needed. Memory keys use stable activity raw values, friend ID and guest status. The first café day and reaction are kept once per action and once per direction for each pair. No daily log growth.
- `GameState.spendTime(with:doing:inviting:)` returns a moment or nil for invalid visits. It requires preparation, a local host, and a different local guest for shared talents. Only the host needs to have unlocked the talent. `CatStaff.friendIDs` is derived from both kinds of shared memory. Replaying a memory reads the neighbourhood roster to show current coats and accessories and never runs the action again.
- Calendar can read `CatStaff.birthday?.month` and `.day` (Gregorian, one-based). The eight fictional dates in `CatStaff.profile` are keyed by identity. No date is assumed for extra legacy cats. Party planning and date matching stay with Calendar.
- `CatTimeArt` draws illustrated scenes with the existing `PixelPainter`. A sunny spring window is part of the illustration. No room furniture, weather, service movement or job progression changes. Reduce Motion and inactive scenes show a static frame.
- XcodeGen discovers the new files with `./setup.sh`. The unit suites are `CatBondTests` and `CatFriendshipTests`. The two `CatBondJourneyTests` use the existing separate UI test save.
