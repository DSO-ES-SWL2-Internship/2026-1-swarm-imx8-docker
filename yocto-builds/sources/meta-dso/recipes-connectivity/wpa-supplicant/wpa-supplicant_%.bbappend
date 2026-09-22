FILESEXTRAPATHS:prepend := "${THISDIR}/files:"
SRC_URI += "file://wpa_supplicant-mlan0.conf"

do_install:append() {
    install -d ${D}${sysconfdir}/wpa_supplicant
    install -m 0600 ${UNPACKDIR}/wpa_supplicant-mlan0.conf \
        ${D}${sysconfdir}/wpa_supplicant/wpa_supplicant-mlan0.conf
}

FILES:${PN} += "${sysconfdir}/wpa_supplicant/wpa_supplicant-mlan0.conf"

SYSTEMD_SERVICE:${PN} = "wpa_supplicant@mlan0.service"
SYSTEMD_AUTO_ENABLE:${PN} = "enable"
