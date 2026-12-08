#!/bin/bash
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail

version="${1:?expected 8.YYMM.D}"
file="${2:?expected configure.ac}"
if [ ! -f "$file" ] || [ -L "$file" ]; then
    echo "ERROR: expected a regular configure.ac file" >&2
    exit 1
fi
if ! [[ "$version" =~ ^8\.([0-9]{2})(0[1-9]|1[0-2])\.([1-9]|[12][0-9]|3[01])$ ]]; then
    echo "ERROR: invalid rsyslog daily version: $version" >&2
    exit 1
fi
yy="${BASH_REMATCH[1]}"
mm="${BASH_REMATCH[2]}"
day="${BASH_REMATCH[3]}"
date -u -d "20$yy-$mm-$(printf '%02d' "$day")" +%F >/dev/null
for field in 'AC_INIT\(\[rsyslog\]' 'AC_DEFINE\(VERSION_YEAR,' 'AC_DEFINE\(VERSION_MONTH,'; do
    if [ "$(grep -Ec "^${field}" "$file")" -ne 1 ]; then
        echo "ERROR: configure.ac is missing exactly one $field" >&2
        exit 1
    fi
done
# This path is a disposable build checkout, never a Git commit.
sed -Ei \
    -e "s/^(AC_INIT\(\[rsyslog\],\[)[^]]+(\],)/\1${version}\2/" \
    -e "s/^(AC_DEFINE\(VERSION_YEAR,[[:space:]]*)[0-9]+(,)/\1$((10#$yy))\2/" \
    -e "s/^(AC_DEFINE\(VERSION_MONTH,[[:space:]]*)[0-9]+(,)/\1$((10#$mm))\2/" "$file"
grep -Fq "AC_INIT([rsyslog],[$version]," "$file"
