#!/usr/bin/env bash

# Installs the Developer ID provisioning profiles for the macOS app and its
# tunnel extension, and records their names in the release config file.
#
# This replaces the manual Xcode steps in
# docs/PREPARING_FOR_A_DEVELOPER_ID_RELEASE.md, section
# "Setup Provisioning Profiles" ("Import profile" in Signing & Capabilities,
# then copying the profile name into the config file).
#
# Why no Xcode project change is needed: the EduVPN-macOS-Dev-ID and
# TunnelExtension-macOS-Dev-ID targets already use CODE_SIGN_STYLE = Manual and
#   PROVISIONING_PROFILE_SPECIFIER = ${APP_PROVISIONING_PROFILE_NAME} / ${TUN_PROVISIONING_PROFILE_NAME}
# and Scripts/create_developer_id_installer.sh passes those names to xcodebuild.
# "Import profile" in Xcode just copies the file into Xcode's profiles folder,
# which is what this script does.
#
# Run from the root of the repository:
#
#   Scripts/install_developer_id_provisioning_profiles.sh <letsconnect|eduvpn> \
#       <app.provisionprofile> <tunnel.provisionprofile> [--activate]
#
#   --activate   also copy the updated release config to
#                Scripts/create_developer_id_installer_config, so that
#                Scripts/create_developer_id_installer.sh can be run right away.
#
# Environment:
#   PROFILES_DIR  override the destination folder (default: Xcode 16+ location,
#                 ~/Library/Developer/Xcode/UserData/Provisioning Profiles)

set -euo pipefail

usage() {
    sed -n '/^# Run from the root/,/^# Environment/p' "$0" | sed 's/^# \{0,1\}//' | sed '$d'
    exit 1
}

die() { echo "Error: $*" >&2; exit 1; }
warn() { echo "Warning: $*" >&2; }

[ $# -ge 3 ] || usage

APP_VARIANT="$1"
APP_PROFILE_SRC="$2"
TUN_PROFILE_SRC="$3"
ACTIVATE=0
if [ "${4:-}" = "--activate" ]; then
    ACTIVATE=1
elif [ -n "${4:-}" ]; then
    usage
fi

case "${APP_VARIANT}" in
    letsconnect) CONFIG_FILE="Scripts/create_developer_id_installer_config_letsconnect_release" ;;
    eduvpn)      CONFIG_FILE="Scripts/create_developer_id_installer_config_eduvpn_release" ;;
    *) die "first argument must be 'letsconnect' or 'eduvpn'" ;;
esac

[ -f "${CONFIG_FILE}" ] || die "'${CONFIG_FILE}' not found. Run this script from the repository root."
[ -f "${APP_PROFILE_SRC}" ] || die "app profile '${APP_PROFILE_SRC}' not found"
[ -f "${TUN_PROFILE_SRC}" ] || die "tunnel profile '${TUN_PROFILE_SRC}' not found"

# Read APP_ID, DEVELOPMENT_TEAM, APPLICATION_CERTIFICATE_CN from the config.
# shellcheck disable=SC1090
source "${CONFIG_FILE}"
[ -n "${APP_ID:-}" ] || die "APP_ID not set in ${CONFIG_FILE}"
[ -n "${DEVELOPMENT_TEAM:-}" ] || die "DEVELOPMENT_TEAM not set in ${CONFIG_FILE}"

PROFILES_DIR="${PROFILES_DIR:-${HOME}/Library/Developer/Xcode/UserData/Provisioning Profiles}"
PLISTBUDDY=/usr/libexec/PlistBuddy

WORKDIR="$(mktemp -d)"
trap 'rm -rf "${WORKDIR}"' EXIT

# Decode a .provisionprofile (CMS-signed plist) into a plain plist.
decode_profile() {
    local src="$1" dst="$2"
    security cms -D -i "${src}" > "${dst}" 2>/dev/null \
        || die "could not decode '${src}' -- is it a .provisionprofile file?"
}

pval() { "${PLISTBUDDY}" -c "Print :$2" "$1" 2>/dev/null || true; }

