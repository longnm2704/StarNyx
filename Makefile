# StarNyx project commands. Flutter is pinned by .fvmrc, so everything goes
# through fvm. Run `make` (or `make help`) for the list.

FLUTTER := fvm flutter
DART    := fvm dart

.DEFAULT_GOAL := help
.PHONY: help setup get gen gen-watch run run-release run-profile install devices \
	run-seed analyze format format-check test test-file check splash icons brand \
	build-apk build-appbundle build-ios clean doctor outdated

help: ## List the commands
	@grep -hE '^[a-zA-Z0-9_-]+:.*## ' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*## "}; {printf "  \033[36m%-16s\033[0m %s\n", $$1, $$2}'

# --- Setup -------------------------------------------------------------------

setup: ## Install the pinned Flutter, fetch packages, generate code
	fvm install
	$(MAKE) get gen

get: ## flutter pub get
	$(FLUTTER) pub get

gen: ## Generate drift code (*.g.dart are gitignored; needed after clone or new worktree)
	$(DART) run build_runner build --delete-conflicting-outputs

gen-watch: ## Regenerate drift code on change
	$(DART) run build_runner watch --delete-conflicting-outputs

# --- Run ---------------------------------------------------------------------

devices: ## List connected devices
	$(FLUTTER) devices

run: ## Debug run (pick a device when asked)
	$(FLUTTER) run

run-release: ## Release run on a real device (pick one when asked)
	$(FLUTTER) run --release

run-seed: ## Release run with the Settings "seed demo data" test button
	$(FLUTTER) run --release --dart-define=SEED_BUTTON=true

run-profile: ## Profile run (performance checks)
	$(FLUTTER) run --profile

install: ## Install the last release build
	$(FLUTTER) install --release

# --- Quality -----------------------------------------------------------------

analyze: ## flutter analyze
	$(FLUTTER) analyze

format: ## dart format lib and test
	$(DART) format lib test

format-check: ## Fail if lib or test are not formatted
	$(DART) format --output=none --set-exit-if-changed lib test

test: ## Run all tests
	$(FLUTTER) test

test-file: ## Run one test file: make test-file FILE=test/path_test.dart
	$(FLUTTER) test $(FILE)

check: format-check analyze test ## Format check + analyze + tests (before a commit)

# --- Assets ------------------------------------------------------------------

brand: ## Re-export the brand PNGs from assets/brand/*.svg (needs `brew install librsvg`)
	cd assets/brand && \
	rsvg-convert -w 1024 -h 1024 starnyx_wheel.svg -o icon_1024.png && \
	rsvg-convert -w 1024 -h 1024 icon_background.svg -o icon_background_1024.png && \
	rsvg-convert -w 1024 -h 1024 icon_foreground.svg -o icon_foreground_1024.png && \
	rsvg-convert -w 1024 -h 1024 starnyx_mark_mono.svg -o icon_monochrome_1024.png && \
	rsvg-convert -w 1040 -h 1040 splash_wheel.svg -o splash_wheel.png && \
	rsvg-convert -w 1152 -h 1152 splash_android12.svg -o splash_android12.png && \
	rsvg-convert -w 180 -h 180 starnyx_wheel.svg -o preview/icon_180.png && \
	rsvg-convert -w 60 -h 60 starnyx_wheel.svg -o preview/icon_60.png && \
	rsvg-convert -w 40 -h 40 starnyx_wheel.svg -o preview/icon_40.png

icons: ## Regenerate launcher icons (flutter_launcher_icons.yaml)
	$(DART) run flutter_launcher_icons

# The tool rewrites the storyboard background to white; put the night colour
# back (see flutter_native_splash.yaml header).
splash: ## Regenerate the native splash and restore the iOS storyboard colour
	$(DART) run flutter_native_splash:create
	sed -i '' -E 's|(<color key="backgroundColor") red="[0-9.]+" green="[0-9.]+" blue="[0-9.]+"|\1 red="0.027" green="0.039" blue="0.090"|' \
		ios/Runner/Base.lproj/LaunchScreen.storyboard

# --- Build -------------------------------------------------------------------

build-apk: ## Release APK
	$(FLUTTER) build apk --release

build-appbundle: ## Release Android App Bundle (Play Store)
	$(FLUTTER) build appbundle --release

build-ios: ## Release iOS build (archive / sign in Xcode)
	$(FLUTTER) build ios --release

# --- Maintenance -------------------------------------------------------------

clean: ## flutter clean, then fetch and generate again
	$(FLUTTER) clean
	$(MAKE) get gen

doctor: ## flutter doctor -v
	$(FLUTTER) doctor -v

outdated: ## List outdated packages
	$(FLUTTER) pub outdated
