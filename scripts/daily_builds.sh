#! /bin/bash
source "$RSI_SCRIPTS/load-env.sh"

# Set commandline args for auto_daily
# $1 projects, $2 PPA, $3 debian packaging branch, $4 git source branch (optional)
PROJECTS=${1:-"libestr liblogging libfastjson liblognorm librelp rsyslog"}
PPAREPO=${2:-"daily-stable"}
PPABRANCH=${3:-"v8-stable"}
GITBRANCH=${4:-""}

# The version names the Berlin calendar day on which the run started. Take the
# day once, before any work or waiting; the run may continue past midnight.
run_date="${RSYSLOG_DAILY_START_DATE:-$(TZ=Europe/Berlin date +%F)}"

# Return 0 if word $1 is in the space-separated list PROJECTS
project_in_list() {
	local needle=$1
	case " $PROJECTS " in
	*" $needle "*) return 0 ;;
	*) return 1 ;;
	esac
}

# we need to call different files for the subprojects. These are
# mostly identical, but have important small differences. At a later
# stage, we may want to unify this.
# $RSI_SCRIPTS/daily_tarball_libgt.sh
# $RSI_SCRIPTS/daily_tarball_libksi.sh
if project_in_list libestr; then
	$RSI_SCRIPTS/daily_tarball_libestr.sh $GITBRANCH
fi
if project_in_list liblogging; then
	$RSI_SCRIPTS/daily_tarball_liblogging.sh $GITBRANCH
fi
if project_in_list liblognorm; then
	$RSI_SCRIPTS/daily_tarball_liblognorm.sh $GITBRANCH
fi
if project_in_list libfastjson; then
	$RSI_SCRIPTS/daily_tarball_libfastjson.sh $GITBRANCH
fi
if project_in_list librelp; then
	$RSI_SCRIPTS/daily_tarball_librelp.sh $GITBRANCH
fi
if project_in_list rsyslog; then
    if [ "$PPAREPO" = "daily-stable" ]; then
        if [ -n "$GITBRANCH" ] && [ "$GITBRANCH" != main ]; then
            echo "ERROR: the production rsyslog daily uses main" >&2
            exit 1
        fi
        consumer="$INFRAHOME/repo/rsyslog-pkg-ubuntu/scripts/auto_daily_project.sh"
        if ! [ -f "$consumer" ] || ! grep -Fq -- '"--supports-calendar-daily"' "$consumer" ||
           ! "$consumer" --supports-calendar-daily; then
            echo "ERROR: install the calendar-aware PPA consumer first; stopping rsyslog daily" >&2
            exit 1
        fi
        # Hold the lock through source generation and all suite uploads.
        exec 9>"$INFRAHOME/.rsyslog-daily-calendar.lock" || exit 1
        # Another run may still be busy. Wait for it instead of dropping this
        # daily; give up only when that run is most likely hung.
        if ! flock -w "${RSYSLOG_DAILY_LOCK_WAIT:-7200}" 9; then
            echo "ERROR: another production rsyslog daily is still running" >&2
            exit 1
        fi
        day="$(TZ=Europe/Berlin date -d "$run_date" +%y%m.%-d)" || exit 1
        export RSYSLOG_DAILY_CALENDAR_VERSION="8.$day"
        export RSYSLOG_DAILY_STATE="$INFRAHOME/.rsyslog-daily-calendar-state"
        "$RSI_SCRIPTS/daily_tarball_rsyslog.sh" main
        result=$?
        if [ "$result" = 3 ]; then
            PROJECTS=" ${PROJECTS} "
            PROJECTS="${PROJECTS/ rsyslog / }"
        elif [ "$result" != 0 ]; then
            exit "$result"
        else
            calendar_source_sha="$(git -C "$INFRAHOME/repo/rsyslog" rev-parse --verify HEAD)" || exit 1
        fi
    else
        "$RSI_SCRIPTS/daily_tarball_rsyslog.sh" "$GITBRANCH" || exit 1
    fi
fi

# initiate package build
if [[ "$PROJECTS" =~ [^[:space:]] ]]; then
    "$INFRAHOME/repo/rsyslog-pkg-ubuntu/scripts/auto_daily.sh" "$PROJECTS" "$PPAREPO" "$PPABRANCH" || exit 1
fi

# Only remember a source SHA after the signing/upload path succeeded.
if [ -n "${calendar_source_sha:-}" ] && [ -n "${PACKAGE_SIGNING_KEY_ID:-}" ]; then
    state_tmp="$(mktemp "${RSYSLOG_DAILY_STATE}.XXXXXX")" || exit 1
    if ! printf '%s %s\n' "$calendar_source_sha" "$RSYSLOG_DAILY_CALENDAR_VERSION" > "$state_tmp" ||
       ! mv "$state_tmp" "$RSYSLOG_DAILY_STATE"; then
        rm -f "$state_tmp"
        exit 1
    fi
fi
