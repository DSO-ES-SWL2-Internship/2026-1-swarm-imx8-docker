# mxsldr is an i.MX23/28 USB loader, so it is not needed for the i.MX8M Plus
# Its git server (source.denx.de) was down, which broke populate_sdk
# Removing it from the build to clean the build

RDEPENDS:${PN}:remove = "nativesdk-mxsldr"