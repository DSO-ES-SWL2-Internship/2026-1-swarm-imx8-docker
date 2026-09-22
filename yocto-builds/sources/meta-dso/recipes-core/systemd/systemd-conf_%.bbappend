FILESEXTRAPATHS:prepend := "${THISDIR}/files:"
SRC_URI += "file://mlan0.network"

do_install:append() {
    install -D -m0644 ${UNPACKDIR}/mlan0.network ${D}${systemd_unitdir}/network/25-mlan0.network
}

FILES:${PN} += "${systemd_unitdir}/network/25-mlan0.network"
