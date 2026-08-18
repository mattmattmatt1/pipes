# Play Console listing — Pipes (closed beta)

**Package:** `com.montesec.pipes`  
**Default language:** English (United States)  
**App name (30 chars):** Pipes  
**Short description (80):** Tap pipes. Find the path. Race the water. A dark, quiet puzzle for one thumb.

## Full description

Pipes is a one-thumb puzzle. Rotate tiles to connect the glowing source to the drain. Extra pieces are decoys — there is a real path, not “spin until something sticks.”

Tranquility is untimed. Race the Water gives you a head start, then water creeps along whatever you have connected. Finish during the countdown for a fast fill. Daily is one new board each day, with a streak if you show up.

• 60 hand-checked levels in five worlds  
• Tranquility and Race the Water on the same boards  
• Daily puzzle with a streak  
• Undo, hint, and reset  
• No account. Progress stays on the device.

This is a closed beta. Ads and optional purchases are not in this build.

## Categorization

- App category: Game  
- Game category: Puzzle  
- Tags: puzzle, pipes, logic, casual  
- Target age: Everyone (PEGI 3 / ESRB Everyone)

## Data safety (0.1.1 beta)

- No ads  
- No account  
- No location  
- Anonymous playtest diagnostics (level start/complete/fail, moves, time, mode, hint). Opt-out in Settings.  
- Not sold. Not used for ads.  
- Save data is local (`user://`). Events also stay on-device as `playtest.jsonl` until a remote endpoint is configured.

A privacy policy URL is still a good idea before open testing. Closed testing can start without ads.

## Testing track

Use **Closed testing** (or Open testing if you want a public link).

1. Create the app in Play Console → All apps → Create app  
2. Complete the dashboard checklist (privacy, content rating, target audience, news)  
3. Production is not required. Go to **Testing → Closed testing → Create track** (e.g. `beta`)  
4. Create a release → upload `build/Pipes.aab`  
5. Add testers by email or Google Group  
6. Testers open the opt-in link on the Pixel, then install from Play

## Upload key (do not lose this)

- Keystore: `~/.android/pipes-upload.keystore`  
- Alias: `pipes`  
- Password: `~/.android/pipes-upload.env`  
- Play App Signing: enroll it. Google holds the app-signing key; this file is only the **upload** key.

## Monetization (later, not in 0.1.0)

Light options that fit this game:

1. Rewarded ad for an extra hint (keep 3 free, then watch)  
2. One IAP: Remove ads / Support the developer  
3. Optional cosmetic world theme pack  

Do not put interstitial ads on rotate or between levels. That kills the loop.

When ads or IAP land you need a privacy policy URL and an updated Data safety form.

## Version

- versionName: 0.1.1  
- versionCode: 2  
- minSdk: 24  
- abi: arm64-v8a  

Privacy policy URL: https://mattmattmatt1.github.io/pipes/
