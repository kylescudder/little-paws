/// Requests, map captions, visits, postcards and visitors share the place IDs.
/// New places add a `VillagePlace` case, a story here and a map drawing in VillageArt.
struct VillageStory: Sendable {
    let request: String
    let restoredNote: String
    let headline: String
    let action: String
    /// Rotating scenes for repeat visits. The first is the opening day.
    let moments: [String]
    let postcard: String
    let visitor: String
    let visitorTitle: String
    let visitorHint: String
    let colour: String
    /// Café days between the postcard and the visitor's arrival.
    let journey: Int
    let letter: String
    /// Furniture ID given once when the visitor is met.
    let gift: String
}

extension VillagePlace {
    var story: VillageStory {
        switch self {
        case .library:
            .init(request: "A leaky roof sent the books into biscuit tins. Help mend the tiles and open the reading room again.",
                  restoredNote: "New tiles, dry shelves and a lamp in every window.",
                  headline: "Books out of tins, back on shelves",
                  action: "Read the first page",
                  moments: [
                    "The librarian unlocks the door with a very old key. Someone has already left a bookmark in every chair.",
                    "Story hour. A kitten reads aloud to a row of patient ducks.",
                    "Rain on the new roof. Not a single drip, and three readers fell asleep.",
                    "The returns trolley squeaks past, full of cookbooks with flour on the pages."
                  ],
                  postcard: "“Once there was a street so quiet you could hear the bread rise.” Someone has pencilled in a tiny paw to mark our page.",
                  visitor: "Inky", visitorTitle: "Inky, travelling writer",
                  visitorHint: "A writer with ink on one paw is reading by the window.",
                  colour: "817690", journey: 2,
                  letter: "I wrote that first line on the last bus out of town. Today I found a dozen new endings tucked in the back cover. May I borrow yours?\n\nInky, travelling writer",
                  gift: "bookshelf")
        case .garden:
            .init(request: "The seed swap has outgrown the café windowsill. A few raised beds would give every paw a patch of earth.",
                  restoredNote: "Raised beds, a water butt and a gate that finally closes.",
                  headline: "The first sweet peas climb the fence",
                  action: "Sow sweet peas",
                  moments: [
                    "Everyone gets a trowel and a patch. The sweet peas go in along the fence.",
                    "The courgettes have gone wild. A sign reads: please take two.",
                    "A hedgehog has moved into the compost. Nobody minds.",
                    "Seed-swap Saturday. The envelopes are labelled in eleven different handwritings."
                  ],
                  postcard: "One seed for us, one for the bees. We tie the shoots to old teaspoons. Even the smallest patch smells like honey.",
                  visitor: "Sorrel", visitorTitle: "Sorrel, seed collector",
                  visitorHint: "Someone with a satchel of seed packets is admiring the beds.",
                  colour: "DB8F57", journey: 3,
                  letter: "I followed a bee from the station and found your garden. I’ve left a packet of giant sunflower seeds under the blue pot. Mind your whiskers!\n\nSorrel, seed collector",
                  gift: "plant-large")
        case .park:
            .init(request: "The pond path ends in a puddle. A footbridge and a new bench would bring the Sunday picnics back.",
                  restoredNote: "A footbridge over the pond and a bench under the willow.",
                  headline: "Picnic blankets return to Willow Park",
                  action: "Cross the bridge",
                  moments: [
                    "The ribbon is cut with garden scissors. Everyone crosses the bridge twice to be sure.",
                    "A kite contest. The winning kite is shaped like a fish and refuses to come down.",
                    "Seven ducklings in a row under the bridge, then one more, hurrying.",
                    "Someone has carved a tiny heart into the bench. It says “C + the willow”."
                  ],
                  postcard: "From the middle of the bridge we count seven ducklings. Then a yellow leaf turns over. Eight!",
                  visitor: "Pip", visitorTitle: "Pip, watercolour artist",
                  visitorHint: "An artist with an easel is painting the pond.",
                  colour: "6E9A8A", journey: 4,
                  letter: "Your bridge is the first place I’ve managed to paint the whole family without getting my tail wet. Look for the little one asleep on the bank.\n\nPip, watercolour artist",
                  gift: "framed-print")
        case .square:
            .init(request: "The market bell has lost its voice. Let’s rehang it, string up the lanterns and invite the stallholders home.",
                  restoredNote: "The bell rings again, and lanterns hang between the rooftops.",
                  headline: "Market bell rings across the rooftops",
                  action: "Ring the market bell",
                  moments: [
                    "The bell sounds twice. Out come the booksellers, the flower carts and a brass band on a bicycle.",
                    "Market morning. The cheese stall and the jam stall are having a polite rivalry.",
                    "Lanterns at dusk. Somebody starts a dance and everybody pretends not to join in, then joins in.",
                    "The fountain is running. Pennies glint at the bottom, each one a small wish."
                  ],
                  postcard: "The bell sounds twice. Out come the booksellers, the flower carts and a little brass band playing from the back of a bicycle.",
                  visitor: "Cadence", visitorTitle: "Cadence, bandleader",
                  visitorHint: "A bandleader is tuning a trumpet by the fountain.",
                  colour: "9F725A", journey: 5,
                  letter: "I heard the bell all the way down by the river. We used to practise there. Tonight we’ll play in the square, and anyone can join in.\n\nCadence, bandleader",
                  gift: "wall-clock")
        }
    }
}

/// Thank-you cards for the original one-time milestones. The coins still arrive with
/// the milestone; the card is only a collectible copy in the post.
struct VillageThanks: Sendable {
    let milestone: String
    let title: String
    let body: String
    static let all: [VillageThanks] = [
        .init(milestone: "first-week", title: "A week of welcomes",
              body: "Thank you for a whole week of warm cups and kind words. We clubbed together for something towards your next idea. With love from your neighbours."),
        .init(milestone: "three-cafes", title: "Three places to belong",
              body: "Three cafés, three doors that are always open. The whole street is celebrating. Please accept a little something from all of us."),
        .init(milestone: "trusted-team", title: "Helping paws everywhere",
              body: "Every café has a trusted manager now. We’re told the notebooks are very small and very tidy. Thank you for looking after us all.")
    ]
}
