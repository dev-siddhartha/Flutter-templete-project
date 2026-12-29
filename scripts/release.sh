#!/usr/bin/env bash
set -euo pipefail

platform="${1:-}"
if [[ "$platform" != "android" && "$platform" != "ios" ]]; then
  echo "Usage: scripts/release.sh android|ios" >&2
  exit 1
fi
if [[ -n "$(git status --porcelain)" ]]; then
  echo "Release requires a clean checkout." >&2
  exit 1
fi
tag="$(git describe --exact-match --tags HEAD)"
flutter --version | grep -q 'Flutter 3.44.0'
test -s config_prod.json
python3 - config_prod.json "$platform" <<'PY'
import json, re, sys
from urllib.parse import urlsplit

config = json.load(open(sys.argv[1]))


def valid(url):
    u = urlsplit(url)
    return (u.scheme == "https" and u.hostname and not u.username
            and not u.password and not u.query and not u.fragment)


def need(ok, message):
    if not ok:
        sys.exit("config_prod.json: " + message)


need(config.get("app_env") == "prod", "app_env must be prod")
need(valid(config.get("base_url", "")), "base_url must be a plain https URL")
third = config.get("third_party_base_url")
need(not third or valid(third), "third_party_base_url must be a plain https URL")
# Without these the app blocks every user as misconfigured.
if sys.argv[2] == "android":
    hashes = config.get("android_expected_build_signature", "").split(",")
    need(all(re.fullmatch("[0-9a-f]{64}", re.sub("[: ]", "", h.lower())) for h in hashes),
         "android_expected_build_signature must list SHA-256 hashes")
else:
    ids = set(re.findall(r'"?PRODUCT_BUNDLE_IDENTIFIER"? = ([^;]+);',
                         open("ios/Runner.xcodeproj/project.pbxproj").read()))
    need(config.get("ios_expected_bundle_id") in ids,
         "ios_expected_bundle_id must be the production bundle ID")
PY
flutter clean
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
symbols="build/release-symbols/$tag/$platform"
mkdir -p "$symbols"
if [[ "$platform" == "android" ]]; then
  test -s android/key.properties
  flutter build appbundle --release --flavor prod -t lib/main_prod.dart --dart-define-from-file=config_prod.json --obfuscate --split-debug-info="$symbols"
else
  flutter build ipa --release --flavor prod -t lib/main_prod.dart --dart-define-from-file=config_prod.json --obfuscate --split-debug-info="$symbols"
fi

# Without symbols, Crashlytics can't show readable traces of this obfuscated build.
upload_symbols() {
  if [[ "$platform" == "android" ]]; then
    local app
    app="$(python3 - <<'PY'
import json, re

package = re.search(r'applicationId = "([^"]+)"', open("android/app/build.gradle.kts").read())[1]
for client in json.load(open("android/app/src/prod/google-services.json"))["client"]:
    info = client["client_info"]
    if info["android_client_info"]["package_name"] == package:
        print(info["mobilesdk_app_id"])
PY
)"
    [[ -n "$app" ]] && firebase crashlytics:symbols:upload --app="$app" "$symbols"
  else
    build/ios/SourcePackages/checkouts/firebase-ios-sdk/Crashlytics/upload-symbols \
      -gsp ios/config/prod/GoogleService-Info.plist -p ios build/ios/archive/*.xcarchive/dSYMs
  fi
}
if upload_symbols; then
  echo "Symbols uploaded to Crashlytics."
else
  echo "The build succeeded, but its symbols were not uploaded. Upload them before release." >&2
fi
echo "Retain release symbols in $symbols"
