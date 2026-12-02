#!/usr/bin/env bash
# Models Codex offers now (`codex debug models`), joined with the catalog.
# Usage: models.sh [--rated] [regex]
set -u
. "$(dirname "$(readlink -f "$0")")/lib.sh"
need codex
codex debug models 2>/dev/null | jq -r '.models[] | select(.visibility == "list") | .slug' | catalog_table "$@"
