#!/usr/bin/env sh
set -e
APP=sonobuoy
MIRROR=https://github.com/vmware-tanzu/${APP}/releases/download

DIR=$(mktemp -d)
trap 'rm -rf "$DIR"' EXIT

dl() {
    local ver=$1
    local lchecksums=$2
    local os=$3
    local arch=$4
    local archive_type=${5:-tar.gz}
    local platform="${os}_${arch}"
    local file="${APP}_${ver}_${platform}.${archive_type}"
    local url="$MIRROR/v$ver/$file"
    local sum
    sum=$(awk -v f="$file" '{ n = $2; sub(/^[*]/, "", n); sub(/^.*\//, "", n); if (n == f) print $1 }' "$lchecksums")

    if ! printf '%s' "$sum" | grep -Eq '^[0-9a-f]{64}$';
    then
        echo "ERROR: no valid sha256 for ${file} in ${APP}_${ver}_checksums.txt" >&2
        exit 1
    fi

    printf "    # %s\n" "$url"
    printf "    %s: sha256:%s\n" "$platform" "$sum"
}

dl_ver() {
    local ver=$1
    local url="$MIRROR/v$ver/${APP}_${ver}_checksums.txt"
    local lchecksums="$DIR/${APP}_${ver}_checksums.txt"

    curl -fsSL --proto '=https' --tlsv1.2 -o "$lchecksums" "$url"

    printf "  # %s\n" "$url"
    printf "  '%s':\n" "$ver"

    dl "$ver" "$lchecksums" darwin amd64
    dl "$ver" "$lchecksums" darwin arm64
    dl "$ver" "$lchecksums" linux 386
    dl "$ver" "$lchecksums" linux amd64
    dl "$ver" "$lchecksums" linux arm64
    dl "$ver" "$lchecksums" linux ppc64le
    dl "$ver" "$lchecksums" linux s390x
    dl "$ver" "$lchecksums" windows 386
    dl "$ver" "$lchecksums" windows amd64
}

for v in "${@:-0.57.5}"
do
    dl_ver "$v"
done
