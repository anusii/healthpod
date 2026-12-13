#!/bin/bash
#
# Graham Williams 20261130
#
# Set the GitHub secrets the Build Installers workflow signs the
# android release with, taking the values from android/key.properties
# rather than typing them in. Run from the app's top directory:
#
#   support/android_secrets.sh            # set the four secrets
#   support/android_secrets.sh -n         # check only, set nothing
#   support/android_secrets.sh -R owner/repo
#
# No secret value is ever printed. Each is piped straight into
# `gh secret set` on its stdin, so none appears on a command line.
#
# key.properties holds the standard flutter keys:
#
#   storePassword -> ANDROID_KEYSTORE_PWD
#   keyPassword   -> ANDROID_KEY_PWD
#   keyAlias      -> ANDROID_KEY_ALIAS
#   storeFile     -> ANDROID_KEYSTORE (the keystore, base64 encoded)
#
# A relative storeFile is taken from android/app, as gradle does.

set -euo pipefail

PROPS=android/key.properties
DRYRUN=false
REPO=()

show_help() {
    echo "Usage: $0 [-n] [-R owner/repo] [-p path/to/key.properties]"
    echo ""
    echo "  -n   Check key.properties and the keystore, but set no secrets."
    echo "  -R   Set the secrets on this repository rather than the current one."
    echo "  -p   Read this key.properties (default $PROPS)."
}

while getopts "nR:p:h" opt; do
    case $opt in
        n) DRYRUN=true ;;
        R) REPO=(--repo "$OPTARG") ;;
        p) PROPS=$OPTARG ;;
        h) show_help; exit 0 ;;
        *) show_help; exit 1 ;;
    esac
done

if [[ ! -f $PROPS ]]; then
    echo "Error: $PROPS not found. Run from the app's top directory or use -p." >&2
    exit 1
fi

# Read the properties into an associative array, ignoring comments and
# blank lines, and trimming spaces and any CR from each key and value.

declare -A prop
while IFS= read -r line || [[ -n $line ]]; do
    line=${line%$'\r'}
    [[ $line =~ ^[[:space:]]*(#|!|$) ]] && continue
    key=${line%%=*}
    val=${line#*=}
    key=$(echo "$key" | xargs)
    val="${val#"${val%%[![:space:]]*}"}"
    val="${val%"${val##*[![:space:]]}"}"
    prop[$key]=$val
done < "$PROPS"

for key in storePassword keyPassword keyAlias storeFile; do
    if [[ -z ${prop[$key]:-} ]]; then
        echo "Error: $key is missing or empty in $PROPS." >&2
        exit 1
    fi
done

# Locate the keystore: expand a leading ~ and resolve a relative path
# against android/app, where gradle's file() resolves it.

store=${prop[storeFile]}
store=${store/#\~/$HOME}
if [[ $store != /* ]]; then
    store="$(dirname "$PROPS")/app/$store"
fi
if [[ ! -f $store ]]; then
    echo "Error: keystore $store, from storeFile in $PROPS, not found." >&2
    exit 1
fi

if ! $DRYRUN && ! gh auth status >/dev/null 2>&1; then
    echo "Error: gh is not logged in. Run: gh auth login" >&2
    exit 1
fi

set_secret() {
    local name=$1
    if $DRYRUN; then
        echo "Would set $name (${#2} characters)."
    else
        printf '%s' "$2" | gh secret set "$name" "${REPO[@]}"
    fi
}

set_secret ANDROID_KEYSTORE "$(base64 -w0 "$store")"
set_secret ANDROID_KEYSTORE_PWD "${prop[storePassword]}"
set_secret ANDROID_KEY_PWD "${prop[keyPassword]}"
set_secret ANDROID_KEY_ALIAS "${prop[keyAlias]}"
