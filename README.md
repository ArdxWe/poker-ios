# Poker Club for iOS

Native SwiftUI app for the [Poker Club](https://ardxwe-table.netlify.app/) chip ledger. It records who bought in, how many chips they left with, and how that ranks over time. Club data stays on the existing website API. The same six-digit password opens a club on the phone and in the browser.

This is a scorekeeper for a private game among friends. It does not take payments, rake, or cash-out, and it does not match strangers.

## App Store, including the United States

A developer account from any region can turn on the United States in App Store Connect. A US company is not required.

List it as a private chip ledger. Real-money poker and casino apps are a different category and need gambling licenses. The age-rating questionnaire may land on 17+ because the app talks about poker.

Submitting needs an Apple Developer Program membership. Bundle identifier: `app.felt.pokerclub`.

## Develop

Open `ios/PokerClub.xcodeproj` in Xcode and run the PokerClub scheme on an iOS simulator.

From the command line:

```bash
xcodebuild -project ios/PokerClub.xcodeproj -scheme PokerClub -destination 'platform=iOS Simulator,name=iPhone 16' test
```

The app talks to `https://ardxwe-table.netlify.app/api/club`.
