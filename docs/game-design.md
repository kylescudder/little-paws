# Agreed game design

Little Paws is a landscape iOS management-first café game in an animal world. Warm slightly top-down pixel art, expressive cat staff, no direct cooking minigames. Single-player and offline; no ads, timers, paid currency or accounts. A premium commercial release may follow.

## Daily loop

Prepare without time pressure: choose recipes/prices, order ingredients, arrange a team and decorate. Open for a five-minute service day with pause and speed controls. Cats serve autonomously. Review visits, earnings, payroll, upkeep, supply and furniture/training spending. Start the next day. Closing the app freezes the game; resume is explicit after relaunch.

## Care and economy

Wages use fair pay bands, with all staff paid during rest. Cats have personalities, favourite jobs, skills, energy, morale and accessories. Training and generous pay support care. Stock has individual ingredients, batch expiry, quality, storage limits, and immediate co-op versus next-day artisan supplies. Higher prices reduce demand; premium ingredients build more goodwill. Failure is recoverable through neighbourhood support, never permanent bankruptcy or losing a beloved cat.

## Creative identity

Customisation is central to the game: 47 pieces across nine categories, six floors, four wall finishes, coloured signs and names for the café and recipes. Train boards, brown paper, chalkboards and letter boards are all represented. Purchased furniture remains owned when stored; finishes and rearrangement are free. There is no aesthetic score or best style. Tables affect seating; energy and skill affect throughput. Clear reserved aisles prevent blocked paths.

## Progression

The welcome book contains eight photo-inspired friends, in this order: Ollie (charcoal black), Freddie (fluffy white), Eddie (ginger tabby), Echo (tuxedo), Snips (tortoiseshell), Duffy (golden brown tabby), Charlie (fluffy black and white), and Sal (tabby and white). Ollie and Freddie help from the first morning. The others join at 12, 24, 40, 55, 70 and 90 neighbourhood goodwill respectively, after the earlier friends have been welcomed. No hiring fee: growing a kind neighbourhood brings new friends. Their coats appear consistently in portraits and in the room; accessories remain customisable.

Opening another café welcomes up to two eligible friends in that same order. It never skips goodwill requirements; if everyone eligible is already employed, move a friend through Places to staff the new café. A café holds six staff, while the neighbourhood shares the full roster. Existing saves map the original first eight staff to this family, preserving care, training, pay, accessories, café assignments and manager references. Any additional friends already employed in older saves stay with their teams; they are no longer in the recruitment book. Player-written recipe names and journal history stay intact.

Goodwill unlocks recipes, with gentle kindness events and journal entries. All three cafés are included: the original café, a walnut-and-books reading café, and a sage garden tearoom. Additional locations unlock through neighbourhood goodwill and game coins. Each café has its own menu, décor, pantry, regular customer, and team. One purse and one clock keep the whole neighbourhood coherent. Managers can order within daily budgets, count incoming deliveries, arrange paid rest, assign favourite jobs, and open their cafés while the player visits elsewhere. Policies can be individually disabled for manual planning. No background earnings.

Named regulars become familiar over repeated service days and gift framed art after three visits. One-time rewards mark a week of play, three cafés, and a trusted manager in each. Play remains open-ended after the milestones.

## Implementation details

Furniture is placed one piece per grid cell; store and place to move it. Art and boards go on the back wall. The game uses deterministic arrivals and authored path animation rather than a full navigation simulation. Pay bands, favourite jobs, energy and training affect care/service; there are no staff departures. Staff can move between locations with their skills and accessories intact. Every cat is unique across the neighbourhood. Cat managers receive comfort pay and can rest while another cat covers service. Offline saves migrate from the original single-café format. Store distribution, audio polish, and broader accessibility/device testing remain release preparation.

## Café-first interface

The café fills the display behind compact parchment HUD plaques and a floating tool dock. Management panels overlay the room without resizing it. The counter and menu boards open the menu; cats open the team panel; supply jars open the pantry. Background taps dismiss panels. The room can be panned and pinched, with a reset-view control. Selecting or storing furniture tucks the catalogue away and brings up a compact placement toolbar so the player can work directly on the floor. Camera position is temporary UI state, independent of saved café progress.
