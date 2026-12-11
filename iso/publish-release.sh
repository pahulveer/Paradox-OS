#!/usr/bin/env bash
set -euo pipefail

TAG="${1:-v1.0.0}"
REPO_DIR="$HOME/Paradox-OS"
OUT_DIR="$REPO_DIR/iso/out"
MAX_BYTES=2090000000

if ! command -v gh >/dev/null 2>&1; then
    echo "ERROR: gh CLI is not installed. Run: sudo dnf install -y gh" >&2
    exit 1
fi

if ! gh auth status >/dev/null 2>&1; then
    echo "ERROR: gh is not authenticated. Run: gh auth login" >&2
    exit 1
fi

ISO_FILE="$(ls -1 "$OUT_DIR"/*.iso 2>/dev/null | head -n1 || true)"
if [ -z "$ISO_FILE" ] || [ ! -f "$ISO_FILE" ]; then
    echo "ERROR: No .iso file found in $OUT_DIR. Run ./iso/build-iso.sh first." >&2
    exit 1
fi

ISO_BASE="$(basename "$ISO_FILE")"
ISO_SIZE="$(stat -c%s "$ISO_FILE")"
REMOTE_URL="$(git -C "$REPO_DIR" remote get-url origin)"
SLUG="$(printf '%s\n' "$REMOTE_URL" | sed -E 's#^(https://github\.com/|git@github\.com:)##; s#\.git$##')"

cd "$OUT_DIR"
rm -f "${ISO_BASE}.part."* reassemble-iso.sh SHA256SUMS release-notes.md

UPLOAD_FILES=()
if [ "$ISO_SIZE" -lt "$MAX_BYTES" ]; then
    sha256sum "$ISO_BASE" > SHA256SUMS
    UPLOAD_FILES=("$ISO_BASE" "SHA256SUMS")
else
    echo "==> ISO is $((ISO_SIZE / 1048576)) MiB (>= 1.95 GiB); splitting into 1800M parts..."
    split -b 1800M "$ISO_BASE" "${ISO_BASE}.part."
    cat << EOF_REASSEMBLE > reassemble-iso.sh
#!/usr/bin/env bash
set -euo pipefail
cat ${ISO_BASE}.part.* > ${ISO_BASE}
sha256sum -c SHA256SUMS
EOF_REASSEMBLE
    chmod +x reassemble-iso.sh
    sha256sum "$ISO_BASE" "${ISO_BASE}.part."* reassemble-iso.sh > SHA256SUMS
    UPLOAD_FILES=("${ISO_BASE}.part."* "reassemble-iso.sh" "SHA256SUMS")
fi

cat << EOF_NOTES > release-notes.md
# Paradox OS ${TAG}

Custom Fedora-based Wayland distribution built around **Hyprland**, **Quickshell**, the **5-World Realm Architecture** (Moss, Chronograph, Sumi, Vitreous, Monolith), and native **C++20 / Qt6** applications.

- **Live ISO Login:** \`liveuser\` / \`paradox\`
- **ISO Size:** $((ISO_SIZE / 1048576)) MiB
- **Verify:** \`sha256sum -c SHA256SUMS\`
EOF_NOTES

if gh release view "$TAG" --repo "$SLUG" >/dev/null 2>&1; then
    echo "==> Updating existing release $TAG on $SLUG..."
    gh release upload "$TAG" "${UPLOAD_FILES[@]}" --repo "$SLUG" --clobber
else
    echo "==> Creating release $TAG on $SLUG..."
    gh release create "$TAG" "${UPLOAD_FILES[@]}" \
        --repo "$SLUG" \
        --title "Paradox OS $TAG" \
        --notes-file release-notes.md
fi

echo ""
echo "Release URL: https://github.com/${SLUG}/releases/tag/${TAG}"
for f in "${UPLOAD_FILES[@]}"; do
    echo "  Asset: https://github.com/${SLUG}/releases/download/${TAG}/$(basename "$f")"
done
