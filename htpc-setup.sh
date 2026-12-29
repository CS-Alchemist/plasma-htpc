#!/bin/bash
#################################################
#                                               #
# SPDX-License-Identifier: MIT                  #
# Author: CS-Alchemist                          #
#                                               #
#################################################

# GIT-Repos
GITURL_KODI="https://github.com/xbmc/xbmc.git"
GITBRANCH_KODI="Piers"
KODI_BINARY_ADDONS=" \
    peripheral.joystick \
    pvr.iptvsimple \
    vfs.libarchive \
"

GITURL_LIBBLURAY="https://code.videolan.org/videolan/libbluray.git"
GITBRANCH_LIBBLURAY="1.5.2"

## WORKARROUND, since testing repo is not available
#JAVA_DEB_REPO=$(awk -F= '/^VERSION_CODENAME/{print$2}' /etc/os-release)
JAVA_DEB_REPO="trixie"

# Package List
APT_LIST_GENERAL=" \
    plasma-bigscreen \
    plasma-login-manager \
    flatpak \
    git \
    apt-transport-https \
    gpg \
    wget \
    linux-headers-amd64 \
    pipewire-audio \
    alsa-utils \
    libasound2-plugins \
    avahi-daemon \
    libnss-mdns \
    bluetooth \
    bluedevil \
    libspa-0.2-bluetooth \
    rfkill \
    firmware-linux-nonfree \
    joystick \
    pulseaudio-utils \
    xpadneo-dkms \
"

APT_LIST_KODIDEP=" \
    build-essential \
    cmake \
    ninja-build \
    meson \
    pkg-config \
    ccache \
    curl \
    gawk \
    gettext \
    autopoint \
    autoconf \
    automake \
    autotools-dev \
    libtool \
    nasm \
    gperf \
    swig \
    flatbuffers-compiler \
    libflatbuffers-dev \
    python3-dev \
    python3-minimal \
    python3-pil \
    nlohmann-json3-dev \
    unzip \
    zip \
    uuid-dev \
    zlib1g-dev \
    \
    libasound2-dev \
    libpipewire-0.3-dev \
    libpulse-dev \
    libavahi-client-dev \
    libavahi-common-dev \
    libbluetooth-dev \
    libdbus-1-dev \
    libudev-dev \
    libcec-dev \
    libcwiid-dev \
    libcrossguid-dev \
    \
    libass-dev \
    libarchive-dev \
    libbz2-dev \
    libcdio-dev \
    libcdio++-dev \
    libcurl4-openssl-dev \
    libenca-dev \
    libexiv2-dev \
    libflac-dev \
    libfontconfig-dev \
    libfmt-dev \
    libfreetype-dev \
    libfribidi-dev \
    libfstrcmp-dev \
    libgcrypt-dev \
    libgif-dev \
    libgpg-error-dev \
    libgtest-dev \
    libiso9660-dev \
    libjpeg-dev \
    liblcms2-dev \
    liblirc-dev \
    libltdl-dev \
    liblzo2-dev \
    libmicrohttpd-dev \
    default-libmysqlclient-dev \
    libnfs-dev \
    libogg-dev \
    libpcre2-dev \
    libplist-dev \
    libpng-dev \
    libshairplay-dev \
    libsmbclient-dev \
    libspdlog-dev \
    libsqlite3-dev \
    libssl-dev \
    libtag1-dev \
    libtiff-dev \
    libtinyxml-dev \
    libtinyxml2-dev \
    libunistring-dev \
    libvorbis-dev \
    \
    libegl-dev \
    libgles-dev \
    libgl-dev \
    libglew-dev \
    libglu1-mesa-dev \
    libdrm-dev \
    libva-dev \
    intel-media-va-driver \
    libvdpau-dev \
    libxkbcommon-dev \
    waylandpp-dev \
    wayland-protocols \
    \
    libxmu-dev \
    libxrandr-dev \
    libxt-dev \
    lsb-release
    \
    libxml2-dev \
    libudfread-dev \
    ant \
"

# Preconditions
error_handler() {
    echo "ERROR: execution of $0 failed"
    echo "returned $1 in line $2."

    # cleanup
    if [ -f "/tmp/kodios-user" ]; then
        rm /tmp/kodios-user
    fi

    exit 1
}
trap 'error_handler $? $LINENO' ERR

WORKDIR="$HOME/htpc-sources"

if [ ! -f "/tmp/kodios-user" ]; then
    echo "user=$USER" > /tmp/kodios-user
fi