# Validate a decoded profile and print its Name and UUID (tab-separated).
# Args: decoded-plist  expected-bundle-id  label
check_profile() {
    local plist="$1" expected_bundle_id="$2" label="$3"
    local name uuid team app_identifier platform all_devices expiry expiry_epoch

    name="$(pval "${plist}" Name)"
    uuid="$(pval "${plist}" UUID)"
    team="$(pval "${plist}" TeamIdentifier:0)"
    app_identifier="$(pval "${plist}" Entitlements:com.apple.application-identifier)"
    platform="$(pval "${plist}" Platform)"
    all_devices="$(pval "${plist}" ProvisionsAllDevices)"
    expiry="$(pval "${plist}" ExpirationDate)"

    [ -n "${name}" ] && [ -n "${uuid}" ] || die "${label} profile has no Name/UUID"

    [ "${team}" = "${DEVELOPMENT_TEAM}" ] \
        || die "${label} profile '${name}' is for team '${team}', expected '${DEVELOPMENT_TEAM}'"

    [ "${app_identifier}" = "${DEVELOPMENT_TEAM}.${expected_bundle_id}" ] \
        || die "${label} profile '${name}' is for '${app_identifier}', expected '${DEVELOPMENT_TEAM}.${expected_bundle_id}'.
       Did you swap the app and tunnel profiles?"

    case "${platform}" in
        *OSX*) ;;
        *) die "${label} profile '${name}' is not a macOS profile (Platform: ${platform})" ;;
    esac

    [ "${all_devices}" = "true" ] \
        || die "${label} profile '${name}' is not a Developer ID profile (ProvisionsAllDevices is not set)"

    # PlistBuddy prints dates like: Tue Dec 01 12:00:00 CET 2043
    if expiry_epoch="$(date -j -f '%a %b %d %T %Z %Y' "${expiry}" +%s 2>/dev/null)"; then
        [ "${expiry_epoch}" -gt "$(date +%s)" ] || die "${label} profile '${name}' expired on ${expiry}"
    else
        warn "could not parse expiry date '${expiry}' of ${label} profile; not checked"
    fi

    printf '%s\t%s\t%s\n' "${name}" "${uuid}" "${expiry}"
}

decode_profile "${APP_PROFILE_SRC}" "${WORKDIR}/app.plist"
decode_profile "${TUN_PROFILE_SRC}" "${WORKDIR}/tun.plist"

IFS=$'\t' read -r APP_NAME_P APP_UUID APP_EXPIRY < <(check_profile "${WORKDIR}/app.plist" "${APP_ID}" "app")
IFS=$'\t' read -r TUN_NAME_P TUN_UUID TUN_EXPIRY < <(check_profile "${WORKDIR}/tun.plist" "${APP_ID}.TunnelExtension" "tunnel")
# (check_profile dies inside the process substitution; make sure we got values)
[ -n "${APP_UUID:-}" ] && [ -n "${TUN_UUID:-}" ] || die "profile validation failed (see above)"

# Check the signing certificate is in the keychain (warning only: the profile
# can be installed before the certificate is).
if [ -n "${APPLICATION_CERTIFICATE_CN:-}" ]; then
    if ! security find-identity -v -p codesigning | grep -qF "\"${APPLICATION_CERTIFICATE_CN}\""; then
        warn "signing identity '${APPLICATION_CERTIFICATE_CN}' (with private key) not found in your keychain."
        warn "the profiles are installed, but building will fail until it is."
    fi
fi

# Install: Xcode looks profiles up by name/UUID in this folder, files named <UUID>.provisionprofile.
mkdir -p "${PROFILES_DIR}"
cp "${APP_PROFILE_SRC}" "${PROFILES_DIR}/${APP_UUID}.provisionprofile"
cp "${TUN_PROFILE_SRC}" "${PROFILES_DIR}/${TUN_UUID}.provisionprofile"

# Write the names into the config file. Values are passed via the environment
# so names with quotes, slashes or '&' can't break the substitution.
set_config_value() {
    local key="$1" value="$2" file="$3"
    grep -q "^${key}=" "${file}" || die "'${key}=' line not found in ${file}"
    KEY="${key}" VALUE="${value}" perl -i -pe '
        BEGIN { ($v = $ENV{VALUE}) =~ s/(["\\\$`])/\\$1/g }
        s/^\Q$ENV{KEY}\E=.*$/$ENV{KEY}="$v"/
    ' "${file}"
}

set_config_value APP_PROVISIONING_PROFILE_NAME "${APP_NAME_P}" "${CONFIG_FILE}"
set_config_value TUN_PROVISIONING_PROFILE_NAME "${TUN_NAME_P}" "${CONFIG_FILE}"

echo "Installed into: ${PROFILES_DIR}"
echo "  app:    '${APP_NAME_P}' (${APP_UUID}), expires ${APP_EXPIRY}"
echo "  tunnel: '${TUN_NAME_P}' (${TUN_UUID}), expires ${TUN_EXPIRY}"
echo "Updated ${CONFIG_FILE}:"
grep -E '^(APP|TUN)_PROVISIONING_PROFILE_NAME=' "${CONFIG_FILE}" | sed 's/^/  /'

if [ "${ACTIVATE}" -eq 1 ]; then
    cp "${CONFIG_FILE}" "Scripts/create_developer_id_installer_config"
    echo "Copied to Scripts/create_developer_id_installer_config"
    echo "Next: Scripts/create_developer_id_installer.sh"
else
    echo "Next: cp ${CONFIG_FILE} Scripts/create_developer_id_installer_config && Scripts/create_developer_id_installer.sh"
fi
