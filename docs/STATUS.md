# Pipes — status (2026-08-18)

Personal Android puzzle. Godot 4.7.1. Not a Montesec product.

## Accounts (they do not share an email)

| What | Who |
|---|---|
| Google / Play / Analytics | **MDalton30** (personal Play developer) |
| GitHub + public site | **mattmattmatt1** |

Play and GitHub do not need the same email. GA4 is created on the **Google** account. The GitHub Pages URL is only the “website” GA4 asks for.

## Links

- Repo: https://github.com/mattmattmatt1/pipes
- Site / privacy: https://mattmattmatt1.github.io/pipes/
- Local project: `/home/matt/Documents/pipes`

## What the game is

One-thumb plumber puzzle. Tap a tile to rotate 90°. Connect the glowing source to the drain. Extra tiles are decoys; there is a real path (unique or tightly capped solutions).

**Modes**

- **Tranquility** — no clock. Stars from moves vs par.
- **Race the Water** — head start, then water crawls along whatever is connected. Wet tiles lock. Dead end = fail. Solve during the head start → ~5s fast fill. Head start tightens on later levels but stays human-beatable.
- **Daily** — one date-seeded board per calendar day. Streak if you finish today and yesterday. Replay does not farm the streak.

**Worlds (campaign, 60 levels):** First Flow → Crossings → Deep Run → High Rise → The Grid (3×3 up to 8×8).

**Feel:** dark navy, copper pipes, cyan water, bubbles / flood head / splash. Outfit font. Haptics + SFX + music. Settings: music, sound, haptics, playtest data opt-out.

## Package / version

- Application ID: `com.montesec.pipes` (chosen before we split personal vs work — **change this before the first Play upload** if you want a personal ID; it cannot change after)
- versionName: `0.1.1`
- versionCode: `2`
- minSdk: 24
- abi: arm64-v8a
- Engine: Godot 4.7.1, mobile renderer, portrait 1080×1920

## Builds

| File | Use |
|---|---|
| `build/Pipes.apk` | Sideload / debug (`export-debug` “Android Debug”) |
| `build/Pipes.aab` | Play upload (`export-release` “Play”) |

Upload keystore (do not lose, do not commit):

- `~/.android/pipes-upload.keystore`
- alias `pipes`
- password in `~/.android/pipes-upload.env`
- Enroll **Play App Signing** on first upload. Google keeps the real signing key; this file is the upload key.

`export_presets.cfg` is gitignored (contains the keystore password). Example: `export_presets.cfg.example`.

## Analytics (what works today)

On by default. Settings → **Playtest data** to turn off.

Logged (anonymous install ID, no name/email/ads ID):

`app_open`, `session_end`, `mode_set`, `play_tap`, `daily_open`, `level_start`, `level_complete`, `level_fail`, `level_reset`, `hint_used`, `undo_used`

Complete/fail include level, mode, daily flag, size, par, moves, seconds, stars, hint.

**On device:** `user://playtest.jsonl`  
**From this Pixel (debug install):** `./tools/pull_playtest.sh`

**Play testers:** events stay on their phones until GA4 keys are in `analytics.cfg` and we rebuild. The sender is already written (`autoload/Analytics.gd`, provider `ga4`).

## Google Analytics — remaining steps (MDalton30)

GA4 is **free**. Not included in the Play $25 fee. Play Vitals (crashes) are included; gameplay events are not.

1. Sign into [analytics.google.com](https://analytics.google.com) as **MDalton30**.
2. Admin (gear) → **Create** → **Property** → name `Pipes`.
3. Timezone yours, currency USD. Skip the business quiz if you want.
4. Platform: **Web** (we send HTTPS Measurement Protocol, not the Firebase SDK).
5. Website URL: `https://mattmattmatt1.github.io/pipes`
6. Stream name: `Pipes playtest`.
7. Copy **Measurement ID** (`G-XXXXXXXX`).
8. Data streams → that Web stream → **Measurement Protocol API secrets** → **Create** → nickname `pipes-game`.
9. Send the `G-` ID and the secret (or put them in local `analytics.cfg`). Then rebuild the AAB.

After that, testers install from Play and do nothing. Events show in **Reports → Realtime**.

Template: `analytics.cfg.example` → copy to `analytics.cfg` (gitignored).

## Play Console — remaining steps (MDalton30)

Cannot publish from the phone. Play Console is a website.

1. [play.google.com/console](https://play.google.com/console) → **Create app** → Game / Puzzle / Free.
2. Dashboard checklist: content rating, audience, news, privacy.
3. Privacy policy URL: `https://mattmattmatt1.github.io/pipes/`
4. Data safety: no ads, no account, optional diagnostics (playtest events), not sold.
5. **Testing → Closed testing** → create track `beta`.
6. Create release → upload `build/Pipes.aab` (rebuild after GA4 keys).
7. Add testers by Gmail.
8. Testers open the opt-in link on the Pixel, then install from Play.

Listing copy and art: `store/LISTING.md`, `store/feature-graphic.png`, `store/icon-512.png`.

## Monetization (not in 0.1.1)

Later, light only:

1. Rewarded ad for an extra hint (keep some free).
2. One IAP: support / remove ads.
3. Optional theme pack.

No interstitial on rotate or between levels. Ads/IAP need an updated Data safety form.

## Project layout

```
autoload/     Save, Sfx, Haptics, Game, Analytics
board/        Tile + Board (path, race water, hints)
data/         Levels, DailyGen, levels.json
scenes/       boot, home, play, level_select, settings
ui/           theme, backdrop
tools/        pipegen, audio/level gen, playtest server, adb pull
store/        Play listing + art
docs/         this file + GitHub Pages site
```

## Not done / open decisions

- [ ] GA4 `G-` ID + API secret → rebuild
- [ ] First Play closed-test upload
- [ ] Whether to rename package off `com.montesec.pipes` **before** that upload
- [ ] Ads / IAP (after testers like the loop)
