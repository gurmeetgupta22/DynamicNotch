#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 gurmeetgupta22
# Installs the latest ready-built DynamicNotch release into the user's home folder, usually piped from curl.
# DYNAMICNOTCH_VERSION=1.0.5 picks a release, DYNAMICNOTCH_PACKAGE=<tarball> installs a downloaded one, DYNAMICNOTCH_FORCE=1 any GNOME.
set -euo pipefail

REPO="gurmeetgupta22/DynamicNotch"
ARCH="$(uname -m)"
# A release just tagged may take a few minutes to get its files.
RETRIES=6
RETRY_WAIT=20
# GitHub now and then times out or is busy for a moment (a 408, 429 or 5xx): curl asks again a few times.
# The time limit keeps an answer of "come back in an hour" from holding the install up; the API's is
# shorter, as its own limit has a way around it (web_package).
CURL_RETRY=(--retry 4 --retry-delay 3 --retry-max-time 120)
API_RETRY=(--retry 3 --retry-delay 3 --retry-max-time 20)

# A step's heading, in bold.
say() { printf '\033[1m==> %s\033[0m\n' "$*"; }
# Says what went wrong and stops.
fail() { printf 'DynamicNotch: %s\n' "$*" >&2; exit 1; }

# Turns away root, missing tools and a GNOME Shell outside 46 to 51 (unless DYNAMICNOTCH_FORCE=1).
check() {
    # Everything goes to your own home folder: sudo would put it in root's, where your desktop never looks.
    [ "$(id -u)" -ne 0 ] || fail "run this as yourself, without sudo; DynamicNotch installs to your own home folder."
    local tool
    for tool in curl tar sha256sum gsettings glib-compile-schemas; do
        command -v "$tool" >/dev/null || fail "please install $tool first."
    done
    command -v gnome-shell >/dev/null || fail "GNOME Shell was not found; DynamicNotch is a GNOME Shell extension."
    case "${XDG_CURRENT_DESKTOP:-}" in
        *GNOME*) ;;
        *) echo "Note: this session's desktop is '${XDG_CURRENT_DESKTOP:-unknown}', not GNOME; DynamicNotch shows up once you log in to GNOME." ;;
    esac
    local version
    version="$(gnome-shell --version 2>/dev/null | grep -oE '[0-9]+' | head -n1 || true)"
    if [ -z "$version" ] || [ "$version" -lt 46 ] || [ "$version" -gt 51 ]; then
        [ "${DYNAMICNOTCH_FORCE:-}" = 1 ] ||
            fail "DynamicNotch is made for GNOME Shell 46 to 51, and this is GNOME Shell ${version:-unknown}. Nothing was changed. (DYNAMICNOTCH_FORCE=1 installs anyway.)"
        echo "Note: GNOME Shell ${version:-unknown} is not one DynamicNotch was made for; installing anyway."
    fi
}

