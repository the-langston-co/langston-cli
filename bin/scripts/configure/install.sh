#!/bin/zsh
# `langston install`: copies this checkout into ~/langston-cli and puts its bin
# folder on the PATH. Run it from a clone of the repo, and again after
# `git pull` to update.
INSTALL_DIR="$HOME/langston-cli"
LANGSTON_BIN="$INSTALL_DIR/bin"
CLI_ROOT=${0:A:h:h:h:h}

echo
echo "Installing Langston CLI from $CLI_ROOT"

# bin/ also holds the downloaded cloud-sql-proxy binary, so only scripts/ is
# mirrored: a script removed from the repo is removed from the install.
mkdir -p "$LANGSTON_BIN/scripts" "$INSTALL_DIR/resources" || exit 1
rsync -a "$CLI_ROOT/bin/langston" "$LANGSTON_BIN/langston" || exit 1
rsync -a --delete "$CLI_ROOT/bin/scripts/" "$LANGSTON_BIN/scripts/" || exit 1
rsync -a --delete "$CLI_ROOT/resources/" "$INSTALL_DIR/resources/" || exit 1

echo "✅  Files copied to $INSTALL_DIR"

for RC_FILE in "$HOME/.zshrc" "$HOME/.bash_profile"; do
  touch -a "$RC_FILE"
  if grep -q "LANGSTON-CLI" "$RC_FILE"; then
    echo "✅  $RC_FILE already adds $LANGSTON_BIN to the PATH"
  else
    echo "Adding $LANGSTON_BIN to the PATH in $RC_FILE"
    print -r -- $'\n#FROM LANGSTON-CLI' >> "$RC_FILE"
    print -r -- "export PATH=${LANGSTON_BIN}:\$PATH" >> "$RC_FILE"
  fi
done

if [[ ! -x "$LANGSTON_BIN/langston" ]]; then
  echo
  echo "🛑  langston-cli did not install correctly: $LANGSTON_BIN/langston is missing or not executable."
  exit 1
fi

echo "✅  langston $("$LANGSTON_BIN/langston" version) is installed at $LANGSTON_BIN/langston"
echo "Open a new terminal window to use it."
