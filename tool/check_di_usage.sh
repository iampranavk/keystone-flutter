#!/usr/bin/env bash
# Keeps Keystone DI-agnostic: get_it may only be used in the composition root.
set -euo pipefail

violations=$(grep -rl "package:get_it" lib --include='*.dart' \
  | grep -v -e "lib/app/di/" -e "lib/main.dart" || true)

if [ -n "$violations" ]; then
  echo "get_it must only be used in lib/app/di/ or lib/main.dart:"
  echo "$violations"
  exit 1
fi

echo "DI check passed: get_it is confined to the composition root."