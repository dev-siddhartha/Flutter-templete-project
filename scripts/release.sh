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
python3 -c 'import json,sys; from urllib.parse import urlsplit; c=json.load(open(sys.argv[1])); valid=lambda u: (urlsplit(u).scheme=="https" and bool(urlsplit(u).hostname) and not urlsplit(u).username and not urlsplit(u).password and not urlsplit(u).query and not urlsplit(u).fragment); assert c.get("app_env")=="prod"; assert valid(c.get("base_url","")); assert not c.get("third_party_base_url") or valid(c["third_party_base_url"])' config_prod.json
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
echo "Retain release symbols in $symbols"
