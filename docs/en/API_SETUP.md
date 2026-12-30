# YouTube Data API key

[Русский](../API_SETUP.md) · **English**

The key is free and optional. It is stored only in the app's database on your device and is not included in backups.

| | Without a key | With a key |
|---|---|---|
| New videos of a channel | the last 15 from the feed, the rest in the app's browser | the channel's whole archive |
| Duration, views, whether embedding is allowed | no | yes |
| Finding new narration channels | through the app's browser | yes |
| Checking for removed videos | no | yes |
| Adding a channel and links to videos | yes | yes |

## How to get one

1. Open the [Google Cloud Console](https://console.cloud.google.com/) and create a project.
2. In "APIs & Services" → "Library" find **YouTube Data API v3** and press "Enable".
3. In "Credentials" choose "Create credentials" → "API key".
4. In the key's settings, restrict it to one API: YouTube Data API v3.
5. In KoeShelf open Settings → YouTube and paste the key. The app checks it straight away.

Google's daily quota is 10,000 units plus a separate 100 search requests. KoeShelf counts usage and stops at the daily budget from the settings. Using several keys to get around the quota is not supported.

## Keys built into the app

So that nobody has to enter keys, copy `keys.example.json` to `keys.json`, paste them there and build the app with `scripts/package_windows.ps1` and `scripts/package_android.ps1`. The file is excluded from Git.

- `YOUTUBE_KEY` — a YouTube Data API v3 key. In Google Cloud, restrict it to that API only.
- `AI_KEY` — a Gemini key from https://aistudio.google.com/apikey. `AI_URL` and `AI_MODEL` set a different service.

Do not publish such a build. For everyone else, build with `-Public`: `scripts/package_android.ps1 -Public`, `scripts/package_windows.ps1 -Public`. The files go to `dist/public/<version>/` without keys.

A key inside the program can be extracted, and the free allowance is shared by all users. Do not attach a paid plan to such keys. On the free plan Google may use requests to improve its products.