## Ensure the script is running as root
if [[ "$EUID" -ne 0 ]]; then
    if command -v sudo >/dev/null 2>&1; then
        echo "This script requires root privileges. Trying to elevate using sudo..."
        exec sudo "$0" "$@"
    else
        echo "This script must be run as root. Please run with sudo." >&2
        sleep 10
        exit 1
    fi
fi

# MAIN
set -e

echo -e "\033[32mInstall Dependencies ...\033[0m"
apt-get update
apt-get install -y ${APT_LIST_GENERAL} ${APT_LIST_KODIDEP}
if [ ! -d "$WORKDIR" ]; then
    mkdir "$WORKDIR"
fi

cd "$WORKDIR"

## configure PLASMA
echo -e "\033[32mConfigure Plasma ...\033[0m"
KODIOS_USER=$(cut -d'=' -f 2 < /tmp/kodios-user)
rm /tmp/kodios-user
if [ ! -d "/etc/plasmalogin.conf.d/" ]; then
    mkdir /etc/plasmalogin.conf.d/
fi

cat << EOF > /etc/plasmalogin.conf.d/autologin.conf
[Autologin]
User=${KODIOS_USER}
Session=plasma-bigscreen-wayland.desktop
Relogin=true
EOF

## Setup JAVA8
echo -e "\033[32mSetup JAVA-8 ...\033[0m"
wget -qO - https://packages.adoptium.net/artifactory/api/gpg/key/public | gpg --dearmor | tee /etc/apt/trusted.gpg.d/adoptium.gpg > /dev/null
echo "deb https://packages.adoptium.net/artifactory/deb ${JAVA_DEB_REPO} main" | tee /etc/apt/sources.list.d/adoptium.list > /dev/null
apt-get update
apt-get -y install temurin-8-jdk
JAVA_HOME=/usr/lib/jvm/temurin-8-jdk-amd64
sed -i '/^JAVA_HOME=/d' /etc/environment
echo "JAVA_HOME=$JAVA_HOME" | tee -a /etc/environment > /dev/null

## Setup Libbluray
echo -e "\033[32mSetup libbluray ...\033[0m"
if [ -d "$WORKDIR/libbluray" ]; then
    rm -rf $WORKDIR/libbluray
fi

git clone ${GITURL_LIBBLURAY} -b ${GITBRANCH_LIBBLURAY}
cd "$WORKDIR"/libbluray
mkdir build && cd build
meson setup ..
ninja
ninja install
cd "$WORKDIR"
LIBBLURAY_CP=$(find /usr -name "libbluray-j2se-*" -print -quit)
sudo sed -i '/^LIBBLURAY_CP=/d' /etc/environment
echo "LIBBLURAY_CP=$LIBBLURAY_CP" | sudo tee -a /etc/environment > /dev/null

## Setup Kodi
echo -e "\033[32mSetup KODI ...\033[0m"
if [ -d "$WORKDIR/kodi" ]; then
    rm -rf $WORKDIR/kodi
fi

if [ -d "$WORKDIR/kodi-build" ]; then
    rm -rf $WORKDIR/kodi-build
fi

git clone ${GITURL_KODI} -b ${GITBRANCH_KODI} kodi
mkdir "$WORKDIR/kodi-build"
cd "$WORKDIR/kodi-build"
cmake ../kodi -DCMAKE_INSTALL_PREFIX=/usr/local \
                -DCORE_PLATFORM_NAME=wayland \
                -DAPP_RENDER_SYSTEM=gl \
                -DENABLE_INTERNAL_FFMPEG=ON \
                -DENABLE_INTERNAL_DAV1D=ON
cmake --build . -- -j"$(getconf _NPROCESSORS_ONLN)"
make install
cd "$WORKDIR"

## Setup Kodi Binary-Addons
echo -e "\033[32mSetup KODI Binary-Addons ...\033[0m"
if [ -d "$WORKDIR/kodi-build-addon" ]; then
    rm -rf $WORKDIR/kodi-build-addon
fi

mkdir "$WORKDIR/kodi-build-addon"
cd "$WORKDIR/kodi-build-addon"
cmake "../kodi/cmake/addons" \
  -DCMAKE_PREFIX_PATH=/usr/local \
  -DCMAKE_INSTALL_PREFIX=/usr/local \
  -DADDONS_TO_BUILD="${KODI_BINARY_ADDONS}"
cmake --build . -- -j"$(getconf _NPROCESSORS_ONLN)"
cmake --install .

cd "$HOME"

## Setup Steamlink
echo -e "\033[32mSetup SteamLink ...\033[0m"
flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak install -y flathub com.valvesoftware.SteamLink

set +e
