This is a native SwiftUI iOS app. The Xcode project is `ios/PokerClub.xcodeproj`, scheme `PokerClub`, bundle identifier `app.felt.pokerclub`.

Build and test on a Mac with Xcode:

```bash
xcodebuild -project ios/PokerClub.xcodeproj -scheme PokerClub -destination 'platform=iOS Simulator,name=iPhone 16' test
```

The club API is `https://ardxwe-table.netlify.app/api/club`. Do not create throwaway clubs on that API during routine checks. A read-only join with password `000000` should report that no club exists.
