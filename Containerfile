ARG FEDORA_VERSION=45

# Allow build scripts to be referenced without being copied into the final image
FROM scratch AS ctx
COPY build_files /
COPY system_files /system_files

FROM ghcr.io/ublue-os/akmods-nvidia-lts:main-${FEDORA_VERSION} AS akmods
FROM quay.io/fedora/fedora-bootc:${FEDORA_VERSION}

RUN --mount=type=bind,from=akmods,src=/rpms,dst=/tmp/akmods-rpms \
    set -euxo pipefail && \
    dnf5 install -y /tmp/akmods-rpms/ublue-os/ublue-os-nvidia-addons-*.rpm && \
    KMOD_RPM="$(ls /tmp/akmods-rpms/kmods/kmod-nvidia-*.rpm | head -n 1)" && \
    AKMODS_KERNEL="$(basename "${KMOD_RPM}" | sed -E 's/^kmod-nvidia-([0-9]+\.[0-9]+\.[0-9]+-[0-9]+\.[^-]+)-.*/\1/')" && \
    DRIVER_VERSION="$(basename "${KMOD_RPM}" | sed -E 's/^kmod-nvidia-[0-9]+\.[0-9]+\.[0-9]+-[0-9]+\.[^-]+-([0-9]+\.[0-9]+(\.[0-9]+)?).*/\1/')" && \
    CURRENT_KERNEL="$(rpm -q --queryformat '%{VERSION}-%{RELEASE}.%{ARCH}' kernel-core)" && \
    if [ "${CURRENT_KERNEL}" != "${AKMODS_KERNEL}" ]; then \
        dnf5 install -y \
            "kernel-core-${AKMODS_KERNEL}" \
            "kernel-modules-${AKMODS_KERNEL}" \
            "kernel-modules-core-${AKMODS_KERNEL}" && \
        dnf5 remove -y \
            "kernel-core-${CURRENT_KERNEL}" \
            "kernel-modules-${CURRENT_KERNEL}" \
            "kernel-modules-core-${CURRENT_KERNEL}"; \
    fi && \
    dnf5 install -y \
        --enablerepo='*nvidia*' \
        "${KMOD_RPM}" \
        "nvidia-driver-*${DRIVER_VERSION}*" \
        "nvidia-driver-cuda-*${DRIVER_VERSION}*" \
        "nvidia-driver-libs-*${DRIVER_VERSION}*" \
        "nvidia-driver-cuda-libs-*${DRIVER_VERSION}*" \
        "nvidia-persistenced-*${DRIVER_VERSION}*" \
        "nvidia-settings-*${DRIVER_VERSION}*" \
        nvidia-container-toolkit && \
    if [ -f /usr/share/selinux/packages/nvidia-container.pp ]; then \
        semodule --verbose --install /usr/share/selinux/packages/nvidia-container.pp; \
    fi





### MODIFICATIONS
## make modifications desired in your image and install packages by modifying the build.sh script
## the following RUN directive does all the things required to run "build.sh" as recommended.

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache \
    --mount=type=cache,dst=/var/log \
    --mount=type=tmpfs,dst=/tmp \
    /ctx/build.sh

### LINTING
## Verify final image and contents are correct.
RUN bootc container lint
