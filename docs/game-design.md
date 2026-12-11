# Agreed game design

Little Paws is a landscape iOS management-first café game in an animal world. Warm slightly top-down pixel art, expressive cat staff, no direct cooking minigames. Single-player and offline; no ads, timers, paid currency or accounts. A premium commercial release may follow.

## Daily loop

Prepare without time pressure: choose recipes/prices, order ingredients, arrange a team and decorate. Open for a five-minute service day with pause and speed controls. Cats serve autonomously. Review visits, earnings, payroll, upkeep, supply and furniture/training spending. Start the next day. Closing the app freezes the game; resume is explicit after relaunch.

## Care and economy

Wages use fair pay bands, with all staff paid during rest. Cats have personalities, favourite jobs, skills, energy, morale and accessories. Training and generous pay support care. Stock has individual ingredients, batch expiry, quality, storage limits, and immediate co-op versus next-day artisan supplies. Higher prices reduce demand; premium ingredients build more goodwill. Failure is recoverable through neighbourhood support, never permanent bankruptcy or losing a beloved cat.

## Creative identity

Customisation is central to the game. The player builds the café they want, then keeps changing it.

Every piece of furniture comes in styles and colourways that suit that particular thing. There are 24 pieces across nine categories, over a thousand looks in all. Bookshelves come very neat, neat, slightly messy, stacked and leaning, rainbow sorted, with trinkets, or leather-bound, in eight woods and eight painted finishes. Small and large potted plants share eight kinds of leaves (monstera, fern, olive, wildflowers, trailing ivy, cactus, snake plant, parlour palm) and nine pots, including a woven basket and speckled stoneware. Tables come in wood (bistro, farmhouse, picnic bench), stone (terrazzo, marble, mosaic) or under a cloth (plain linen, gingham, little flowers, lace edge, ticking stripe). Chairs include wooden chairs, stools, armchairs in ten fabrics, wicker and mushroom chairs. Lamps come as floor or side-table lamps with different shades. Wall art includes framed prints, gallery trios, bunting and clocks. There are bakery counters and pastry cases, rectangular and round rugs, and menu boards (train board, brown paper, chalkboard, letter board, doodled specials) and noticeboards.

Floors are a pattern and then a colourway: wood planks in seven woods, basketweave parquet, checkerboards in eight colour pairs, polished concrete, terrazzo, quarry tile and cosy carpet. Walls work the same way: twelve paints, pinstripes, wide stripes, polka dots, floral sprigs, gingham, harlequin, wood panelling, painted wainscot, exposed brick and subway tile. The catalogue shows real swatches drawn by the same painter as the room.

The player chooses a look before buying, can change it in the placement dock before tapping a tile, and can restyle any placed piece for free with Restyle a piece. Purchased furniture is owned per piece and remains owned when stored; a stored piece takes whatever look is chosen when it is placed again. Finishes, restyling and rearrangement are free. Coloured signs and names for the café and recipes complete the identity. There is no aesthetic score or best style. Tables affect seating; energy and skill affect throughput. Clear reserved aisles prevent blocked paths.

## Progression

The welcome book contains eight photo-inspired friends, in this order: Ollie (charcoal black), Freddie (fluffy white), Eddie (ginger tabby), Echo (tuxedo), Snips (tortoiseshell), Duffy (golden brown tabby), Charlie (fluffy black and white), and Sal (tabby and white). Ollie and Freddie help from the first morning. The others join at 12, 24, 40, 55, 70 and 90 neighbourhood goodwill respectively, after the earlier friends have been welcomed. No hiring fee: growing a kind neighbourhood brings new friends. Their coats appear consistently in portraits and in the room; accessories remain customisable.

Opening another café welcomes up to two eligible friends in that same order. It never skips goodwill requirements; if everyone eligible is already employed, move a friend through Places to staff the new café. A café holds six staff, while the neighbourhood shares the full roster. Existing saves map the original first eight staff to this family, preserving care, training, pay, accessories, café assignments and manager references. Any additional friends already employed in older saves stay with their teams; they are no longer in the recruitment book. Player-written recipe names and journal history stay intact.

Goodwill unlocks recipes, with gentle kindness events and journal entries. All three cafés are included: the original café, a walnut-and-books reading café, and a sage garden tearoom. Additional locations unlock through neighbourhood goodwill and game coins. Each café has its own menu, décor, pantry, regular customer, and team. One purse and one clock keep the whole neighbourhood coherent. Managers can order within daily budgets, count incoming deliveries, arrange paid rest, assign favourite jobs, and open their cafés while the player visits elsewhere. Policies can be individually disabled for manual planning. No background earnings.

