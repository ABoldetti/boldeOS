# Allow build scripts to be referenced without being copied into the final image
FROM scratch AS ctx
COPY build_files /
COPY system_files /system_files

ARG FEDORA_VERSION=45

FROM ghcr.io/ublue-os/akmods-nvidia-lts:main-${FEDORA_VERSION} AS akmods
FROM quay.io/fedora/fedora-bootc:${FEDORA_VERSION}

RUN --mount=type=bind,from=akmods,src=/rpms,dst=/tmp/akmods-rpms \
    dnf5 install -y /tmp/akmods-rpms/ublue-os/ublue-os-nvidia-addons-*.rpm && \
    sed -i '0,/enabled=0/{s/enabled=0/enabled=1/}' /etc/yum.repos.d/negativo17-fedora-nvidia.repo && \
    sed -i '0,/enabled=0/{s/enabled=0/enabled=1/}' /etc/yum.repos.d/nvidia-container-toolkit.repo && \
    KERNEL_VERSION="$(rpm -q --queryformat '%{VERSION}-%{RELEASE}.%{ARCH}' kernel)" && \
    dnf5 install -y \
        /tmp/akmods-rpms/kmods/kmod-nvidia-${KERNEL_VERSION}-*.rpm \
        nvidia-driver \
        nvidia-driver-cuda \
        nvidia-settings \
        nvidia-container-toolkit && \
    sed -i 's@enabled=1@enabled=0@g' /etc/yum.repos.d/negativo17-fedora-nvidia.repo && \
    sed -i 's@enabled=1@enabled=0@g' /etc/yum.repos.d/nvidia-container-toolkit.repo && \
    semodule --verbose --install /usr/share/selinux/packages/nvidia-container.pp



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
