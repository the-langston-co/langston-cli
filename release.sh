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

HEAD_COMMIT=$(git rev-parse HEAD)
ORIGIN_MAIN=$(git rev-parse origin/main)
TAG_COMMIT=$(git rev-parse --verify --quiet "refs/tags/$VERSION^{commit}")

if [[ -n "$TAG_COMMIT" ]]; then
  # The tag is here already. That is fine only when an earlier run of this
  # command made the version commit and tag and its push failed: they sit on
  # top of origin/main, and this run pushes them.
  if [[ "$TAG_COMMIT" != "$HEAD_COMMIT" || "$(cat resources/VERSION.txt)" != "$VERSION" ]] ||
     [[ "$HEAD_COMMIT" != "$ORIGIN_MAIN" && "$(git rev-parse HEAD^)" != "$ORIGIN_MAIN" ]]; then
    echo "❌  Tag $VERSION already exists, and it is not an unpushed release at the tip of this checkout."
    exit 1
  fi
  echo "Tag $VERSION is already on this commit. Pushing it."
else
  if [[ "$HEAD_COMMIT" != "$ORIGIN_MAIN" ]]; then
    echo "❌  Local main is not at origin/main. Pull, or push your commits through a pull request, first."
    exit 1
  fi
  echo -n "$VERSION" > resources/VERSION.txt
  git add resources/VERSION.txt
  git commit -m "Update version to $VERSION" || exit 1
  git tag "$VERSION" || exit 1
fi

# --atomic: main and the tag are published together or not at all.
if ! git push --atomic origin main "refs/tags/$VERSION"; then
  echo
  echo "❌  The push failed. The version commit and tag are still in this checkout."
  echo "    Run \"./release.sh $VERSION\" again to push them."
  exit 1
fi

echo
echo "✅  Released $VERSION"
