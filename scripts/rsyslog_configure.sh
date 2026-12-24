#!/bin/bash
# Bootstrap autotools in repo/rsyslog and run ./configure with the same
# minimal feature set as rsyslog/.github/scripts/debian_package_build.sh
# run_dist_build() (omitting make dist — daily_tarball_rsyslog.sh runs that).
# CWD must be the top of the rsyslog source tree.
set -e

: "${INFRAHOME:?INFRAHOME must be set}"
: "${RSI_SCRIPTS:?RSI_SCRIPTS must be set}"

# Ensure packaging env (PKG_CONFIG_PATH, etc.) when this script is invoked
# in isolation.
if [ -f "$RSI_SCRIPTS/config.sh" ]; then
	# shellcheck source=config.sh
	source "$RSI_SCRIPTS/config.sh"
fi

if [ ! -f ./configure.ac ]; then
	echo "rsyslog_configure.sh: not at top of rsyslog tree (no configure.ac)" >&2
	exit 1
fi

autoreconf -fvi

# Align with run_dist_build + local install prefix for self-built lib deps.
./configure --prefix="${INFRAHOME}/local" --enable-silent-rules \
	--disable-testbench \
	--disable-imdiag --disable-imdocker --disable-imfile \
	--disable-default-tests --disable-impstats \
	--disable-impstats-push --disable-imptcp \
	--disable-mmanon --disable-mmaudit --disable-mmfields \
	--disable-mmjsonparse --disable-mmpstrucdata \
	--disable-mmsequence --disable-mmutf8fix --disable-mail \
	--disable-omprog --disable-improg --disable-omruleset \
	--disable-omstdout --disable-omuxsock \
	--disable-pmaixforwardedfrom --disable-pmciscoios \
	--disable-pmcisconames --disable-pmlastmsg --disable-pmsnare \
	--disable-libgcrypt --disable-mmnormalize \
	--disable-omudpspoof --disable-relp --disable-mmsnmptrapd \
	--disable-gnutls --disable-usertools --disable-mysql \
	--disable-valgrind --disable-omjournal --enable-libsystemd \
	--disable-mmkubernetes --disable-imjournal \
	--disable-omkafka --disable-imkafka --disable-ommongodb \
	--disable-omrabbitmq --disable-journal-tests --disable-mmdarwin \
	--disable-helgrind --disable-uuid --disable-fmhttp
