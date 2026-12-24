#!/usr/bin/env bash
# Verify the actual release script in CI without creating or publishing a release.
set -euo pipefail

SCRIPT=".github/scripts/build-release.sh"
BASE_VERSION="$(./gradlew -q printVersion)"
BETA_VERSION="$BASE_VERSION-beta.1"

check_tag() {
    local actual
    actual="$(bash "$SCRIPT" --resolve-tag "$BASE_VERSION" "$1")"
    if [[ "$actual" != "$2" ]]; then
        echo "Tag $1 resolved to $actual, expected $2." >&2
        exit 1
    fi
}

check_tag "$BASE_VERSION" "$BASE_VERSION"
check_tag "v$BASE_VERSION" "$BASE_VERSION"
check_tag "$BETA_VERSION" "$BETA_VERSION"
check_tag "v$BETA_VERSION" "$BETA_VERSION"

for invalid_tag in "0.0.0" "v0.0.0-beta.1" "$BASE_VERSION-beta..1" "$BASE_VERSION-"; do
    if bash "$SCRIPT" --resolve-tag "$BASE_VERSION" "$invalid_tag"; then
        echo "Unexpectedly accepted invalid tag $invalid_tag." >&2
        exit 1
    fi
done

bash "$SCRIPT" "$BETA_VERSION"

# Verify project version restoration and the actual output from the shared script.
test "$(./gradlew -q printVersion)" = "$BASE_VERSION"
test -f "build/libs/lastseen-discord-$BETA_VERSION.jar"
test -f "build/libs/lastseen-discord-$BETA_VERSION.jar.sha256"
(
    cd build/libs
    sha256sum --check "lastseen-discord-$BETA_VERSION.jar.sha256"
)
echo "Release-tag checks and non-publishing beta packaging passed."
