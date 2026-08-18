# Google Analytics (playtest)

Standard **Google Analytics 4 is free**. It is **not** part of the Play Console $25 fee. Play Vitals (crashes) come with Play; gameplay events need a GA4 property.

Same Google account you use for Play is fine.

## Create the property (about two minutes)

1. Open [analytics.google.com](https://analytics.google.com) and sign in.
2. **Admin** (gear) → **Create** → **Property**.
3. Name it `Pipes`, timezone yours, currency USD.
4. Skip the optional business questions.
5. When it asks for a platform, pick **Web** (fastest for our game — we send events over HTTPS, not the Firebase SDK).
6. Website URL can be anything you own, e.g. `https://montesec.net`. Stream name `Pipes playtest`.
7. Copy the **Measurement ID** (`G-XXXXXXXX`).

## API secret

1. Admin → **Data streams** → that Web stream.
2. **Measurement Protocol API secrets** → **Create**.
3. Nickname `pipes-game`. Copy the secret.

Send me the `G-` ID and the secret (or drop them in `analytics.cfg`) and I will rebuild. After that, Play testers install and events show up in GA4 **Reports → Realtime** with no extra tap.

## Privacy

On by default. Settings → **Playtest data** to turn off. No names, no emails.
