<p align="center"><img src="docs/icon.png" width="112" alt=""></p>
<h1 align="center">Questgrove</h1>
<p align="center">Small daily quests that grow your habits into a forest of skills.<br>For Android and iOS, in English and German. No ads, no tracking, no purchases.</p>

<p align="center">
  <img src="docs/screenshots/today.png" width="24%" alt="Today: streak, level and three quests">
  <img src="docs/screenshots/grove.png" width="24%" alt="Grove: every area as a growing tree">
  <img src="docs/screenshots/league.png" width="24%" alt="League: the group of this week">
  <img src="docs/screenshots/coach.png" width="24%" alt="Coach: a chat that knows the quests of today">
</p>
<p align="center"><sub>Screenshots from the automated test on Android 16. The answer of the coach is a sample text.</sub></p>

## Get it

Everything is on the [release page](https://github.com/just-a-dev20/questgrove/releases/latest).

- **Android 7 or newer:** download the `.apk`, open it and allow the installation.
- **iOS 15 or newer:** Apple only installs signed apps. Sign the `-unsigned.ipa` with your own Apple
  account, or open `app/ios/Runner.xcworkspace` in Xcode, pick your team and run it. The widget needs
  the app group `group.io.github.justadev20.questgrove`. Change it to one of your own in both
  `.entitlements` files, in `GroveWidget.swift` and in `lib/platform.dart`.

The app works without an account and without a connection. The league, the coach and the sync between
devices need a server, see [below](#run-your-own-server).

## What it does

- **Three quests a day** from the areas you choose. Swap one, or practise something else for less XP.
- **107 areas** such as running, reading, languages or money. Each one is a tree with five practices,
  25 skills that open after 1, 3, 7, 15 and 30 repetitions, and three milestones. You can create your own.
- **Streak with shields.** One quest a day keeps it. A shield covers a missed day.
- **XP, levels and ranks**, a chest after all three quests, lucky days with double XP, a challenge for
  every week and 68 achievements.
- **Weekly league** with five tiers and groups of 30. Bots fill small groups and are marked as bots.
- **AI coach** that knows your quests, and suggestions for areas from goals in your own words.
- **Widget and reminder.** The home screen shows the quests of the day. iOS also has one for the lock screen.
- **Sync** that merges what you did offline on several devices.

## Run your own server

You need Docker with Compose and a domain with HTTPS. Run these commands in an empty directory.
Choose `amd64` for Intel or AMD and `arm64` for a 64-bit ARM machine.

```sh
(
  set -e
  arch=amd64
  version=1.0.0
  base=https://github.com/just-a-dev20/questgrove
  archive=questgrove-server-$version-$arch.tar.gz
  curl -fLO "$base/releases/download/v$version/$archive"
  curl -fLO "$base/releases/download/v$version/SHA256SUMS"
  grep -F "  $archive" SHA256SUMS | sha256sum --check -
  docker load --input "$archive"
  curl -fLO "$base/raw/v$version/compose.yaml"
  curl -fLo .env.example "$base/raw/v$version/.env.example"
  if [ ! -e .env ]; then cp .env.example .env; fi
  chmod 600 .env
  docker compose up --detach
)
```

Edit `.env` to enable optional features, then run `docker compose up --detach` again.
The server listens on `127.0.0.1:8080`. Put a reverse proxy in front of it and set `TRUST_PROXY=true`.
With [Caddy](https://caddyserver.com) this is the whole configuration:

```
grove.example.com {
	reverse_proxy 127.0.0.1:8080
}
```

In the app open *Settings, Connect an account* and enter the address. Plain `http://` is accepted
only for addresses in your own network.

| Setting | Meaning |
| --- | --- |
| `OPENROUTER_API_KEY` | Turns on the coach. The key stays on the server. Give it a credit limit at [OpenRouter](https://openrouter.ai/settings/keys). |
| `OPENROUTER_MODEL` | Any model of OpenRouter. The default is `anthropic/claude-haiku-5.5`. |
| `AI_PER_USER_PER_DAY`, `AI_TOTAL_PER_DAY` | Limits for AI requests, 40 and 1000 unless you change them. |
| `ALLOW_SIGNUP` | Set it to `false` when everybody has an account. |
| `LEAGUE_BOTS` | Set it to `false` for a league without bots. |
| `TRUST_PROXY` | Takes the address of a client from `X-Forwarded-For`. Needed for fair rate limits behind a proxy. |
| `SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASSWORD`, `MAIL_FROM` | Turns on password reset by email. |

**Backup:** `docker compose stop && docker compose cp questgrove:/data ./backup && docker compose start`

**Update** by running the entire block above with the new version in the same directory. Keep your existing `.env` and data volume.

## Privacy

Without an account nothing leaves the phone, except for the backup that Android or iOS makes of it.
With an account the server stores your email address, a hash of your password, your profile and what
you did in the app. Areas about health or belief are sent only after you agree. You can export your
progress and delete the account in the settings. `GET /v1/me/export` returns your account, profile and
history as the server has them.

The coach sends your message, your areas and the quests of the day to the model provider through
OpenRouter, and only after you agree. The server asks for providers that do not train on prompts, and it
neither stores nor logs the chat.

## Build it

| Folder | Content |
| --- | --- |
| `app` | The Flutter app with the native widgets |
| `server` | Accounts, sync, league and coach, in Dart with SQLite |
| `packages/grove_core` | The rules of the game, shared by both |

Every action is an event that never changes. The app and the server compute XP, streaks and trees from
the same events with the same code, so devices merge without conflicts and the league cannot be fed
with made-up totals.

```sh
cd server && dart run bin/server.dart   # http://localhost:8080
cd app && flutter run --dart-define=GROVE_SERVER=http://10.0.2.2:8080   # Android emulator
```

`GROVE_SERVER` sets the server that the app suggests. The tests run with `dart test` in `server` and
`packages/grove_core`, and with `flutter test` in `app`.
[`device-test.sh`](.github/scripts/device-test.sh) drives the app on an emulator or simulator against
the real server.

A release APK of your own needs `app/android/key.properties` with `storeFile`, `storePassword`,
`keyAlias` and `keyPassword`.

## License

Copyright (C) 2026 just-a-dev20. Licensed under the [GNU General Public License v3.0 or later](LICENSE).
The font Bricolage Grotesque is under the [Open Font License](app/assets/fonts/OFL.txt).
