#!/usr/bin/env bash
set -euo pipefail

bridge_dir=$(CDPATH= cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)

if ! temp_root=$(CDPATH= cd -P -- "${TMPDIR:-/tmp}" && pwd -P) ||
    ! cache_dir=$(mktemp -d -- "$temp_root/founder-os-nuget-http.XXXXXXXX"); then
    printf '%s\n' 'NuGet HTTP önbelleği için geçici dizin oluşturulamadı.' >&2
    exit 1
fi

trap 'rm -rf -- "$cache_dir"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

if ! : > "$cache_dir/.write-test"; then
    printf '%s\n' 'Geçici NuGet HTTP önbelleğine yazılamadı.' >&2
    exit 1
fi

cd -- "$bridge_dir"
# MSBuild also reads TMPDIR after the working directory changes.
TMPDIR="$temp_root" NUGET_HTTP_CACHE_PATH="$cache_dir" \
    dotnet restore FounderOs.Bridge.sln --locked-mode --force-evaluate -warnaserror
