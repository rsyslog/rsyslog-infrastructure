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

The production `daily-stable` route uses one UTC build date for the
rsyslog tarball and for every distro in the old PPA. The tracked
`configure.ac` is not committed; only the build checkout is stamped.
Deploy the compatible `rsyslog-pkg-ubuntu` consumer before this producer.
If the consumer cannot confirm compatibility, the production rsyslog
daily stops instead of falling back to cycle-based versioning.

An unchanged source commit is skipped after a successful signed upload
to all suites. An already allocated calendar version must not be used
for a different artifact. Failure must not advance the successful-source
state. Experimental builds and other projects retain their old scheme.
