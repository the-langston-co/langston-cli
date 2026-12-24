#!/bin/zsh
# Cuts a release: writes the version to resources/VERSION.txt, commits it on
# main, and pushes the commit and its tag. Fetch Desktop's build copies the CLI
# from a tag, and developers update with `git pull`.
#
# Usage: ./release.sh vX.Y.Z
VERSION=$1
VERSION_REGEX="^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$"

if [[ ! "$VERSION" =~ ${VERSION_REGEX} ]]; then
  echo "❌  Invalid version \"$VERSION\". Use vX.Y.Z with numeric parts, for example v1.13.0."
  exit 1
fi

cd "${0:A:h}" || exit 1

# A release is the reviewed tip of main and nothing else.
if [[ "$(git rev-parse --abbrev-ref HEAD)" != "main" ]]; then
  echo "❌  Releases are cut from main. You are on $(git rev-parse --abbrev-ref HEAD)."
  exit 1
fi
if [[ -n "$(git status --porcelain)" ]]; then
  echo "❌  The working tree has uncommitted changes."
  exit 1
fi
git fetch origin main --tags || exit 1
if [[ "$(git rev-parse HEAD)" != "$(git rev-parse origin/main)" ]]; then
  echo "❌  Local main is not at origin/main. Pull, or push your commits through a pull request, first."
  exit 1
fi
if git rev-parse --verify --quiet "refs/tags/$VERSION" >/dev/null; then
  echo "❌  Tag $VERSION already exists."
  exit 1
fi

echo -n "$VERSION" > resources/VERSION.txt
git add resources/VERSION.txt
git commit -m "Update version to $VERSION" || exit 1
git tag "$VERSION" || exit 1
git push origin main "refs/tags/$VERSION" || exit 1

echo
echo "✅  Released $VERSION"
