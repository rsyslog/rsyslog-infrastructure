This contains scripts for setting up the environment and other
purposes. Project-specific scripts (e.g. the Ubuntu packaging
scripts) are contained in the respective projects. This here
is more scripts used across several projects.

Scripts:

daily_tarball*  build the daily source tarballs, based on git
                main branches

Environment:

Copy scripts/.env.example to scripts/.env and fill in the local values.
The build scripts load that file through scripts/load-env.sh.
INFRAHOME must already be set. Do not commit scripts/.env.

Production rsyslog Daily PPA calendar versions
---------------------------------------------

The production `daily-stable` route uses one Europe/Berlin build date for the
rsyslog tarball and for every distro in the old PPA. The tracked
`configure.ac` is not committed; only the build checkout is stamped.
Deploy the compatible `rsyslog-pkg-ubuntu` consumer before this producer.
If the consumer cannot confirm compatibility, the production rsyslog
daily stops instead of falling back to cycle-based versioning.

An unchanged source commit is skipped after a successful signed upload
to all suites. An already allocated calendar version must not be used
for a different artifact. Failure must not advance the successful-source
state. Experimental builds and other projects retain their old scheme.

The version is the Europe/Berlin day on which the run starts.
`cron_starter.sh` fixes that day once and passes it on, so a build that
continues past midnight keeps its version and is never aborted for that
reason. rsyslog is built before the libraries. If another production
rsyslog daily still runs, the new one waits for it (up to two hours).

The production cron starts at 23:30 Europe/Berlin. An Etc/UTC cron host
uses both UTC slots and tests the local hour in the crontab, which only
selects the slot. The `timeout` there is only meant to end a hung run, so
keep it far above the normal build time:

    30 21,22 * * * test "$(TZ=Europe/Berlin date +\%H)" = 23 && timeout --kill-after=20m 20h <scripts>/cron_starter.sh
