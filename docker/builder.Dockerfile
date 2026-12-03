FROM voidlinux/voidlinux-musl:latest

RUN printf '%s\n' \
        'repository=https://repo-default.voidlinux.org/current/musl' \
        > /etc/xbps.d/00-repository-main.conf \
    && xbps-install -S \
    && xbps-install -Syu xbps -y \
    && xbps-install -Syu -y \
    && xbps-install -y base-devel bash git curl tar xz

ENV XBPS_ALLOW_CHROOT_BREAKOUT=1
