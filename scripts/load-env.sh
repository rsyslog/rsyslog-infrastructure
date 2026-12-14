#!/bin/bash
# Load the packaging environment from scripts/.env.
# RSI_SCRIPTS must point at the directory that contains this file.
# INFRAHOME must already be set when .env refers to it.

if [ -z "${RSI_SCRIPTS:-}" ]; then
	echo "error: RSI_SCRIPTS is not set" >&2
	exit 1
fi

env_file="$RSI_SCRIPTS/.env"
if [ ! -f "$env_file" ]; then
	echo "error: $env_file not found" >&2
	echo "Copy $RSI_SCRIPTS/.env.example to $env_file and fill in the local values." >&2
	exit 1
fi

set -a
# shellcheck disable=SC1090
source "$env_file"
set +a
