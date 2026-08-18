# Google Analytics (playtest)

Standard **GA4 is free**. It is **not** part of the Play $25 fee.

Use the **MDalton30** Google account. Website URL (not Montesec):

`https://mattmattmatt1.github.io/pipes`

## Create the property

1. [analytics.google.com](https://analytics.google.com) as MDalton30.
2. Admin → Create → Property → `Pipes`.
3. Platform **Web**. URL above. Stream name `Pipes playtest`.
4. Copy **Measurement ID** (`G-XXXXXXXX`).
5. Data streams → that stream → **Measurement Protocol API secrets** → Create → `pipes-game`.
6. Put both values in local `analytics.cfg` (see `analytics.cfg.example`) or send them so the AAB can be rebuilt.

Testers do not turn anything on. After the rebuild, Play install → **Reports → Realtime**.

On-device log: `user://playtest.jsonl`. This Pixel (debug): `./tools/pull_playtest.sh`.
