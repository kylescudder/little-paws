# Little Paws

A warm pixel-art café management game for iPhone and iPad, played in landscape. Build a lovely little place, look after your cat team, and give the neighbourhood a reason to gather.

## Features

- Full-screen café with floating HUD and management panels; tap the counter, cats, or supply jars to manage them. Pan and pinch to look around.
- Calendar-driven seasonal gardens, saved one-to-three-day weather spells, rain, snow and intermittent breezes. Warm lamp light and detailed pixel materials; weather stays outside and decorations stay player-chosen.
- Prepare → open → review: five-minute service days, pause and 1×/2×/4× speeds.
- Six recipes, custom names and prices, ingredient consumption, perishable stock, storage capacity, and two suppliers with different delivery times and quality.
- Eight photo-inspired cat friends: Ollie, Freddie, Eddie, Echo, Snips, Duffy, Charlie and Sal, welcomed in that order as goodwill grows. Distinct pixel coats, favourite roles, fair pay bands, paid rest, training, and accessories. No firing or wage squeezing.
- 24 furniture pieces across nine categories, each with its own styles and colourways (over a thousand looks), from neat or messy bookshelves to small and large potted plants with eight kinds of leaves. Free restyling, storing and rearranging; floors and walls chosen by pattern and colourway (40 floors, 68 wall finishes); custom café name and sign colours.
- Three independent cafés: your original café, The Reading Nook, and Clover Garden, with a shared purse and synchronized days.
- Cat managers with supply budgets, stock targets, supplier choices, favourite-job assignments, paid-rest scheduling and automatic opening while you visit elsewhere.
- Staff transfers that preserve skills, pay and accessories; no duplicate cats across locations.
- Named regulars with growing friendships and gifted wall art, neighbourhood milestones, daily reports, automatic service and a recovery fund.
- Atomic local saves. Service pauses in the background and after relaunch. No account, server, advertising, or paid currency.

## Stack

Swift 6, SwiftUI, Observation, Canvas, Foundation, XCTest, XcodeGen. Pixel art is authored in code and has no external asset or package dependencies.

## Repo layout

`LittlePaws/App/` owns the application and landscape layout; `LittlePaws/Game/` owns the simulation, catalogue, local saves, scene and management panels; `LittlePaws/Components/` owns drawing and visual primitives. `LittlePawsTests/` covers the simulation and persistence. `LittlePawsUITests/` exercises real app journeys. `docs/` records the agreed design.

## Getting started

Install full Xcode (iOS 18+ SDK) and XcodeGen (`brew install xcodegen`). Run `./setup.sh`, open the generated `LittlePaws.xcodeproj`, and select the LittlePaws scheme and an iPhone or iPad simulator.

## Development

```sh
./setup.sh
# Unit tests: simulation and persistence (seconds)
xcodebuild test -project LittlePaws.xcodeproj -scheme LittlePaws \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  -resultBundlePath .artifacts/TestResults.xcresult CODE_SIGNING_ALLOWED=NO
# E2E: UI journeys through the real app (about half an hour)
xcodebuild test -project LittlePaws.xcodeproj -scheme LittlePawsUITests \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  -resultBundlePath .artifacts/LittlePawsUITests.xcresult CODE_SIGNING_ALLOWED=NO
```

Substitute a simulator installed on your machine. The `LittlePaws` scheme runs the unit tests, like the main scheme in the other house apps; the `LittlePawsUITests` scheme runs the UI journeys, which are this app's end-to-end tests. UI tests attach screenshots to the result bundle and use an isolated debug-only save, preserving the player's café.

## Apple setup

The bundle identifier is `uk.co.kylescudder.littlepaws`. Simulator builds require no credentials. `./setup.sh` creates the ignored `Config/Secrets.xcconfig`; set `DEVELOPMENT_TEAM` there for local device signing. Release uses manual Apple Distribution signing with the **LittlePaws App Store** provisioning profile. The project supports landscape on iPhone and iPad, has no extensions and does not require network permissions.

Register that explicit bundle ID in Apple Developer and create the Little Paws iOS app record in App Store Connect. Create an App Store distribution profile with the exact name above and the distribution certificate used by CI. No push, app group, sign-in, or in-app purchase capabilities are required. Export compliance is declared in the app; it uses no non-exempt encryption.

## Releasing

