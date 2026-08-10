# Tasky

A macOS (and cross-platform) desktop app for your Google Tasks, built with C++ and Qt6/QML.
Sign in with your Google account to view, create, edit, check off, and organize your tasks and
task lists, with smart filters, search, sorting, and a multi-language UI (Czech, English, German,
Spanish, Slovak).

## Prerequisites

```sh
brew install qt qtkeychain cmake
```

`qt` installs a full Qt6 (Quick, Network, NetworkAuth, etc.) via Homebrew. `qtkeychain` provides
secure, cross-platform storage of the OAuth refresh token (macOS Keychain / Windows Credential
Manager / Linux Secret Service).

## Google Cloud Console setup (one-time)

The app needs its own OAuth client to talk to the Google Tasks API on your behalf.

1. Go to https://console.cloud.google.com/ and create a new project (or pick an existing one).
2. Open **APIs & Services → Library**, search for **Google Tasks API**, and click **Enable**.
3. Open **APIs & Services → OAuth consent screen**.
   - User type: **External** is fine for personal use — it only needs to work for your own
     Google account, and as long as it stays in **Testing** mode no Google verification review
     is required.
   - Fill in the required app name/support email fields.
   - Under **Test users**, add your own Google account email.
4. Open **APIs & Services → Credentials → Create Credentials → OAuth client ID**.
   - Application type: **Desktop app**.
   - Give it any name (e.g. "Tasky Desktop").
   - After creation, note the **Client ID** and **Client Secret**.
5. Copy `config/credentials.json.example` to `config/credentials.json` and fill in the two
   values:

   ```json
   {
     "client_id": "xxxxxxxx.apps.googleusercontent.com",
     "client_secret": "xxxxxxxx"
   }
   ```

   `config/credentials.json` is git-ignored — it's specific to your machine/account and should
   never be committed.

## Building

```sh
cmake -S . -B build \
  -DCMAKE_PREFIX_PATH="$(brew --prefix qt);$(brew --prefix qtkeychain)" \
  -DCMAKE_BUILD_TYPE=Debug
cmake --build build
```

## Running

```sh
open build/Tasky.app
```

or, to see console output/logs while developing:

```sh
./build/Tasky.app/Contents/MacOS/Tasky
```

On first launch, click **Sign in with Google**, approve access in the browser window that
opens, and the app will load your task lists and tasks. On subsequent launches it signs in
silently using the refresh token stored in Keychain.

## Publishing for public use (Google OAuth verification)

While the OAuth consent screen is in **Testing** mode, only Google accounts you've explicitly
added as **Test users** (max 100) can sign in — anyone else hits `Error 403: access_denied`.
To let anyone sign in, without a test-user cap or the "Google hasn't verified this app" warning,
the OAuth consent screen needs to be published and verified by Google. This is free, but is a
review process only you can start and complete (it needs access to your Google Cloud project).

1. **Host the home page and privacy policy on a domain you own.** Google's verification checks
   that you can prove ownership of the home page/privacy-policy domain in Google Search Console —
   `github.io` doesn't qualify since you don't own that domain. This repo's GitHub Pages site
   (`docs/index.html`, `docs/privacy-policy.html`) is configured with a custom domain via
   `docs/CNAME` and is served at **`https://tasky.heroltice.net/`**. To point a domain you own at
   it: add a `CNAME` DNS record (`tasky` → `<your-github-username>.github.io.`), enable
   **Settings → Pages → Deploy from branch → `main` / `docs`** with that custom domain, then
   verify the domain (not just the subdomain — verify the whole apex, e.g. `heroltice.net`) as a
   **Domain property** in [Google Search Console](https://search.google.com/search-console) via
   the DNS `TXT` record it gives you.

2. **Fill in the OAuth consent screen.** In [Google Cloud Console](https://console.cloud.google.com/)
   → **APIs & Services → OAuth consent screen → Edit app**, fill in:
   - **App logo** — optional but recommended; the app icon at `assets/icon/AppIcon.iconset/icon_512x512.png` works well.
   - **Application home page** — `https://tasky.heroltice.net/`.
   - **Application privacy policy link** — `https://tasky.heroltice.net/privacy-policy.html`.
   - **Authorized domains** — the verified apex domain (e.g. `heroltice.net`).
   - **Developer contact information** — your email.

3. **Publish the app.** Still on the OAuth consent screen, click **Publish App** (moves it from
   Testing to Production). This triggers a **branding verification** review (app name, logo, home
   page, and privacy policy link all need to check out) — tracked under **Verification Center** in
   the left nav, alongside a separate **Data access status**. In practice, `https://www.googleapis.
   com/auth/tasks` turned out *not* to be classified as a sensitive/restricted scope, so "Data
   access status" showed "Verification is not required" with no scope-justification form or
   screen-recording video needed — only the branding review applied.

4. **Wait for the branding review**, and in the meantime make sure the home page/privacy-policy
   domain is actually crawlable by Google:
   - A brand-new custom domain (like a freshly pointed subdomain) can take Google's own systems
     up to ~24h to process even in Search Console itself — "Request Indexing" may reply "data is
     being processed, try again in about a day" until then.
   - `docs/sitemap.xml` and `docs/robots.txt` are included to help Google discover/index the pages
     faster once the domain settles.
   - If branding verification keeps returning the *same* rejection ("home page doesn't explain
     the purpose", "app name doesn't match") even after fixing the page content and resubmitting,
     that's a strong signal the checker is reading a stale/not-yet-indexed copy of the page rather
     than a real content problem — the fix is patience, not more page edits.
   - Once approved, check **Audience** → **Publishing status** reads **In production**, and
     **Verification Center** shows both Branding and Data access as clear. At that point the
     "unverified app" warning and the 100-test-user cap are both gone — any Google account can
     sign in.

Note: publishing/verification is entirely separate from **code-signing the macOS app itself**
(see below) — they solve two different trust problems (Google trusting the OAuth client vs.
macOS Gatekeeper trusting the binary).
