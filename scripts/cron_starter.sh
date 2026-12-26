#!/bin/bash

export INFRAHOME="/home/rs_infra"
export RSI_SCRIPTS="$INFRAHOME/repo/rsyslog-infrastructure/scripts"
export PPAREPO="daily-stable"
export PPABRANCH="v8-stable"
GITBRANCH="stable"
RSYSLOG_GITBRANCH="main"

# $RSI_SCRIPTS/daily_builds.sh [projects] [ppa] [debian-branch] [git-branch]
# The version is the Berlin calendar day on which this run starts. Fix it here,
# once: a run that continues past midnight keeps this day and is not aborted.
RSYSLOG_DAILY_START_DATE="$(TZ=Europe/Berlin date +%F)" || exit 1
export RSYSLOG_DAILY_START_DATE

# Build the main project first, so library builds do not delay it.
$RSI_SCRIPTS/daily_builds.sh rsyslog $PPAREPO $PPABRANCH $RSYSLOG_GITBRANCH
rsyslog_status=$?

# Keep the existing library jobs and their version schemes.
$RSI_SCRIPTS/daily_builds.sh libfastjson $PPAREPO $PPABRANCH $GITBRANCH
$RSI_SCRIPTS/daily_builds.sh libestr $PPAREPO $PPABRANCH $GITBRANCH
$RSI_SCRIPTS/daily_builds.sh liblogging $PPAREPO $PPABRANCH $GITBRANCH
$RSI_SCRIPTS/daily_builds.sh liblognorm $PPAREPO $PPABRANCH $GITBRANCH
$RSI_SCRIPTS/daily_builds.sh librelp $PPAREPO $PPABRANCH $GITBRANCH
exit "$rsyslog_status"
