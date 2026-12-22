# Branding and identifiers

The product is **Triton Finance**, developed in
[tritonnetlabs/TritonFinance](https://github.com/tritonnetlabs/TritonFinance).
This guide records how the name appears in code, configuration and assets, so
new work uses the same forms and a later change (a real domain, a new logo) can
find every place it touches.

## Product name at runtime

- `config/initializers/brand.rb` sets `config.x.product_name` (env `PRODUCT_NAME`,
  default `Triton Finance`) and `config.x.brand_name` (env `BRAND_NAME`, default
  `FOSS`). The footer renders `brand_name product_name`.
- Views and mailers read them through the `product_name` / `brand_name` helpers
  (`ApplicationHelper`, `ApplicationMailer`). Locale strings take
  `%{product_name}` where a string is shown to people of a self-hosted
  instance. Prefer the helper over hard-coding the name in new strings.
- `config/initializers/version.rb` defines `TritonFinance.version` (read from
  `.triton-finance-version`, written by the release build) and
  `TritonFinance.commit_sha`.

## Identifier forms

Use the form that the surrounding syntax allows:

| Form | Used for | Examples |
| --- | --- | --- |
| `Triton Finance` | Prose, UI, locale values, app display names | Desktop `productName`, Android `android:label`, iOS `CFBundleDisplayName` |
| `TritonFinance` | Ruby/Dart/JS type and module names | `TritonFinance::Application`, `TritonFinanceImport` (STI), RuboCop department `TritonFinance/`, Flutter `TritonFinanceButton`, `TritonFinanceTokens` |
| `tritonFinance` | camelCase JS/Dart members | `tritonFinanceVersionValue` (Stimulus), `window.__tritonFinanceChrome` (desktop bridge) |
| `triton_finance` | File names, Ruby symbols, i18n keys, database names, Rake namespace | `triton_finance_import.rb`, `triton_finance_development`, `bin/rails triton_finance:simplefin:debug`, Dart package `triton_finance_mobile`, `lib/rubocop/cop/triton_finance/` |
| `triton-finance` | CLI, chart, CSS, hostnames, namespaced string keys | `charts/triton-finance`, `bin/triton-finance-backup`, `app/assets/tailwind/triton-finance-design-system.css`, `design/tokens/triton-finance.tokens.json` (and `$extensions` keys `triton-finance.dark`, `triton-finance.utility`, `triton-finance.compose`), MCP `serverInfo.name`, `localStorage` keys `triton-finance.sidebarWidth.*`, Rack env keys `triton-finance.*`, HTTP header `X-Triton-Finance-Client` |
| `TRITON_FINANCE_` | Environment variables and constants | `TRITON_FINANCE_IMAGE_TAG`, `TRITON_FINANCE_IMPORT_MAX_ROWS` |
| `tritonfinance` | Places where separators are not allowed | Container image `ghcr.io/tritonnetlabs/tritonfinance`, bundle IDs, URL schemes |

The Rails module name fixes two derived values: the session cookie
`_triton_finance_session` (`TritonFinance::SESSION_COOKIE_KEY`) and the
GlobalID app `gid://triton-finance/...`.

## Native apps and deep links

| Item | Value | Where |
| --- | --- | --- |
| Android application ID / Kotlin package | `com.tritonnetlabs.tritonfinance.mobile` | `mobile/android/app/build.gradle`, `mobile/android/app/src/main/kotlin/com/tritonnetlabs/tritonfinance/mobile/` |
| iOS bundle ID | `com.tritonnetlabs.tritonfinance.mobile` (overridable with `vars.IOS_APP_BUNDLE_ID`) | `mobile/ios/Runner.xcodeproj/project.pbxproj`, `.github/workflows/ios-testflight.yml` |
| APNs topic (docs) | `com.tritonnetlabs.tritonfinance.insights` | `docs/hosting/push-notifications.md` |
| macOS desktop identifier / keychain service | `com.tritonnetlabs.tritonfinance.desktop` | `desktop/src-tauri/tauri.conf.json`, `desktop/src-tauri/src/servers.rs` |
| Mobile OAuth callback scheme | `tritonfinanceapp://oauth/callback` | `MobileDevice::CALLBACK_URL`, `SessionsController`, Doorkeeper views, `AndroidManifest.xml`, `Info.plist`, `mobile/lib/main.dart` |
| Desktop SSO callback scheme | `tritonfinance://sso/callback` | `SessionsController`, `desktop/src-tauri/src/deep_link.rs`, `tauri.conf.json` |

The two schemes must stay distinct: the desktop app rejects the mobile scheme.

## Repository, images and releases

- GitHub links, the changelog provider (`Provider::Github`, owner `tritonnetlabs`,
  repo `TritonFinance`) and workflow guards
  (`if: github.repository == 'tritonnetlabs/TritonFinance'`) all name this repository.
- `.github/workflows/publish.yml` publishes `ghcr.io/` plus the repository name in
  lowercase (its `prepare` job resolves it), so `TritonNETLabs/TritonFinance` becomes
  `ghcr.io/tritonnetlabs/tritonfinance`. Registry references must be lowercase, so never
  use `${{ github.repository }}` directly in an image reference. The compose files, Helm
  `values.yaml` and `bin/triton-finance-backup` default to that image. Releases also
  copy it to Docker Hub as `tritonnetlabs/tritonfinance` (the `DOCKERHUB_IMAGE`
  Actions variable overrides the name).
- The Helm repository is served from `https://tritonnetlabs.github.io/TritonFinance`.
- Community help and feedback go to GitHub Discussions
  (`https://github.com/tritonnetlabs/TritonFinance/discussions`); there is no
  chat server. The help icon in `app/views/layouts/application.html.erb`, the
  user menu, `app/views/pages/feedback.html.erb`, the mobile settings
  "Contact us" tile (`mobile/lib/screens/settings_screen.dart`), the compose
  file comments and the onboarding guide link there. Security reports use
  GitHub private vulnerability reporting (see `SECURITY.md`).

## Placeholder domain

There is no public domain yet. Hosted-instance hosts use the reserved
`.example` TLD: `tritonfinance.example`, `app.tritonfinance.example`,
`demo.tritonfinance.example`. When a real domain is chosen, replace them in:

- `app/models/hosted_usage.rb` (`HOSTS`)
- `app/controllers/concerns/demo_mfa_restriction.rb`
- `config/demo.yml` (`hosts`)
- `app/models/ai/transport/ruby_llm_adapter.rb` (`OPENROUTER_APP_URL`)
- `lib/tasks/data_migration.rake` (Plaid EU webhook)
- `spec/swagger_helper.rb`, then regenerate `docs/api/openapi.yaml`
- Mobile: `mobile/lib/services/api_config.dart` (default server),
  `mobile/lib/screens/backend_config_screen.dart`, and `backendConfigUrlHint` in
  `mobile/lib/l10n/app_*.arb` plus the generated `app_localizations_*.dart`
- The matching tests (`git grep -n tritonfinance.example test mobile/test`)

`git grep -n -i 'tritonfinance\.example'` lists every remaining placeholder.
The bundle IDs above do not depend on the domain.

## Reserved OAuth client names

`Oauth::ClientMetadataValidator` stops dynamically registered OAuth clients
from posing as a first-party app. It reserves the product name with its words
joined (`tritonfinance`), so "Triton Finance", "TritonFinance",
"T r i t o n F i n a n c e" and names starting with "Triton Finance Mobile" are
refused, after removing invisible characters and mapping Cyrillic, Greek and
Armenian look-alike letters. "Triton" or "Finance" alone stay allowed. Keep the
look-alike table in step with the letters of the product name if it changes.

## Persisted values

These stored values carry the name:

- `imports.type` = `TritonFinanceImport` (STI) and the
  `import_sessions.import_type` default plus its check constraint
  `chk_import_sessions_import_type`
- `financekit_conflicts.resolution` = `keep_triton_finance`
- the shared mobile OAuth client, found by name and callback:
  `Triton Finance Mobile` with `tritonfinanceapp://oauth/callback`
- `ar_internal_metadata` key `triton_finance_installation_id`
  (`InstallationIdentity`)

`db/schema.rb` has these values. A database created before the rebrand (an
upgraded install of the previous product) holds the previous names, and
`RenameSureImportRecords` (`20261216090000`) renames the first three in place; on
newer databases it changes nothing. `RenameSureImportSessionSources`
(`20261222090000`) does the same for the `triton_finance_import_session:` prefix
in `entries.source`. Historical migrations keep the values they
actually wrote (`SureImport`, the legacy `sureapp://` redirect) because they
never run again on an existing database: change stored values only through a
new migration. The installation id is not migrated. An upgraded install records
a new one, which only changes its anonymous telemetry pseudonym.

An upgraded install also holds the previous name outside its rows. Each of these is
recognised in one place, so an upgrade needs no manual steps:

- the compose defaults for the database user, password and name
  (`bin/adopt-sure-database`, run by `bin/docker-entrypoint`)
- `SURE_` environment variables (`config/initializers/legacy_env.rb`)
- the version stamp, version file and backup manifests
  (`bin/triton-finance-backup`)
- Helm resource, database and user names (`triton-finance.upgradesSure` in
  `charts/triton-finance/templates/_helpers.tpl`)

One value deliberately keeps the previous name: `Eval::Dataset::SAMPLE_ID_SEED`
(`"sure:eval"`). It seeds the eval sample ids, which order the samples into the
batches the recorded answers in `test/vcr_cassettes/ai/evals/` were made from.
Changing it breaks `ai-evals.yml` until every cassette is re-recorded with
`RECORD_CASSETTES=1` and real provider keys. Users never see it.

## Logos and icons

The mark is a wallet drawn as one rounded line: an outline, two bars and a
clasp. It shares the TritonDrive logo's construction, so the products read as a
family: a 6-unit stroke with round caps and joins, the mark filling a 94-unit
square, and a top-to-bottom gradient from `#16e9d8` through `#3ab3e2` to
`#5e76ec`. Below 28 px it drops one bar and uses an 8-unit stroke, so the bars
and clasp stay apart.

Where a page needs one solid brand colour behind white text (the reload button
in `public/offline.html`), use `#4c63d9`: the gradient's indigo end darkened to
pass 4.5:1 contrast.

`design/logo/generate_icons.py` holds the drawing and writes every file below;
change the mark there and rerun it rather than editing an output (the command
is at the top of the script). `design/logo/triton-finance-mark.svg` and
`triton-finance-mark-small.svg` are the masters, and the README shows the first.

| Where | Files | Drawn as |
|---|---|---|
| Web app | `app/assets/images/logomark.svg`, `logomark-color.svg` (layouts, onboarding, auth, `shared/_logo`) | Gradient mark, transparent |
| Web app | `app/assets/images/logo-color.png` (Doorkeeper, trial, upgrade) | Mark on a dark `#0E1525` rounded tile |
| Favicons | `public/favicon.ico` (16, 32, 48, 256), `favicon-16x16.png`, `favicon-32x32.png` | Mark edge to edge, transparent |
| PWA and home screen | `public/apple-touch-icon.png`, `android-chrome-*.png`, `logo-pwa.png`, `mstile-150x150.png` | Opaque `#F9F9F9` (the manifest's background), outline 62% wide |
| PWA maskable | `public/logo-pwa-maskable.png` | Outline 56% wide, inside the 80% safe circle |
| Other web | `public/safari-pinned-tab.svg` (solid black), `public/logo-offline.svg` (offline page) | — |
| Desktop | `desktop/src-tauri/icons/*` (`icon.icns` is the one Tauri ships), `desktop/src/assets/logomark.svg` | Apple's grid: an 824-unit white rounded tile on a transparent 1024 canvas |
| Mobile sources | `mobile/assets/icon/app_icon.png` and `app_icon_dark.png` (transparent), `app_icon_tinted.png` (white mark on black) | What `flutter_launcher_icons` reads |
| iOS | `mobile/ios/Runner/Assets.xcassets/AppIcon.appiconset/*` | Opaque white, outline 62% wide |
| Android | `mipmap-*/ic_launcher.png` (legacy, transparent), `drawable-*/ic_launcher_foreground.png` (adaptive, on `@color/ic_launcher_background` white) | The foreground stays inside the launcher's 66 dp circle after `ic_launcher.xml`'s 16% inset |
| Flutter web | `mobile/web/favicon.png`, `mobile/web/icons/*` | As iOS; maskable at 56% |
| In-app mobile | `mobile/assets/images/logomark.svg`, rendered by `TritonFinanceLogo` | Gradient mark |

The README screenshots (`docs/screenshots/`) and the onboarding guide's
(`docs/onboarding/assets/`) show the logo too, so update them when it changes.

## Attribution

Triton Finance is AGPLv3 and based on the open-source Maybe Finance codebase.
Keep the attribution in `README.md` and the footer
(`app/views/layouts/shared/_footer.html.erb`): it states the project is not
affiliated with Maybe Finance Inc., whose "Maybe" trademark may not be used as
a product name or logo. Do not reintroduce other upstream product names,
community links or hosted-service domains.
