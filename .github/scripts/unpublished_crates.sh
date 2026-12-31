#!/usr/bin/env bash
# Print the workspace crates whose current version is not on crates.io.
#
# A crate that has never been published makes this fail, because its first
# version cannot be published with Trusted Publishing.

set -euo pipefail

cargo metadata --format-version 1 --no-deps --locked \
  | jq --raw-output '.packages[] | "\(.name) \(.version)"' \
  | while read -r crate version; do
    # Sparse index path for names of four or more characters.
    index=$(curl --fail --silent --show-error --location --retry 3 \
      "https://index.crates.io/${crate:0:2}/${crate:2:2}/$crate")
    published=$(jq --slurp --arg version "$version" \
      'any(.[]; .vers == $version)' <<< "$index")
    if [[ "$published" == false ]]; then
      echo "$crate"
    fi
  done
