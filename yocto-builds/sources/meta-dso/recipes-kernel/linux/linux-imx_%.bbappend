FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

# Add links to mwifiex and combined device tree files
SRC_URI += "file://mwifiex.cfg \
            file://firmware-fallback.cfg \
            file://0001-arm64-dts-imx8mp-evk-add-rpmsg-pcie-dtb.patch"
