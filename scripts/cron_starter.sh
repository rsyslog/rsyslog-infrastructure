#!/bin/bash

export INFRAHOME="/home/rs_infra"
export RSI_SCRIPTS="$INFRAHOME/repo/rsyslog-infrastructure/scripts"
export PPAREPO="daily-stable"
export PPABRANCH="v8-stable"
GITBRANCH="stable"
RSYSLOG_GITBRANCH="main"

# $RSI_SCRIPTS/daily_builds.sh [projects] [ppa] [debian-branch] [git-branch]
# Schedule the main project first, so library builds cannot push its start
# into the next Berlin calendar day. When invoked by cron, refuse late starts.
if [ "${RSYSLOG_DAILY_REQUIRE_WINDOW:-0}" = 1 ]; then
    local_start="$(TZ=Europe/Berlin date '+%F %H')" || exit 1
    if [ "${local_start#* }" != 23 ]; then
        echo "ERROR: production rsyslog daily must start before local midnight" >&2
        exit 1
    fi
    export RSYSLOG_DAILY_EXPECTED_DATE="${local_start% *}"
fi
$RSI_SCRIPTS/daily_builds.sh rsyslog $PPAREPO $PPABRANCH $RSYSLOG_GITBRANCH
rsyslog_status=$?
unset RSYSLOG_DAILY_EXPECTED_DATE

# Keep the existing library jobs and their version schemes.
$RSI_SCRIPTS/daily_builds.sh libfastjson $PPAREPO $PPABRANCH $GITBRANCH
$RSI_SCRIPTS/daily_builds.sh libestr $PPAREPO $PPABRANCH $GITBRANCH
$RSI_SCRIPTS/daily_builds.sh liblogging $PPAREPO $PPABRANCH $GITBRANCH
$RSI_SCRIPTS/daily_builds.sh liblognorm $PPAREPO $PPABRANCH $GITBRANCH
$RSI_SCRIPTS/daily_builds.sh librelp $PPAREPO $PPABRANCH $GITBRANCH
exit "$rsyslog_status"
