#!/usr/bin/env bash
# Claude Code models from the catalog: the CLI has no command that lists them.
# An alias (fable, opus, sonnet, haiku) always resolves to the newest model of its family.
# Usage: models.sh [--rated] [regex]
set -u
. "$(dirname "$(readlink -f "$0")")/lib.sh"
NO_LIVE=1 catalog_table "$@" < /dev/null