The **iOS · Build** GitHub Action (check *Build and test for simulator*) generates the project, builds it and runs the unit tests on pull requests and main pushes with Xcode 27.

**End-to-end** (check *E2E tests*) runs the UI journeys on pull requests using Xcode 26.3. Each runner waits for an iPhone that Xcode lists for the UI scheme, preferring iPhone 17 Pro on iOS 26.2. The workflow splits the test classes into three shards that run one after another on fresh simulator runners, and passes only when every shard passes. Each shard builds once and starts a fresh XCTest runner for each class. Its `e2e-evidence-<shard>` artifact keeps per-class results, screenshots and logs for seven days. To reproduce a group locally after setup, run `Scripts/run-ui-journeys.sh <simulator-id> DecorShowcaseTests ManagerForecastJourneyTests` with a fresh `E2E_OUTPUT` directory for each run.

**iOS · TestFlight** uses Xcode 27. It runs the unit tests, validates signing, archives Release, checks the archived app, exports an IPA, uploads it and waits for Apple processing. It runs for app/release changes on `main` or a manual run on `main`. Retries use a fresh `<run>.<attempt>` build number. A manual `verify_delivery_id` run checks an existing upload without uploading again.

Configure these repository Actions secrets; the names match the house apps:

| Secret | Value |
|---|---|
| `APP_STORE_CONNECT_API_KEY_ID` | App Store Connect team API key ID |
| `APP_STORE_CONNECT_API_KEY_ISSUER_ID` | Team issuer UUID |
| `APP_STORE_CONNECT_API_KEY_P8` | Contents of the matching P8 private key |
| `APPLE_TEAM_ID` | Ten-character Apple Developer team ID |
| `IOS_DISTRIBUTION_CERTIFICATE_BASE64` | Base64-encoded Apple Distribution P12, including its private key |
| `IOS_DISTRIBUTION_CERTIFICATE_PASSWORD` | P12 export password |
| `IOS_KEYCHAIN_PASSWORD` | Password for the temporary CI keychain |
| `IOS_LITTLEPAWS_PROFILE_BASE64` | Base64-encoded **LittlePaws App Store** `.mobileprovision` |

The common Apple credentials can use the same values as the other apps. This app needs its own profile. No widget profile, backend variables, PostHog token or `IOS_SECRETS_XCCONFIG` is required. The shared workflow exposes optional hook inputs for apps that use those services; Little Paws never embeds them.

See [the release guide](docs/testflight.md) for setup, recovery and verification limits, and [the shared pipeline contract](Scripts/SHARED_IOS_RELEASE.md) for hooks and checks. Test results and delivery JSON are retained as Actions artifacts for seven days. Signing material is cleaned up and never uploaded as evidence.

The workflow code does not establish live delivery by itself: signing secrets, the App Store Connect record and a successful Apple-processed upload must be verified separately. Internal tester groups are configured in App Store Connect. External testing requires beta metadata/review. Accessibility/audio polish, physical-device testing and broader product testing remain product release work. No backend or marketing site is needed for this offline game.

## Shared code

The project uses the house source-folder layout, XcodeGen, strict concurrency and test module alias. The shared iOS build/release subset is checksum-verified by `Scripts/check-shared-ios-release.sh`; workflows differ from the other apps only in the target name. Release-specific app behavior lives in `Scripts/ci/prepare-release.sh`, `Scripts/ci/verify-release.sh`, `ExportOptions.plist` and `project.yml`. This offline game omits unused account, sync, push, subscription, backend, widget and site scaffolds. Its minimal local setup script is app-specific and does not claim to implement the full backend setup core.

## Development notes

Game rules are deterministic and live in `GameState` and `Neighborhood`, independent of UI. The neighbourhood owns one wallet and clock; locations retain independent rooms, stock, menus, teams and manager reports. Version-1 single-café saves migrate on load into the version-2 neighbourhood, retaining progress and resuming service paused. One coin is an integer game currency; no real payments occur. Stock uses first-expiring-first-out batches. Premium ingredients earn additional goodwill. Fair pay covers the whole team including resting cats. Floors, wall finishes and restyling are free. Furniture purchases enter your owned collection per piece; storing never deletes them, and each placed piece saves its own style and colourway. Saves from the original catalogue migrate on load. Aisles stay clear for service. `.artifacts/` is ignored and holds build logs, test results and simulator evidence.
