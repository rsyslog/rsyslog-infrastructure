#! /bin/bash
echo check buildenv
source "$RSI_SCRIPTS/load-env.sh"

# Support custom branch
GITBRANCH=${1:-"main"}
echo Get DAILY TARBALL for RSYSLOG branch $GITBRANCH

CUSTOMBUILD=${2:-""}

# Prepend an underscore if CUSTOMBUILD is not empty
if [ -n "$CUSTOMBUILD" ]; then
    CUSTOMBUILD="_$CUSTOMBUILD"
fi
echo CUSTOMBUILD if any: $CUSTOMBUILD

cd $INFRAHOME/repo/rsyslog
git reset --hard
git pull --all

echo pre checkout branch $GITBRANCH
git checkout -f $GITBRANCH
if [ $? -ne 0 ]; then
    git pull |& mutt -s "rsyslog tarball: git checkout failed!" $RS_NOTIFY_EMAIL
    exit 1
fi
echo pre pull
git pull
if [ $? -ne 0 ]; then
    git pull |& mutt -s "rsyslog tarball: git pull failed!" $RS_NOTIFY_EMAIL
    exit 1
fi

# rm existing archives (ok if none match)
rm -f *.tar.gz

if [ -n "${RSYSLOG_DAILY_CALENDAR_VERSION:-}" ]; then
    sha="$(git rev-parse --verify HEAD)" || exit 1
    if [ -n "${RSYSLOG_DAILY_STATE:-}" ] && [ -f "$RSYSLOG_DAILY_STATE" ]; then
        read -r previous_sha previous_version < "$RSYSLOG_DAILY_STATE" || exit 1
        if [ "$sha" = "$previous_sha" ]; then
            echo "No rsyslog source change since $previous_version; skipping daily"
            exit 3
        fi
        if ! dpkg --compare-versions "$RSYSLOG_DAILY_CALENDAR_VERSION" gt "$previous_version"; then
            echo "ERROR: next rsyslog daily must be newer than $previous_version" >&2
            exit 1
        fi
    fi
    if [ "${RSYSLOG_DAILY_BUILD_DATE:-}" != "$(TZ=Europe/Berlin date +%F)" ]; then
        echo "ERROR: rsyslog source preparation crossed local midnight; no daily tarball" >&2
        exit 1
    fi
    if [ -n "$CUSTOMBUILD" ] ||
       ! "$RSI_SCRIPTS/stamp_rsyslog_daily_version.sh" "$RSYSLOG_DAILY_CALENDAR_VERSION" configure.ac; then
        echo "ERROR: cannot stamp the rsyslog daily build; refusing fallback" >&2
        exit 1
    fi
    # Keep the repository copy unchanged even when configure or make dist fails.
    trap 'git restore --worktree -- configure.ac' EXIT
else
    # Historical versioning for non-production/experimental builds only.
    sed -i s/\\.daily\]/\\.`git log --pretty=format:'%H' -n 1|cut -c 1-12`$CUSTOMBUILD\]/g configure.ac
fi

# We need to add tar-ustar to AM_INIT_AUTOMAKE! Fixed error with "tar: file name is too long (max 99)"
# (No-op on current main: uses tar-pax; kept for older branches.)
sed -i 's/AM_INIT_AUTOMAKE(\[subdir-objects\])/AM_INIT_AUTOMAKE([subdir-objects 1.9 tar-ustar])/g' configure.ac

echo pre configure
if ! $RSI_SCRIPTS/rsyslog_configure.sh; then
    echo "rsyslog autoreconf/configure failed" | mutt -s "rsyslog tarball: configure failed" $RS_NOTIFY_EMAIL
    exit 1
fi

# work-around fix permissions
# TODO: how to handle script abort? Any way to avoid this work-around here?
chmod -R g+w .
chgrp -R infrastructure .
# end work-around

echo trying make dist
rm -f *.tar.gz

make clean
if ! make dist V=1 > /tmp/rsyslog_dist.log 2>&1; then
    mutt -s "rsyslog tarball: make dist failed" $RS_NOTIFY_EMAIL < /tmp/rsyslog_dist.log
    exit 1
fi
#
# now update tarball on rsyslog.com
TARFILE=`ls *.tar.gz`
if [ -n "${RSYSLOG_DAILY_CALENDAR_VERSION:-}" ]; then
    expected="rsyslog-${RSYSLOG_DAILY_CALENDAR_VERSION}"
    if [ "$TARFILE" != "$expected.tar.gz" ] ||
       ! stamped="$(tar -xOf "$TARFILE" "$expected/.tarball-version")" ||
       [ "$stamped" != "$RSYSLOG_DAILY_CALENDAR_VERSION" ]; then
        echo "ERROR: refusing incorrectly versioned rsyslog tarball" >&2
        exit 1
    fi
fi
echo tarfile for upload: $TARFILE
# TODO: we need to copy this file inside the local file system once we
# know where this will be
#scp -p $TARFILE download.rsyslog.com:/home/adisconweb/www/wordpress-mu/wp-content/blogs.dir/11/files/download/rsyslog/rsyslog-daily.tar.gz

# reset version number changes
git checkout -f $GITBRANCH
