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
    sed -i 's@enabled=0@enabled=1@g' /etc/yum.repos.d/nvidia-container-toolkit.repo /etc/yum.repos.d/negativo17-fedora-nvidia.repo 2>/dev/null || true && \
    KMOD_RPM="$(ls /tmp/akmods-rpms/kmods/kmod-nvidia-*.rpm | head -n 1)" && \
    AKMODS_KERNEL="$(rpm -qp --queryformat '%{VERSION}-%{RELEASE}.%{ARCH}' "${KMOD_RPM}" | sed -E 's/^.*-([0-9]+\.[0-9]+\.[0-9]+-[0-9]+\.[^.]+)$/\1/')" && \
    CURRENT_KERNEL="$(rpm -q --queryformat '%{VERSION}-%{RELEASE}.%{ARCH}' kernel-core)" && \
    if [ "${CURRENT_KERNEL}" != "${AKMODS_KERNEL}" ]; then \
        dnf5 install -y --allowerasing \
            "https://kojipkgs.fedoraproject.org/packages/kernel/$(echo ${AKMODS_KERNEL} | cut -d'-' -f1)/$(echo ${AKMODS_KERNEL} | cut -d'-' -f2 | sed 's/\.[^.]*$//')/$(uname -m)/kernel-core-${AKMODS_KERNEL}.rpm" \
            "https://kojipkgs.fedoraproject.org/packages/kernel/$(echo ${AKMODS_KERNEL} | cut -d'-' -f1)/$(echo ${AKMODS_KERNEL} | cut -d'-' -f2 | sed 's/\.[^.]*$//')/$(uname -m)/kernel-modules-${AKMODS_KERNEL}.rpm" \
            "https://kojipkgs.fedoraproject.org/packages/kernel/$(echo ${AKMODS_KERNEL} | cut -d'-' -f1)/$(echo ${AKMODS_KERNEL} | cut -d'-' -f2 | sed 's/\.[^.]*$//')/$(uname -m)/kernel-modules-core-${AKMODS_KERNEL}.rpm" && \
        dnf5 remove -y \
            "kernel-core-${CURRENT_KERNEL}" \
            "kernel-modules-${CURRENT_KERNEL}" \
            "kernel-modules-core-${CURRENT_KERNEL}"; \
    fi && \
    dnf5 install -y \
        "${KMOD_RPM}" \
        nvidia-driver \
        nvidia-driver-cuda \
        nvidia-container-toolkit && \
    dnf5 versionlock add kernel kernel-core kernel-modules kernel-modules-core || true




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
