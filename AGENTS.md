# Project

Little Paws is a native, offline, landscape iOS café game. Read docs/game-design.md for the agreed scope.

# Shared conventions

Use the house iOS folder layout and XcodeGen. Do not introduce authentication, a backend or analytics into this offline game. No external dependencies are currently needed.

The shared release subset is in `Scripts/shared-ios-release.sha256`. Read `Scripts/SHARED_IOS_RELEASE.md` before changing it. Update common workflows/helpers identically across the house apps; keep Little Paws configuration in the release hooks. Full account/sync/backend manifests do not apply to this offline app.

# Common commands

Run `./setup.sh` to generate the project. Build/test the LittlePaws scheme (unit tests) and the LittlePawsUITests scheme (UI journeys, the E2E check) with `xcodebuild` on an available iOS simulator. Keep derived data and evidence under ignored `.artifacts/`.

# Backend

None. All gameplay and save data stay on the device.

# Push notifications

None. Time stops when the player leaves.

# Secrets and configuration

No credentials are needed for simulator builds. `setup.sh` copies the empty example xcconfig to the ignored local file. Release signing uses the `LittlePaws App Store` profile and CI-provided team/build number. README and docs/testflight.md list the Actions secrets. Never put signing material in logs or artifacts.

# Architecture

`GameState` is each café’s Codable deterministic simulation. `Neighborhood` owns the shared wallet/clock, expansion, unique staff allocation, manager policies, milestones and regular friendships. `GameStore` migrates version-1 café saves into version-2 neighbourhood saves, resumes service paused, and owns persistence and UI-observable state on the main actor. SwiftUI management panels mutate state; destructive economic operations use validated GameState methods. PixelPainter authors the art in code; CafeScene draws the actual player's furniture.

# Strict concurrency

Swift 6 with complete strict concurrency. GameStore is main-actor isolated; model values are Sendable.

# SDK drift

Minimum iOS 18. Test on the locally installed simulator runtime. No third-party SDKs.

# Folder casing

Use LittlePaws/App, Game, Components, Resources; LittlePawsTests and LittlePawsUITests.

# What not to commit

Generated Xcode projects, DerivedData, test results, local saves, screenshots, secrets, and signing material. Keep screenshot provenance in ignored task evidence.
