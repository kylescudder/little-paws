# Menu progression and the recipe book

The menu grows from six recipes to thirty across six chapters: Coffee & cocoa, Teas, Pastries, Desserts, Lunch and Seasonal. New dishes range from an iced latte and berry scones to a garden quiche, cheese soufflé and a gingerbread cat. Five new ingredients (free-range eggs, mild cheese, fresh herbs, baking spices and orchard apples) join the six staples. New cafés still start with the six staples.

## Discovery

The original six keep their IDs, names, prices and level unlocks. On a default first day, five of the six are still unlocked by the next morning, and they still join the menu switched on.

From day 3, one new recipe page arrives each morning, in catalogue order, until day 26. Each page also needs café goodwill: 10 per day after day 2, or the original level threshold if that is higher. A quiet café discovers them more slowly. A café that catches up still gets one page a morning, so old saves never receive a flood of pages. New pages arrive switched off. The player's menu changes only when they choose. The journal records each page.

## Mastery

Every portion a café serves counts as practice for that recipe, including reader drinks and paired plates. Today's special counts double. At 15, 50 and 120 portions a recipe becomes Practised, Confident and Mastered (one to three stars). Each star adds a one-coin tip to every later order. The menu price itself never changes. Tips are included in revenue and shown on the evening report. Mastery belongs to each café's simulation, and saves keep it.

## Specials, signatures and pairings

- **Today's special.** Each morning from day 2, Ollie chalks up a special from the recipes the café has discovered. Recipes that are not yet mastered come first. In-season treats (blossom tart in spring, summer cooler, harvest pie in autumn, gingerbread cat in winter) are twice as likely. While it is on the menu, guests ask for it more often and its practice counts double. The Menu panel offers a one-tap Add if it is switched off. The choice is deterministic from the day, the discovered recipes and the season.
- **Signature dish.** Once a recipe is Practised, the player can make it the café's signature. Choosing or clearing it is free and only possible in preparation. Guests ask for the signature more often and each one brings an extra point of goodwill. A warm signature is the first drink readers try.
- **Pairings.** Every food pairs with a drink. There are eighteen named pairings, such as Morning paws (latte and bun) and Winter window (fireside latte and gingerbread). A pairing is learned once both recipes are Practised. After that, every other guest who orders one half also takes the other, if it is switched on, in stock and fairly priced. This uses real stock and earns its price, but it counts as one visit, not two.

## Menu panel

The Menu panel has two pages:

- **Today's menu** shows a count of discovered recipes, the special card and the signature. Chips filter the list to All, On the menu, or a chapter. A recipe switched off under On the menu stays visible until the filter changes. Each row has a pixel plate, mastery stars, and the existing name, price and toggle controls.
- **The recipe book** is a three-column illustrated grid for each chapter. It shows discovered plates in colour and undiscovered ones as pencil silhouettes. Tapping a plate opens its page with ingredients, price, its season, mastery progress, pairings, Add to menu and Make signature. The panel scrolls the page into view without animation.

Plates are drawn in code by `PixelPainter.dish` (`Components/DishArt.swift`) on a 20 × 18 grid. Service trays use the same art at half scale for the new dishes. The original six keep their hand-drawn tray art.

## Sourcing, managers and readers

- The pantry lists the six staples, plus any ingredient a discovered recipe needs or that is already stocked or on its way. Capacity stays at 140 portions.
- Managers already order only for enabled recipes, so a large catalogue does not crowd the pantry.
- Readers still try cocoa, latte and garden tea first, then any other discovered warm (mug) drink. Iced drinks are never a reader's order.

## Integration notes

- Save fields are all optional and additive. `GameState.recipeBook` holds practice, signature and the special with its day. `DayReport.tips` and `DayReport.pairings` are counts already included in revenue. Older saves decode with nil and play exactly as before until the next morning.
- `GameState.nextDay(season:)` takes an optional season, which `Neighborhood.nextDay(season:)` passes through. Without one, the special ignores seasons.
- Collections can read mastery through `GameState.mastery(of:)`, `GameState.practice(of:)` or `Neighborhood.recipeMastery`, which gives each recipe's best level across every café. Please don't write to `recipeBook` from outside the simulation.
- Events can feature a recipe through `GameState.todaysSpecial`. They should leave the selection rule to `chooseSpecial(season:)` and not add another weighting.
- `ServiceBatch.pastry` now uses `Recipe.isDrink` rather than a fixed list.
- Debug-only `-recipe-book-fixture` creates a tenth-morning café with practice, a special and full shelves for UI journeys.