Named regulars become familiar over repeated service days and gift framed art after three visits. One-time rewards mark a week of play, three cafés, and a trusted manager in each. Play remains open-ended after the milestones.

## Implementation details

Furniture is placed one piece per grid cell; store and place to move it. Art and boards go on the back wall. The game uses deterministic arrivals and authored path animation rather than a full navigation simulation. Pay bands, favourite jobs, energy and training affect care/service; there are no staff departures. Staff can move between locations with their skills and accessories intact. Every cat is unique across the neighbourhood. Cat managers receive comfort pay and can rest while another cat covers service. Offline saves migrate from the original single-café format. Store distribution, audio polish, and broader accessibility/device testing remain release preparation.

## Café-first interface

The café fills the display behind compact parchment HUD plaques and a floating tool dock. Management panels overlay the room without resizing it. The counter and menu boards open the menu; cats open the team panel; supply jars open the pantry. Background taps dismiss panels. The room can be panned and pinched, with a reset-view control. Selecting or storing furniture tucks the catalogue away and brings up a compact placement toolbar so the player can work directly on the floor. Camera position is temporary UI state, independent of saved café progress.

## Weather, seasons and materials

The outdoor world follows the phone's local calendar using northern-hemisphere seasons: March–May spring, June–August summer, September–November autumn, December–February winter. Spring has blossoms, summer brighter skies and green foliage, autumn fallen leaves, and winter snowy ground and tree caps. The garden is visible through deep wooden window frames and outside the building. Calendar scenery refreshes while the app is active and when it returns to the foreground; it never advances the café clock.

Clear, cloudy, rainy, snowy and breezy forecasts are shared across the neighbourhood. Each spell lasts one to three café days and is saved with its deterministic random state and remaining duration. Only a successful next-morning action consumes a day. Opening, visiting, pausing and relaunching do not reroll it; no background weather progression or network/location service is used. Seasonal probabilities favour summer sunshine, autumn rain/wind and winter snow. A winter snow spell becomes rain if the phone calendar moves to another season, retaining its remaining days. Weather is atmospheric and has no economic penalty.

Rain and snow are clipped to outdoor views. Periodic gusts move foliage and carry autumn leaves; quieter intervals separate gusts. Reduce Motion keeps scenery static. Service pause freezes the visual weather, while preparation has ambient movement without running the simulation. Cooler outdoor and evening tones contrast with warm material highlights. Placed lamps cast pixel-stepped pools of light inside the room; lamps in the catalogue or inventory do not light the café. Weather never adds decorations to the player's café.

Saves from the original 47-piece catalogue migrate on load: each original piece becomes the closest customisable piece and look, keeping its position, and stored counts move to the new piece. Old floor and wallpaper names map to their matching pattern and colourway. Wood grain, book spines and pages, wicker weave, velvet tufting, terrazzo chips, rug fibres, ceramic edges and plant highlights add material detail. Lamp and plant variants have distinct silhouettes; art and menu boards have more specific designs. These details appear consistently in catalogue portraits and the room, on the same pixel grid.

The interior palette centres on caramel oak, toasted cream, chestnut trim, baked-clay curtains and soft olive accents. Coloured finishes remain distinct and player-selected. The interface uses warm parchment and brown ink to sit comfortably over the scene.

## Lamplight and readers

The room is dim by default so light has somewhere to fall. A deep plum shade covers the interior: lighter on clear mornings, deeper on cloudy, rainy and snowy days, and deepest as the evening comes in, but never black. Daylight falls from each window as a stepped shaft onto the floor and fades with cloud and evening. Placed lamps cut stepped amber pools out of the shade, brightest at the shade and reaching the neighbouring tiles. Lamps in the catalogue or inventory do not light the café. The glass is excluded from indoor shade, so the weather outside stays cool and readable.

Velvet, Wicker and Mushroom chairs are comfy. A comfy chair on the floor with a placed lamp on its own or any neighbouring tile, including diagonals, is a reading nook. Each café welcomes up to three readers, filling nooks from the back row to the front and left to right. In the morning an open book waits on the seat. During service the readers arrive at staggered times and stay until close, reading with page turns, slow blinks and a steaming mug on a side table. They linger in the evening review. Reduce Motion and paused service keep them still.

Each reader orders a warm drink on arrival and one refill: cocoa, latte or garden tea, using the café's own menu, prices and stock like any other visit. If no warm drink is enabled, in stock and fairly priced, they keep reading and nothing counts as missed. Readers add visits, revenue and goodwill, and the journal and review note them. Nooks are derived from the saved furniture layout, so no save format change is needed. The catalogue marks comfy chairs and lamps and shows how many nooks the café has.
