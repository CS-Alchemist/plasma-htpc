# Plasma HTPC

A Bash script that turns a Debian system into a home theater PC: **Plasma Bigscreen** with automatic login, **Kodi** (built from source) and **Steam Link** (Flatpak).

## What gets installed?

| Component | Source | Version |
|---|---|---|
| Plasma Bigscreen, Plasma Login Manager | APT | distribution default |
| PipeWire, ALSA, Avahi | APT | distribution default |
| Temurin JDK 8 | Adoptium APT repository (`trixie`) | 8 |
| libbluray | [VideoLAN Git](https://code.videolan.org/videolan/libbluray) | `1.5.2` |
| Kodi | [GitHub](https://github.com/xbmc/xbmc) | branch `Piers` |
| Steam Link | Flathub | latest |

Kodi is built for **Wayland** with **OpenGL** and internal FFmpeg and dav1d, then installed to `/usr/local`.

## Requirements

- Debian on **amd64** with package sources that provide `plasma-bigscreen` and `plasma-login-manager` (usually Testing or newer)
- Internet connection
- A regular user with `sudo` privileges
- Enough free disk space and time, as Kodi is compiled from source

## Installation

Run the script **as a regular user, without prefixing `sudo`**. It requests root privileges itself and records your username for automatic login first. If you start it with `sudo` or as `root`, automatic login is set up for `root`.

Reboot once the script has finished:

```bash
sudo reboot
```

## System changes

| Path | Content |
|---|---|
| `/etc/plasmalogin.conf.d/autologin.conf` | Automatic login to Plasma Bigscreen (Wayland) |
| `/etc/apt/sources.list.d/adoptium.list` | Adoptium repository |
| `/etc/apt/trusted.gpg.d/adoptium.gpg` | Repository signing key |
| `/etc/environment` | `JAVA_HOME` and `LIBBLURAY_CP` |
| `/usr/local` | Kodi and libbluray |

> [!NOTE]
> With automatic login (`Relogin=true`), anyone with physical access to the device can use the account.

## Configuration

Versions can be changed at the top of the script:

```bash
GITBRANCH_KODI="Piers"
GITBRANCH_LIBBLURAY="1.5.2"
JAVA_DEB_REPO="trixie"
```

`JAVA_DEB_REPO` is hardcoded to `trixie` as a workaround for the missing Testing repository at Adoptium.

