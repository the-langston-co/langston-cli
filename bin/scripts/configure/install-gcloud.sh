#!/bin/zsh
# Installs the Google Cloud CLI into ~/google-cloud-sdk when this Mac has none.
# `langston login` runs it.

SCRIPT_DIR=${0:A:h}
source "$SCRIPT_DIR/google-auth.sh"

if command -v gcloud >/dev/null 2>&1; then
  echo "✅  Google Cloud already installed"
  exit 0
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

# Extract beside the destination and move the finished folder into place, so an
# extraction that stops halfway never leaves a gcloud that looks installed.
rm -rf "$HOME"/.google-cloud-sdk.*(N)
STAGING=$(mktemp -d "$HOME/.google-cloud-sdk.XXXXXX") || exit 1
trap 'rm -rf "$STAGING"' EXIT
if ! tar -xzf "$ARCHIVE" -C "$STAGING"; then
  echo "🛑  Could not extract $ARCHIVE. Delete it and run \"langston login\" again."
  exit 1
fi
# No gcloud runs from GCLOUD_SDK_DIR, or this script would have stopped above.
# Anything there is what an unfinished install left behind.
rm -rf "$GCLOUD_SDK_DIR"
mv "$STAGING/google-cloud-sdk" "$GCLOUD_SDK_DIR" || exit 1

# --path-update adds gcloud to the profile of the person's login shell, for
# their own terminal use. The CLI's scripts find it through GCLOUD_SDK_BIN.
"$GCLOUD_SDK_DIR/install.sh" --install-python false --path-update true --command-completion true --bash-completion true --usage-reporting true --quiet || exit 1

if ! use_installed_gcloud; then
  echo "🛑  The Google Cloud CLI is missing from $GCLOUD_SDK_BIN after the install."
  exit 1
fi
echo "Google Cloud CLI has been installed with version $(gcloud --version)"
