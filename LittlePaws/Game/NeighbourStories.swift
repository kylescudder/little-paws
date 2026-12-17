import Foundation

enum StoryChoice: String, Codable, Sendable { case first, second }

enum FavouriteSeat: String, Sendable {
    case backLeft = "Back left", backRight = "Back right", frontLeft = "Front left", frontRight = "Front right"
}

struct StoryPath: Sendable {
    let answer: String
    let seat: FavouriteSeat
    let progress: String
    let ending: String
    let gift: String
    let habit: String
}

struct NeighbourStory: Sendable {
    let portrait: String
    let seat: FavouriteSeat
    let meeting: String
    let question: String
    let first: StoryPath
    let second: StoryPath

    func path(_ choice: StoryChoice) -> StoryPath { choice == .first ? first : second }
}

extension Neighbour {
    var story: NeighbourStory {
        switch self {
        case .hazel:
            .init(portrait: "Squirrel · mapmaker", seat: .backLeft,
                  meeting: "Hazel draws our door on a napkin. Every street on her map ends in a little blank square.",
                  question: "“I’ve drawn all the streets. What would help someone find their way home?”",
                  first: .init(answer: "Mark the lights", seat: .backRight,
                               progress: "Hazel dots the map with gold ink wherever a lamp stays lit.",
                               ending: "A night nurse follows a trail of gold dots to our door. Hazel gives us the first lamp on the map.",
                               gift: "table-lamp", habit: "Traces the lamplight route"),
                  second: .init(answer: "Pin up notes", seat: .frontLeft,
                                progress: "Hazel brings drawing pins and a stack of cards. The first one reads “Found, one red mitten.”",
                                ending: "Two lost mittens find their way back to the same kitten. Hazel leaves us the street’s first message board.",
                                gift: "noticeboard", habit: "Sorts the street’s notes"))
        case .pippin:
            .init(portrait: "Hedgehog · bookbinder", seat: .backRight,
                  meeting: "Pippin carries a book tied up with string. A flood washed all the words off the last page.",
                  question: "“Grandad read this to me. I only remember the sound of the sea. How should it end?”",
                  first: .init(answer: "Sail on", seat: .backLeft,
                               progress: "Pippin folds the blank page into a tiny boat and writes a line along its keel.",
                               ending: "The book opens into a whole paper sea. Pippin builds a shelf for stories that won’t stay flat.",
                               gift: "bookshelf", habit: "Folds little paper boats"),
                  second: .init(answer: "Come ashore", seat: .frontLeft,
                                progress: "Pippin asks the harbour cats what they hear when a ship comes in.",
                                ending: "The last line is a chorus of bells. Pippin frames the page with every harbour cat’s pawprint.",
                                gift: "framed-print", habit: "Reads the last page aloud"))
        case .tansy:
            .init(portrait: "Mouse · seed keeper", seat: .frontRight,
                  meeting: "Tansy tips three seeds into a teaspoon. The label says only “For the first warm morning.”",
                  question: "“These are the last seeds from Mum’s garden. Where shall I plant them?”",
                  first: .init(answer: "In window pots", seat: .backRight,
                               progress: "Each morning Tansy turns three pots a quarter turn towards the light.",
                               ending: "The first bloom smells of oranges. Tansy brings its smallest seedling for our own sill.",
                               gift: "plant-small", habit: "Trades seedlings in teacups"),
                  second: .init(answer: "Along the lane", seat: .frontLeft,
                                progress: "Tansy ties strips of cloth to sticks so no one steps on the shoots.",
                                ending: "A ribbon of orange flowers winds down the lane. Tansy stitches the marker flags into bunting.",
                                gift: "bunting", habit: "Counts bees by the door"))
        case .basil:
            .init(portrait: "Badger · retired conductor", seat: .backRight,
                  meeting: "Basil still checks his watch before every sip of tea. His last train ran six months ago.",
                  question: "“I miss calling out the stops. What could I announce instead?”",
                  first: .init(answer: "Tea time", seat: .frontLeft,
                               progress: "Basil rehearses his call into an empty teapot. The lid rattles in reply.",
                               ending: "At the first “All aboard for tea!” every table raises a cup. Basil donates the station clock.",
                               gift: "wall-clock", habit: "Calls tea time for everyone"),
                  second: .init(answer: "Local walks", seat: .frontRight,
                                progress: "Basil times the walk to the pond, allowing ten minutes to look at ducks.",
                                ending: "The first walking party arrives exactly on time. Basil leaves a board for tomorrow’s departures.",
                                gift: "noticeboard", habit: "Plans slow walks over tea"))
        case .fern:
            .init(portrait: "Rabbit · shy illustrator", seat: .frontLeft,
                  meeting: "Fern whispers an order behind a sketchpad. A pair of charcoal ears peep over the top.",
                  question: "“I’d like somebody to see my pictures. Could we start small?”",
                  first: .init(answer: "Draw bookmarks", seat: .backLeft,
                               progress: "Fern slips a drawing of a sleeping cat into a borrowed book.",
                               ending: "The book comes back with a thank-you sketch. Fern gives us a cubby for exchanging drawings.",
                               gift: "cubby", habit: "Hides sketches in books"),
                  second: .init(answer: "Try one portrait", seat: .backRight,
                                progress: "Fern asks the quietest cat to sit for exactly one bun.",
                                ending: "Fern signs the portrait in big looping letters and hands us the frame. “Next sitter, please!”",
                                gift: "framed-print", habit: "Sketches a new face"))
        case .sable:
            .init(portrait: "Fox · mystery novelist", seat: .backRight,
                  meeting: "Sable strikes out a whole chapter. Her detective has lost the only clue in a very tidy room.",
                  question: "“Where would you hide a clue in a café?”",
                  first: .init(answer: "Under the rug", seat: .frontLeft,
                               progress: "Sable measures the length of a pawprint with the edge of a postcard.",
                               ending: "A dusty footprint solves the case. The dedication reads “For my accomplice” and the parcel holds the rug.",
                               gift: "rug", habit: "Studies passing pawprints"),
                  second: .init(answer: "In the clock", seat: .frontRight,
                                progress: "Sable writes down the time of every tick, then circles a missing minute.",
                                ending: "The thief stole a minute to save a friend. Sable leaves the clock from the book launch.",
                                gift: "wall-clock", habit: "Times the next mystery"))
        case .otters:
            .init(portrait: "Otters · sweethearts", seat: .backRight,
                  meeting: "Dot orders one slice and two forks. Fig always saves the point of the slice for Dot.",
                  question: "“We met here ten summers ago. How should we celebrate?”",
                  first: .init(answer: "Dance together", seat: .frontLeft,
                               progress: "Dot taps a waltz on a plate while Fig counts softly to three.",
                               ending: "They dance until the last crumb falls. The round rug they practised on is ours to keep.",
                               gift: "round-rug", habit: "Share cake and a waltz"),
                  second: .init(answer: "Invite friends", seat: .frontRight,
                                progress: "Fig writes invitations on the backs of old ferry tickets.",
                                ending: "The whole ferry crew arrives with forks. Dot leaves the party flags for our next gathering.",
                                gift: "bunting", habit: "Set out extra forks"))
        case .lark:
            .init(portrait: "Finch · travelling fiddler", seat: .frontRight,
                  meeting: "Lark unpacks a fiddle. Each town gets one tune, but the last bar of ours is silent.",
                  question: "“What does this street sound like when you close your eyes?”",
                  first: .init(answer: "Rain on glass", seat: .backRight,
                               progress: "Lark plucks three bright notes for every drop that runs down the window.",
                               ending: "Our rain song earns an encore on a cloudless day. Lark leaves a little concert stool.",
                               gift: "stool", habit: "Plucks the rain song"),
                  second: .init(answer: "Paws on wood", seat: .frontLeft,
                                progress: "Lark taps a heel in time with the kitchen rush.",
                                ending: "Even the shyest paws keep time at the première. Lark brings a print of the sheet music.",
                                gift: "framed-print", habit: "Plays the kitchen reel"))
        }
    }
}
