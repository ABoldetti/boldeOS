ARG FEDORA_VERSION=45

# Allow build scripts to be referenced without being copied into the final image
FROM scratch AS ctx
COPY build_files /
COPY system_files /system_files

FROM ghcr.io/ublue-os/akmods-nvidia-lts:main-${FEDORA_VERSION} AS akmods
FROM quay.io/fedora/fedora-bootc:${FEDORA_VERSION}

RUN --mount=type=bind,from=akmods,src=/rpms,dst=/tmp/akmods-rpms \
    mkdir -p /var/cache/rpms/ublue-os && \
    cp -r /tmp/akmods-rpms/* /var/cache/rpms/ && \
    /var/cache/rpms/ublue-os/nvidia-install.sh && \
    rm -rf /var/cache/rpms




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
