# U-Boot defaults for the M7 + Wi-Fi image.
#
# 1. Default device tree.
#    The board's defconfig boots imx8mp-evk.dtb. That tree has no PCIe, so no Wi-Fi.
#    NXP's imx8mp-evk-pcie.dtb adds PCIe (an overlay), but imx8mp-evk-rpmsg.dtb, the tree
#    with the Cortex-M7 and its shared memory, does not have it. We need both, so the
#    kernel patch in recipes-kernel/linux builds imx8mp-evk-rpmsg-pcie.dtb, and the first
#    sed makes it the default.
#
# 2. Kernel options for the M7.
#    Linux switches off clocks and power domains that it thinks nobody uses, about 4 s
#    after boot. It does not know the M7 uses some of them. Without the two options below,
#    an M7 started by U-Boot stopped after a few seconds, and starting the M7 from Linux
#    froze the board. The board's U-Boot environment builds the kernel command line as
#    "${jh_clk} ${mcore_clk} console=... root=...", but never sets mcore_clk. The second
#    sed adds a default for it, right after the line that defines prepare_mcore.
#
# Both seds change U-Boot's compiled-in default environment, not the environment that is
# saved on the SD card. The saved environment (made by `saveenv`) overrides the defaults.
# A card that already holds one keeps the old values until you run `env default -a` and
# `saveenv` in U-Boot, or write a fresh image.
#
# The seds run in do_configure:prepend(), before the recipe's own do_configure calls
# `make imx8mp_evk_defconfig`, so the changed values are read into the real build.
# Checked against the exact revision this recipe fetches: both patterns match once.
# If do_configure ever runs twice on the same tree, the second sed adds a duplicate
# mcore_clk line. It has the same value, so it does no harm.
do_configure:prepend() {
    sed -i 's/CONFIG_DEFAULT_FDT_FILE="imx8mp-evk.dtb"/CONFIG_DEFAULT_FDT_FILE="imx8mp-evk-rpmsg-pcie.dtb"/' ${S}/configs/imx8mp_evk_defconfig
    sed -i '/^prepare_mcore=/a mcore_clk=clk_ignore_unused pd_ignore_unused' ${S}/board/nxp/imx8mp_evk/imx8mp_evk.env
}
