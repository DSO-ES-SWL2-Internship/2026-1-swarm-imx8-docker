FILESEXTRAPATHS:prepend := "${THISDIR}/files:"
SRC_URI += "file://bashrc file://profile"

do_install:append() {
    # ROOT_HOME is base-files' own variable for wherever root's home dir actually is on this
    # distro. Deliberately not /etc/skel -- skel is only copied when a *new* user account is
    # created, and root already exists by the time this task runs, so files dropped in skel
    # alone would never reach it.
    install -m 0644 ${UNPACKDIR}/bashrc ${D}${ROOT_HOME}/.bashrc
    install -m 0644 ${UNPACKDIR}/profile ${D}${ROOT_HOME}/.profile
}

FILES:${PN} += "${ROOT_HOME}/.bashrc ${ROOT_HOME}/.profile"
