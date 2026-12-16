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
  `values.yaml` and `bin/triton-finance-backup` default to that image.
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
- `ar_internal_metadata` key `triton_finance_installation_id`
  (`InstallationIdentity`)

The migrations that create them were updated in place, so a database built
from them, or loaded from `db/schema.rb`, already has these values. A database
created before the rebrand still holds the previous names: recreate it
(`bin/rails db:reset` in development) rather than running the app against it.

One value deliberately keeps the previous name: `Eval::Dataset::SAMPLE_ID_SEED`
(`"sure:eval"`). It seeds the eval sample ids, which order the samples into the
batches the recorded answers in `test/vcr_cassettes/ai/evals/` were made from.
Changing it breaks `ai-evals.yml` until every cassette is re-recorded with
`RECORD_CASSETTES=1` and real provider keys. Users never see it.

## Logos and icons

The artwork is still the inherited one. These files hold it:

- Web app: `app/assets/images/logomark.svg`, `logomark-color.svg`,
  `logo-color.png` (used by the layouts, onboarding, auth, Doorkeeper and
  subscription views and `app/views/shared/_logo.html.erb`)
- Web favicons and PWA: `public/favicon.ico`, `favicon-16x16.png`,
  `favicon-32x32.png`, `apple-touch-icon.png`, `android-chrome-*.png`,
  `mstile-150x150.png`, `safari-pinned-tab.svg`, `logo-pwa.png`,
  `logo-pwa-maskable.png`, `logo-offline.svg`
- Desktop: `desktop/src-tauri/icons/*` (PNG, `icon.icns`, `icon.ico`) and
  `desktop/src/assets/logomark.svg`
- Mobile: `mobile/assets/icon/app_icon.png`, `app_icon_dark.png`, `app_icon_tinted.png`,
  `mobile/assets/images/logomark.svg` (rendered by `TritonFinanceLogo`),
  Android `mobile/android/app/src/main/res/mipmap-*/ic_launcher.png` and
  `drawable-*/ic_launcher_foreground.png`, iOS
  `mobile/ios/Runner/Assets.xcassets/AppIcon.appiconset/*`, web
  `mobile/web/favicon.png` and `mobile/web/icons/*`
- Screenshots: `docs/screenshots/dashboard-{light,dark}.webp` (README)

## Attribution

Triton Finance is AGPLv3 and based on the open-source Maybe Finance codebase.
Keep the attribution in `README.md` and the footer
(`app/views/layouts/shared/_footer.html.erb`): it states the project is not
affiliated with Maybe Finance Inc., whose "Maybe" trademark may not be used as
a product name or logo. Do not reintroduce other upstream product names,
community links or hosted-service domains.
