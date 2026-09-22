#!/bin/bash
set -e
source config.sh

if [ $# -eq 0 ]; then
    echo "Usage: ./docker-run.sh VERSION [COMMAND]"
    echo "Example: ./docker-run.sh 6.18.2-1.0.0"
    echo "Example: ./docker-run.sh 6.18.2-1.0.0 yocto-build.sh"
    echo ""
    echo "Available versions:"
    grep -v "^#" versions.txt | grep -v "^$" | awk '{printf "  %-20s Ubuntu %-6s %s\n", $1, $2, $3}'
    exit 0
fi

INPUT_VERSION=$1
COMMAND=${2:-bash}

# Parse version config
parse_version_config "$INPUT_VERSION"
if [ $? -ne 0 ]; then
    echo "Failed to parse version configuration"
    exit 1
fi

# Set TAG and IMX_RELEASE after parsing
TAG="imx-docker:imx-${VERSION}"
IMX_RELEASE="imx-${VERSION}"

echo "Running container for i.MX ${VERSION}"
echo "  Tag:      ${TAG}"
echo "  Branch:   ${BRANCH}"
echo "  Manifest: ${MANIFEST}"
echo "  Machine:  ${MACHINE}"
echo "  Distro:   ${DISTRO}"
echo "  Images:   ${IMAGES}"
echo "  Workdir:   ${DOCKER_WORKDIR}"
echo ""

# Build volume mount arguments for SSH and Git config if they exist
VOLUME_MOUNTS="--volume ${DOCKER_WORKDIR}:${DOCKER_WORKDIR}"

if [ -d "${HOME}/.ssh" ]; then
    VOLUME_MOUNTS="${VOLUME_MOUNTS} --volume ${HOME}/.ssh:${HOME}/.ssh:ro"
fi

# Mounted to a *different* path, read-only, then copied onto the real ${HOME}/.gitconfig path
# inside the container at startup (see GITCONFIG_SETUP, used in the docker run command below)
# -- NOT mounted directly at
# ${HOME}/.gitconfig itself. Docker single-file bind mounts make that destination path an
# actual VFS mount point, and git's config writer does an atomic write (new temp file, then
# rename() over the target) -- renaming over an active mount point fails with "Device or
# resource busy" regardless of the mount's read/write flag, which is what onnxruntime's
# do_compile kept hitting (it needs a real `git config --global --add safe.directory ...` write
# to work around git's "dubious ownership" check for building pybind11). Copying the content
# onto a path that was never itself a mount point sidesteps this entirely -- from that point on
# it's a completely ordinary, freely-rewritable file for the life of the container.
GITCONFIG_SETUP=""
if [ -f "${HOME}/.gitconfig" ]; then
    VOLUME_MOUNTS="${VOLUME_MOUNTS} --volume ${HOME}/.gitconfig:${HOME}/.gitconfig.host-ro:ro"
    GITCONFIG_SETUP="cp ${HOME}/.gitconfig.host-ro ${HOME}/.gitconfig 2>/dev/null; "
fi

# Pass configuration as environment variables to container
# Ensure that it is using the host's network proxy
docker run -it --rm \
    --network host \
    ${VOLUME_MOUNTS} \
    --env VERSION=${VERSION} \
    --env BRANCH=${BRANCH} \
    --env MANIFEST=${MANIFEST} \
    --env MACHINE=${MACHINE} \
    --env DISTRO=${DISTRO} \
    --env IMAGES=${IMAGES} \
    --env REMOTE=${REMOTE} \
    --env DOCKER_WORKDIR=${DOCKER_WORKDIR} \
    ${TAG} \
    bash -c "${GITCONFIG_SETUP}exec ${COMMAND}"
