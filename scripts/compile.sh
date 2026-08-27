#!/usr/bin/env bash
set -euo pipefail

out_dir=${1:-build}
mkdir -p "$out_dir"
solc --bin --abi --optimize -o "$out_dir" contracts/EventIndex.sol
printf 'artifacts written to %s\n' "$out_dir"
