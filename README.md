# Poker Club for iOS

Native iOS app for the [Poker Club](https://ardxwe-table.netlify.app/) chip ledger. It records who bought in, how many chips they left with, and how that ranks over time. Club data stays on the existing website API. The same six-digit password opens a club on the phone and in the browser.

This is a scorekeeper for a private game among friends. It does not take payments, rake, or cash-out, and it does not match strangers.

## App Store, including the United States

A developer account from any region can turn on the United States in App Store Connect. A US company is not required.

List it as a private chip ledger. Real-money poker and casino apps are a different category and need gambling licenses. The age-rating questionnaire may land on 17+ because the app talks about poker.

Submitting needs an Apple Developer Program membership. From this repo, after `eas login`:

```bash
npx eas-cli build --platform ios --profile production
npx eas-cli submit --platform ios
```

Bundle identifier: `app.felt.pokerclub`.

## Develop

```bash
npm install
npm test
npx expo start
```

Open the iOS simulator from the Expo CLI, or scan the QR code with Expo Go. The app talks to `https://ardxwe-table.netlify.app/api/club` unless `EXPO_PUBLIC_API_URL` is set.
