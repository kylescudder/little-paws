# Verification

The project has a deterministic XCTest suite for the simulation and local saves, plus permanent XCUITest journeys for the actual native interface.

## Simulation assertions

Opening prerequisites; complete-day ingredient/revenue/payroll accounting; phase boundaries and duplicate close protection; recovery funding; immediate and next-day supply delivery; pantry capacity including incoming stock; insufficient-funds rejection; expiry/compost; first-expiring-first-out consumption; quality goodwill; price-sensitive demand; paid rest; training limits/accounting; duplicate hiring; furniture ownership conservation; invalid placement/walkway/wall rejection; actions disallowed during service; recipe progression; event defaults; full state round-trip; catalogue breadth and unique identifiers; every piece offering several styles and colourways; every original catalogue piece, floor and wallpaper mapping to a real look; chosen looks surviving placement, storage and save round-trips; invalid looks falling back to the piece's own options; free restyling that keeps position and waits for preparation; idempotent legacy decor migration; themed expansion cafés; every look, floor and wall rendering without trapping; persisted service resumes paused; corrupted saves remain untouched.

## Real app journeys

- Rename the café, buy and place a lamp, terminate/relaunch, and apply a floor finish, and verify the name, placed decoration and selected floor restore. Retain screenshots at purchase, placement, floor change and restoration.
- DecorJourneyTests choose a wingback armchair in emerald before buying, place it with the dock's look picker, restyle the starting table to a cherry picnic bench without spending coins, apply gingham walls and a black-and-white checkerboard floor, then relaunch and confirm every look restores.
- DecorShowcaseTests photograph five debug-only furnished cafés (`-decor-room-<name>`: library, garden, bakery, modern, cabin) by summer day and rainy autumn evening, every catalogue category, every piece's detail page, and the full Floor and Walls tabs.
- Open service, pause, resume, run at 4× through an entire day, check the day report and advance to a second morning. Retain paused-service, report and next-morning screenshots.
- Order a batch of beans and assert the stock rises from 14 to 19, hire a cat and assert the team count rises from two to three. Retain stock and hiring screenshots.

UI fixtures have a separate debug-only save. Unit tests use unique temporary files and remove only their own test data. XCTest screenshots are kept in the xcresult bundle. Task-specific logs, extracted media, provenance and exact run results belong in ignored `.artifacts/little-paws/`.

## Release gaps

Simulator evidence does not establish physical-device performance, iPad layout, VoiceOver usability, long-term economic balance or App Store readiness. These need further testing before release. The Canvas offers a scene description, but placing furniture currently requires a visual tap; a nonvisual placement interface remains accessibility work.

## Neighbourhood and manager coverage

Domain coverage includes unlock/funds rejection, fresh stock when expanding later in the game, distinct café themes and independent state, shared funds, unique employees, identity-preserving transfers, training/promotion requirements, fair manager pay, cumulative budget enforcement, stock capacity and pending deliveries, premium/local bridge orders, favourite jobs, paid rest including manager cover, simultaneous off-screen service, closed-store paid rest, delegation switches, opening failure isolation, synchronized day reports, one-time milestones, friendships and art gifts, whole-world saves and legacy-save migration.

Actual app journeys open both additional cafés, train and promote a manager in each, visit the independently rendered rooms, run the checklist, observe managed cafés serving simultaneously, switch locations during service, relaunch into a paused neighbourhood, review all cafés at closing, and run next-morning automatic restocking. A separate UI journey exercises the locked expansion error and verifies funds remain unchanged.

## Overlay interface coverage

The permanent CafeOverlayTests journey asserts the café occupies the full window, stays the same size behind management panels, and overlaps the panel bounds. It opens menu/team/pantry by tapping actual scene objects, pans, pinches and resets the camera, retaining screenshots. The existing decorating journey now verifies selecting furniture closes the catalogue, places directly on the unobstructed scene, and restores the room/floor after relaunch.

## Neighbourhood calendar coverage

CelebrationTests cover season, saved-rain and café-day scheduling without moving the clock or weather; weekly roll-forward; every theme having stories, colours and real keepsake furniture; a Christmas special making exactly one normal sale from stock alongside the regular's visit, keeping the player's recipe name and room; quiet-day catch-up in an unopened second café; free planning and cancelling; one plan at a time; morning notices; replays rotating stories without a second keepsake; separate albums per café; and plans and albums surviving a save, with older saves loading without them.

CalendarJourneyTests plan a winter Christmas special with garlands, open, terminate, relaunch in spring into paused service, watch the guests arrive at 4×, read the keepsake story on the evening report, and replay and cancel it from the album the next morning, with screenshots at each step.

## Sound coverage

SoundTests check that the mix persists apart from café saves, that damaged preferences fall back to defaults, and that ambience follows the weather, guests, closing, evening and pause. They check that a closed second café stays quiet, that the fireplace crackles, and that the pianist's arrival rings the bell and brings the tune forward. Other tests cover the player's levels, other audio and VoiceOver ducking. Cues follow the service clock, with nothing played on a relaunch jump, a café switch or a pause. Spacing and overlap caps are tested. Every clip must decode with headroom and an audible signal, and loop seams must not click. Finally, an offline render of the busiest scene checks headroom and the balance between music and room.

SoundJourneyTests checks the three sliders' defaults in the real app and lists rain and music in a rainy room. It turns the music off without touching the ambience, softens the effects and watches chatter start once guests are served. It confirms that effects actually start playing and that pausing stills the voices but keeps the rain. Finally, it relaunches and checks the levels are restored, with screenshots at each step.

Automated checks confirm that players start and that levels are measured, but no automated test can judge how the sound feels. The listening check is a rendered tour of the default mix, `.artifacts/sound/preview/little-paws-soundscape-tour.m4a`, produced by an ignored script. The silent switch, Bluetooth routes, phone calls and physical speakers need a listening pass on a device.