# The download found without GitHub's API, which answers an address 60 times an hour: the latest
# release's tag from where its page leads, and the file by its name.
web_package() {
    local tag="v${DYNAMICNOTCH_VERSION:-}" url
    if [ -z "${DYNAMICNOTCH_VERSION:-}" ]; then
        tag="$(curl -fsLI "${CURL_RETRY[@]}" -o /dev/null -w '%{url_effective}' "https://github.com/$REPO/releases/latest")" || return 1
        tag="${tag##*/}"
    fi
    [[ "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.]+)?$ ]] || return 1
    url="https://github.com/$REPO/releases/download/$tag/DynamicNotch-${tag#v}-$ARCH-linux.tar.gz"
    curl -fsLI "${CURL_RETRY[@]}" -o /dev/null "$url" || return 1
    printf '%s\n' "$url"
}

# The release's download for this computer, waiting a little for one just published.
find_package() {
    local api reply url attempt
    if [ -n "${DYNAMICNOTCH_VERSION:-}" ]; then
        api="https://api.github.com/repos/$REPO/releases/tags/v$DYNAMICNOTCH_VERSION"
    else
        # The newest releases, newest first: the newest with this computer's package is taken, so a release for
        # Windows only (or a pre-release) is passed over whatever GitHub marks as latest. A version asked for by
        # name is taken as it is, a pre-release too.
        api="https://api.github.com/repos/$REPO/releases?per_page=30"
    fi
    for attempt in $(seq "$RETRIES"); do
        if ! reply="$(curl -sSL "${API_RETRY[@]}" -w '\n%{http_code}' "$api" 2>&1)"; then
            fail "could not reach GitHub ($reply); check the internet connection and try again."
        fi
        case "${reply##*$'\n'}" in
            200) ;;
            403 | 429)
                url="$(web_package)" || fail "GitHub limits how often it is asked; try again in an hour."
                printf '%s\n' "$url"
                return ;;
            404) fail "no release ${DYNAMICNOTCH_VERSION:+v$DYNAMICNOTCH_VERSION }was found at github.com/$REPO/releases." ;;
            *) fail "GitHub answered ${reply##*$'\n'}; try again later." ;;
        esac
        url="$(printf '%s' "$reply" |
            grep -oE "\"prerelease\": *(true|false)|\"browser_download_url\": *\"[^\"]*-$ARCH-linux\\.tar\\.gz\"" |
            awk -v asked="${DYNAMICNOTCH_VERSION:+1}" '/"prerelease"/ { pre = ($0 ~ /true/); next }
                asked || !pre { split($0, part, "\""); print part[4]; exit }' || true)"
        if [ -n "$url" ]; then
            printf '%s\n' "$url"
            return
        fi
        # x86_64 is always built: a release without it is still getting its files.
        if [ "$ARCH" != x86_64 ] || [ "$attempt" -ge "$RETRIES" ]; then
            break
        fi
        echo "The release is still being published; trying again in $RETRY_WAIT s." >&2
        sleep "$RETRY_WAIT"
    done
    fail "no ready-built DynamicNotch for $ARCH; build it from source instead (see github.com/$REPO#other-ways-to-install)."
}

# Downloads and checks the package (or takes DYNAMICNOTCH_PACKAGE), then runs its installer.
main() {
    check
    WORK="$(mktemp -d)"
    trap 'rm -rf "$WORK"' EXIT

    if [ -n "${DYNAMICNOTCH_PACKAGE:-}" ]; then
        cp "$DYNAMICNOTCH_PACKAGE" "$WORK/DynamicNotch.tar.gz"
    else
        say "Finding the release"
        local url expected actual
        url="$(find_package)"
        say "Downloading $(basename "$url")"
        curl -fsSL "${CURL_RETRY[@]}" "$url" -o "$WORK/DynamicNotch.tar.gz" || fail "the download failed; please try again."
        curl -fsSL "${CURL_RETRY[@]}" "$url.sha256" -o "$WORK/DynamicNotch.tar.gz.sha256" || fail "the download failed; please try again."
        expected="$(cut -d' ' -f1 "$WORK/DynamicNotch.tar.gz.sha256")"
        actual="$(sha256sum "$WORK/DynamicNotch.tar.gz" | cut -d' ' -f1)"
        [ "$expected" = "$actual" ] || fail "the download is damaged (checksum mismatch); please try again."
    fi

    tar -C "$WORK" -xzf "$WORK/DynamicNotch.tar.gz"
    local package
    package="$(find "$WORK" -mindepth 1 -maxdepth 1 -type d -name 'DynamicNotch-*' | head -n1)"
    [ -n "$package" ] || fail "the package has an unexpected layout."
    # Through bash: a /tmp mounted noexec runs no file in it directly.
    bash "$package/install.sh"

    # The package's uninstaller stays around as a command.
    install -Dm755 "$package/uninstall.sh" "$HOME/.local/bin/dynamicnotch-uninstall"
    echo
    # Not when a speech model is there already (an update, or a voice setup it moved over).
    if ! compgen -G "${XDG_DATA_HOME:-$HOME/.local/share}/DynamicNotch/models/ggml-*-q8_0.bin" >/dev/null; then
        echo "Voice assistant (optional): press Super+I and Set up, or run ~/.local/bin/dynamicnotch-setup-voice once."
    fi
    echo "To check it, run ~/.local/bin/dynamicnotchd --doctor; to remove DynamicNotch, run ~/.local/bin/dynamicnotch-uninstall."
}

# All read before anything runs: a download cut short never runs half a script.
main "$@"
