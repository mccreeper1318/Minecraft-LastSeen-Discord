#!/usr/bin/env bash
# Shared by release publication and the non-publishing CI packaging check.
set -euo pipefail

resolve_release_version() {
    local base_version="$1" tag_version="${2#v}" escaped_base_version
    escaped_base_version="${base_version//./\\.}"

    if [[ "$tag_version" == "$base_version" ]]; then
        printf '%s\n' "$base_version"
    elif [[ "$tag_version" =~ ^${escaped_base_version}-[0-9A-Za-z-]+(\.[0-9A-Za-z-]+)*$ ]]; then
        printf '%s\n' "$tag_version"
    else
        echo "Release tag $2 does not match project base version $base_version." >&2
        return 1
    fi
}

if [[ "${1:-}" == "--resolve-tag" && "$#" -eq 3 ]]; then
    resolve_release_version "$2" "$3"
    exit
fi
if [[ "$#" -ne 1 ]]; then
    echo "Usage: $0 RELEASE_TAG (or --resolve-tag BASE_VERSION RELEASE_TAG)" >&2
    exit 2
fi

BASE_VERSION="$(./gradlew -q printVersion)"
RELEASE_VERSION="$(resolve_release_version "$BASE_VERSION" "$1")"

# Change the effective build version only for this invocation. The working
# tree always returns to its base version, including after a failed build.
if [[ "$RELEASE_VERSION" != "$BASE_VERSION" ]]; then
    BACKUP="$(mktemp)"
    cp build.gradle.kts "$BACKUP"
    trap 'cp "$BACKUP" build.gradle.kts; rm -f "$BACKUP"' EXIT

    python3 - "$BASE_VERSION" "$RELEASE_VERSION" <<'PY'
from pathlib import Path
import re
import sys

base_version, release_version = sys.argv[1:3]
path = Path("build.gradle.kts")
source = path.read_text(encoding="utf-8")
pattern = rf'(?m)^version[ \t]*=[ \t]*"{re.escape(base_version)}"[ \t]*$'
replacement = f'version = "{release_version}"'
updated, count = re.subn(pattern, replacement, source)
if count != 1:
    raise SystemExit(f"Could not apply prerelease version {release_version} to build.gradle.kts.")
path.write_text(updated, encoding="utf-8")
PY
fi

EFFECTIVE_VERSION="$(./gradlew -q printVersion)"
if [[ "$EFFECTIVE_VERSION" != "$RELEASE_VERSION" ]]; then
    echo "Release version resolved to $EFFECTIVE_VERSION, expected $RELEASE_VERSION." >&2
    exit 1
fi

./gradlew clean test build
EXPECTED_JAR="build/libs/lastseen-discord-${RELEASE_VERSION}.jar"
if [[ ! -f "$EXPECTED_JAR" ]]; then
    echo "Expected plugin artifact $EXPECTED_JAR was not produced." >&2
    exit 1
fi

mapfile -t JARS < <(find build/libs -maxdepth 1 -type f -name '*.jar' -print)
if [[ "${#JARS[@]}" -ne 1 ]]; then
    echo "Expected exactly one release JAR, found ${#JARS[@]}." >&2
    exit 1
fi

# Check the actual packaged metadata and bytecode, not just the filename.
python3 - "$EXPECTED_JAR" "$RELEASE_VERSION" <<'PY'
import re
import sys
from zipfile import ZipFile

jar, version = sys.argv[1:]
with ZipFile(jar) as archive:
    metadata = archive.read("plugin.yml").decode("utf-8")
    for key, expected in (("version", version), ("api-version", "26.3")):
        values = re.findall(rf"(?m)^{key}:[ \t]*(.*)$", metadata)
        if len(values) != 1 or values[0].strip().strip("'\"") != expected:
            raise SystemExit(f"Packaged {key} does not match expected {expected}.")

    main_class = archive.read("com/pinnaclesmp/lastseendiscord/LastSeenDiscordPlugin.class")
    if main_class[:4] != bytes.fromhex("cafebabe") or int.from_bytes(main_class[6:8], "big") != 69:
        raise SystemExit("Packaged plugin must target Java 25 (class file version 69).")
    if any(name.startswith(("org/bukkit/", "io/papermc/", "net/kyori/")) for name in archive.namelist()):
        raise SystemExit("Paper-provided API classes must not be bundled in the release JAR.")
print(f"Verified plugin version {version}, Paper API 26.3 and Java 25 bytecode.")
PY

CHECKSUM="$EXPECTED_JAR.sha256"
(
    cd build/libs
    sha256sum "$(basename "$EXPECTED_JAR")" > "$(basename "$CHECKSUM")"
    sha256sum --check "$(basename "$CHECKSUM")"
)

if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
    echo "jar=$EXPECTED_JAR" >> "$GITHUB_OUTPUT"
    echo "checksum=$CHECKSUM" >> "$GITHUB_OUTPUT"
fi
