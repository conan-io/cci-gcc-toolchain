#!/usr/bin/env bash
#
# Build the GCC 13 toolchain image from the Dockerfile next to this script and
# package the resulting toolchain (compiler + baked-in sysroot) as a tarball
# in the current working directory:
#
#     ./build_tarball.sh            ->  ./gcc13-<YYYYMMDD>.tar.xz
#
# The tarball is named after the build date (e.g. gcc13-20261215.tar.xz) and the
# same date is embedded in the compiler's version string (--with-pkgversion,
# "cci-gcc13.4-20261215") through the CCI_BUILD_DATE build argument. The
# toolchain is installed under /opt/cci/gcc13 in the image. The archive
# contents are relative to that prefix and must be extracted to it:
#
#     sudo mkdir -p /opt/cci/gcc13
#     sudo tar -xJf gcc13-<YYYYMMDD>.tar.xz -C /opt/cci/gcc13
#
# Optional environment variables:
#     DOCKER_PLATFORM   platform to build for (default: linux/amd64; the
#                       toolchain targets x86_64, so this also applies on
#                       arm64 hosts, where the build runs emulated and is slow)
#     IMAGE_TAG         tag for the built image (default: cci-gcc13:<YYYYMMDD>)
#     BUILD_DATE        YYYYMMDD used for the tarball name and the compiler version
#                       string (default: today's date)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOCKERFILE="${SCRIPT_DIR}/Dockerfile"

# Install prefix inside the image; must match the Dockerfile and toolchain.config
PREFIX="/opt/cci/gcc13"
if ! grep -q "COPY --from=sysroot-builder ${PREFIX} ${PREFIX}" "${DOCKERFILE}"; then
    echo "error: ${DOCKERFILE} does not install the toolchain under ${PREFIX}" >&2
    exit 1
fi

DATE="${BUILD_DATE:-$(date +%Y%m%d)}"
NAME="gcc13-${DATE}"
PLATFORM="${DOCKER_PLATFORM:-linux/amd64}"
IMAGE_TAG="${IMAGE_TAG:-cci-gcc13:${DATE}}"
OUTPUT="${PWD}/${NAME}.tar.xz"

echo "==> Building ${IMAGE_TAG} (${PLATFORM}) from ${SCRIPT_DIR}"
docker build --platform "${PLATFORM}" --build-arg "CCI_BUILD_DATE=${DATE}" \
    -t "${IMAGE_TAG}" -f "${DOCKERFILE}" "${SCRIPT_DIR}"

echo "==> Packaging ${PREFIX} into ${OUTPUT}"
# Stream the archive out of a throwaway container; write to a temporary file
# first so that a failure never leaves a truncated tarball behind.
TMP_OUTPUT="${OUTPUT}.partial"
trap 'rm -f "${TMP_OUTPUT}"' EXIT
docker run --rm --platform "${PLATFORM}" "${IMAGE_TAG}" \
    tar -cJf - -C "${PREFIX}" . > "${TMP_OUTPUT}"
mv "${TMP_OUTPUT}" "${OUTPUT}"
trap - EXIT

echo "==> Done: ${OUTPUT} ($(du -h "${OUTPUT}" | cut -f1))"
