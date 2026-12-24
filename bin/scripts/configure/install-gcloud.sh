#!/bin/zsh
# Installs the Google Cloud CLI into ~/google-cloud-sdk when this Mac has none.
# `langston login` runs it.

SCRIPT_DIR=${0:A:h}
source "$SCRIPT_DIR/google-auth.sh"

already_installed() {
  use_installed_gcloud || return 1
  echo "✅  Google Cloud already installed"
}
already_installed && exit 0

# gcloud runs on Python 3, and macOS has none of its own: /usr/bin/python3 only
# works once Apple's Command Line Tools are installed. Without them, ask macOS
# to offer that install rather than download a gcloud that cannot run.
# The check runs the interpreter gcloud will pick (CLOUDSDK_PYTHON, else
# python3), except Apple's placeholder, which would only open its own prompt.
has_python3() {
  local python=${CLOUDSDK_PYTHON:-$(command -v python3)}
  [[ -n "$python" ]] || return 1
  if [[ "$python" == /usr/bin/python3 ]] && ! xcode-select -p >/dev/null 2>&1; then
    return 1
  fi
  "$python" -c '' >/dev/null 2>&1
}
if ! has_python3; then
  echo "🛑  Google's sign-in tools need Python 3, which comes with Apple's Command Line Tools."
  if xcode-select --install >/dev/null 2>&1; then
    echo "    macOS has opened a window to install them."
    echo "    When it finishes, open Fetch again, or run \"langston login\"."
  else
    echo "    Run \"xcode-select --install\" in Terminal on this Mac."
    echo "    When it finishes, open Fetch again, or run \"langston login\"."
  fi
  exit 1
fi

# One install at a time. A sign-in that starts during another one's install
# waits here, then finds the gcloud that install left. It is a kernel lock,
# released when this process exits however it exits.
zmodload zsh/system || exit 1
LOCK_FILE="${TMPDIR:-/tmp}/langston-install-gcloud.lockfile"
touch "$LOCK_FILE"
if ! zsystem flock -t 0 "$LOCK_FILE" 2>/dev/null; then
  echo "Waiting for another Google Cloud CLI install to finish..."
  if ! zsystem flock -t 900 "$LOCK_FILE"; then
    echo "🛑  Timed out waiting for another Google Cloud CLI install."
    exit 1
  fi
fi
already_installed && exit 0

# This script only ever moves a complete SDK into place, so a folder with no
# working gcloud is not its own. Leave it for the person to deal with.
if [[ -e "$GCLOUD_SDK_DIR" ]]; then
  echo "🛑  $GCLOUD_SDK_DIR exists but has no working gcloud in it."
  echo "    Move or delete that folder, then run \"langston login\" again."
  exit 1
fi

# Latest versions of GCLOUD can be found [here](https://cloud.google.com/sdk/docs/downloads-versioned-archives).
GCLOUD_FILENAME=google-cloud-cli-462.0.0-darwin-arm.tar.gz

if [ "$(uname -m)" = 'x86_64' ] ; then
  echo "🤖  Using Intel version of Google Cloud Utils"
  GCLOUD_FILENAME=google-cloud-cli-462.0.1-darwin-x86_64.tar.gz
else
  echo "🤖  Using Apple Silicon version of Google Cloud Utils"
fi

GCLOUD_URL="https://dl.google.com/dl/cloudsdk/channels/rapid/downloads/${GCLOUD_FILENAME}"
DOWNLOAD_DIR="$HOME/Downloads"
ARCHIVE="$DOWNLOAD_DIR/$GCLOUD_FILENAME"

if [ -f "$ARCHIVE" ] ; then
  echo "Google cloud already downloaded"
else
  echo "Downloading Google Cloud CLI"
  mkdir -p "$DOWNLOAD_DIR" || exit 1
  # Download beside the target and move into place, so an interrupted download
  # is never mistaken for a finished one on the next run.
  DOWNLOAD="$ARCHIVE.download.$$"
  if ! curl --fail --silent --show-error --location -o "$DOWNLOAD" "$GCLOUD_URL"; then
    rm -f "$DOWNLOAD"
    echo "🛑  Download failed: $GCLOUD_URL"
    exit 1
  fi
  mv -f "$DOWNLOAD" "$ARCHIVE" || exit 1
fi

echo "Extracting gcloud archive to home directory"

# Extract into a temporary folder and move the finished SDK into place, so an
# extraction that stops halfway never leaves a gcloud that looks installed.
STAGING=$(mktemp -d) || exit 1
trap 'rm -rf "$STAGING"' EXIT
if ! tar -xzf "$ARCHIVE" -C "$STAGING"; then
  echo "🛑  Could not extract $ARCHIVE. Delete it and run \"langston login\" again."
  exit 1
fi
mv "$STAGING/google-cloud-sdk" "$GCLOUD_SDK_DIR" || exit 1

# --path-update adds gcloud to the profile of the person's login shell, for
# their own terminal use. The CLI's scripts find it through GCLOUD_SDK_BIN.
"$GCLOUD_SDK_DIR/install.sh" --install-python false --path-update true --command-completion true --bash-completion true --usage-reporting true --quiet || exit 1

if ! use_installed_gcloud; then
  echo "🛑  The Google Cloud CLI is missing from $GCLOUD_SDK_BIN after the install."
  exit 1
fi
echo "Google Cloud CLI has been installed with version $(gcloud --version)"
