# Sidedoor

An iPhone app (iOS 17 or later) that opens Instagram and YouTube without Reels, Shorts, the Explore grid or sponsored posts. It opens on your Instagram messages.

## Get it on your iPhone from Windows

1. Put this folder in a private GitHub repository. The "Build iPhone app" action runs on every push, on a GitHub Mac.
2. When it finishes, open the run on GitHub, download **Sidedoor** under Artifacts and unzip it to get `Sidedoor.ipa`.
3. Install the `.ipa` with a sideloading tool such as Sideloadly or AltStore. It signs the app with your Apple ID, which you enter yourself. With a free Apple ID the app must be refreshed every 7 days.
4. If iOS asks, turn on Developer Mode (Settings > Privacy & Security) and trust your Apple ID (Settings > General > VPN & Device Management).

With a Mac: `brew install xcodegen`, `xcodegen generate`, open `Sidedoor.xcodeproj`, choose your team and press Run.

## Message alerts

Sidedoor can't send Instagram alerts. Keep the official Instagram app installed with only message notifications on. The Settings tab has the steps.

## Known limits

- The hiding rules depend on how each site is built. If something reappears, update `Resources/filter.js`.
- Sponsored and suggested Instagram posts are only recognised in English.
- Ads that play inside YouTube videos are not blocked.
- Google may refuse sign-in inside the app. YouTube works signed out.

## Test the rules

`node --test tests/filter.test.js`
