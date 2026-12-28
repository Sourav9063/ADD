#!/usr/bin/env bash
# Generate AGENTS_STANDALONE.md from the agent-driven-development skill bodies.
set -euo pipefail
cd "$(dirname "$0")/.."

group=skills/agent-driven-development
# Bundle order. Skills with `disable-model-invocation: true` stay out.
skills=(spec-driven-development project-memory engineering coding communication)

for file in "$group"/*/SKILL.md; do
  name=$(basename "$(dirname "$file")")
  if [[ " ${skills[*]} " != *" $name "* ]] && ! grep -q '^disable-model-invocation: true' "$file"; then
    echo "error: $name is not in the bundle list in scripts/build-standalone.sh" >&2
    exit 1
  fi
done

out=$(mktemp)
trap 'rm -f "$out"' EXIT
for name in "${skills[@]}"; do
  # Drop the frontmatter and the blank lines after it; separate skills with one blank line.
  [[ -s $out ]] && echo >> "$out"
  awk '
    fences < 2 { if ($0 == "---") fences++; next }
    !started && $0 == "" { next }
    { started = 1; print }
    END { if (!started) exit 1 }
  ' "$group/$name/SKILL.md" >> "$out"
done
cat "$out" > AGENTS_STANDALONE.md
