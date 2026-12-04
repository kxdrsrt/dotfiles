#!/bin/zsh
# Pulls emilkowalski/skills and links every skill into the global VS Code/Copilot skills folder.
# Emil's "apple-design" is installed as "emil-apple-design" to avoid clashing with dickwu's apple-design.
set -e
REPO=~/emilkowalski-skills
DEST=~/.copilot/skills
git -C "$REPO" pull --ff-only -q
for d in "$REPO"/skills/*/; do
  n=$(basename "$d")
  if [ "$n" = "apple-design" ]; then
    rm -rf "$DEST/emil-apple-design"
    cp -R "$d" "$DEST/emil-apple-design"
    sed -i '' 's/^name: apple-design$/name: emil-apple-design/' "$DEST/emil-apple-design/SKILL.md"
  else
    ln -sfn "${d%/}" "$DEST/$n"
  fi
done
ls "$DEST"
