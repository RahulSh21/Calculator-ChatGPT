#!/bin/sh
set -eu

destination="$1"
temporary_dir=$(mktemp -d)
trap 'rm -rf "$temporary_dir"' EXIT
archive="$temporary_dir/LatinOCRResources.bundle.zip"
url="https://github.com/d-date/google-mlkit-swiftpm/releases/download/9.0.3/LatinOCRResources.bundle.zip"
checksum=c790283599f67708c06fd93de61d96823ce2ad984ad00bfda5922afda0861758

/usr/bin/curl --fail --silent --show-error --location --retry 2 --max-time 120 \
  --output "$archive" "$url"
echo "$checksum  $archive" | /usr/bin/shasum -a 256 -c -
/usr/bin/ditto -x -k "$archive" "$temporary_dir"
test -d "$temporary_dir/LatinOCRResources.bundle"
mkdir -p "$destination"
/usr/bin/ditto "$temporary_dir/LatinOCRResources.bundle" \
  "$destination/LatinOCRResources.bundle"
