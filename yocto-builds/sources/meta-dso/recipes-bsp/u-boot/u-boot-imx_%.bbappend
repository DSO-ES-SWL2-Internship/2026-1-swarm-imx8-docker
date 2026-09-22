# The board's own defconfig bakes in CONFIG_DEFAULT_FDT_FILE="imx8mp-evk.dtb" -- the PCIe
# controller node in the shared imx8mp.dtsi is status="disabled" by default, and only the
# separate imx8mp-evk-pcie.dtb overlay re-enables it. Since this is baked into U-Boot's own
# compiled-in default *environment* (not the SD card's persistent env storage, which is a
# separate thing entirely), it silently reverts to no-PCIe on every fresh flash regardless of
# any `setenv fdtfile ...; saveenv` done by hand on a previous SD card -- that manual fix never
# survives a reflash, since it's a property of the u-boot.bin binary being written each time,
# not something a reflash preserves. Patching the actual default at the source fixes it for
# good, no post-flash manual step ever needed again.
#
# ${S}/configs/imx8mp_evk_defconfig is confirmed (via direct inspection of the exact fetched
# SRCREV) to have this as a plain, unpatched upstream value -- no other patch touches this line,
# so this sed is safe and precise. Runs in do_configure:prepend(), i.e. before the recipe's own
# do_configure invokes `make imx8mp_evk_defconfig`, so the patched value is what actually gets
# read into the build's real .config.
do_configure:prepend() {
    sed -i 's/CONFIG_DEFAULT_FDT_FILE="imx8mp-evk.dtb"/CONFIG_DEFAULT_FDT_FILE="imx8mp-evk-pcie.dtb"/' ${S}/configs/imx8mp_evk_defconfig
}
