# RemoveTheBG for iPhone

iPhone app by IMC DIGITAL STUDIO. The same tool as removethebg.com: remove the background from product photos, then put the product on white, a colour or a gradient, in the size a marketplace wants.

- **Same server and credits as the website.** Cutouts come from `https://removethebg.com/api/cutout` (1 credit per photo). Credit codes (`RTBG-XXXX-XXXX`) work in the app and on the website. Codes are kept in the iPhone's keychain.
- **3 free photos per iPhone**, no email or phone (`/api/free-ios`). Locked by a keychain id, and by Apple DeviceCheck once its key is in Netlify.
- **Credit packs through Apple** (consumable in-app purchases). The server checks Apple's signature before it gives credits (`/api/apple-claim`). Credits bought in the app never expire (App Store rule 3.1.1). Razorpay is not used in the app.
- **Editor:** clear / white / colour / gradient background, soft shadow, Original / Square / 4:5 / Story / 16:9, product size, Erase and Restore brushes with Undo, PNG or JPG, several photos at once, save to Photos, share.
- **Presets:** Amazon, eBay, Etsy, Shopify, Instagram, Story, Clear PNG.

## In-app purchase ids (make these in App Store Connect, type Consumable)

| Product id | Credits | Price |
|---|---|---|
| com.imcdigitalstudio.removethebg.credits5 | 5 | $2.99 |
| com.imcdigitalstudio.removethebg.credits50 | 50 | $14.99 |
| com.imcdigitalstudio.removethebg.credits500 | 500 | $79.99 |
| com.imcdigitalstudio.removethebg.credits1000 | 1,000 | $129.99 |

Bundle id: `com.imcdigitalstudio.removethebg`.

## Build and test

- `flutter test` runs the checks. `flutter test --tags shots test/shots_test.dart` saves screen pictures to build/shots.
- Demo build (sample credits, no server): `--dart-define=DEMO=true`.
- `.github/workflows/ios-test.yml` builds and goes through every screen on an iPhone simulator on each push (results and pictures on branch `ios-test`).
- `.github/workflows/ios-release.yml` (run by hand) signs and sends a build to App Store Connect. It needs the secrets `ASC_KEY_ID`, `ASC_ISSUER_ID` and `ASC_KEY_P8` in this repo.

## Optional: DeviceCheck

In the Apple Developer site, make a key with DeviceCheck, then add to Netlify (project removethebgcom): `DEVICECHECK_KEY_ID`, `DEVICECHECK_TEAM_ID`, `DEVICECHECK_KEY_P8` (the .p8 text). Then the free photos stay used even if someone deletes the app and makes a new keychain.

Font: Inter Tight (SIL Open Font License, assets/fonts/OFL.txt). Sample photos: IMC DIGITAL STUDIO's own pictures.
