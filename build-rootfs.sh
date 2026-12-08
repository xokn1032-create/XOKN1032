#!/usr/bin/env bash
#
# build-rootfs.sh  --  RuscaLinux ISO  ->  ./rootfs  (+ optional GitHub release)
#
#   1. installs what it needs (curl, 7-Zip, squashfs-tools, and gh for the release)
#   2. downloads the ISO and checks its SHA-256
#   3. takes filesystem.squashfs out of the ISO and unpacks it into ./rootfs
#   4. optionally uploads the rootfs to a GitHub release, in parts under 2 GiB
#   5. deletes every temporary file as soon as it has been used and, at the end,
#      removes the packages it installed. Only ./rootfs is left.
#
# Run it from your repo:   bash build-rootfs.sh
#
# Options (environment variables):
#   UPLOAD=0        no GitHub release, just build ./rootfs          (default 1)
#   PACK=squashfs   release the squashfs as-is instead of a rootfs  (default tar)
#                   .tar.gz (no recompression, so it is faster)
#   TAG=NAME        release tag                         (default rootfs-<version>)
#   OUT=DIR         where the result goes                          (default rootfs)
#   KEEP_TOOLS=1    keep the packages the script installed
#   KEEP_TEMP=1     keep temporary files and tools (for debugging)
#   YES=1           don't ask for confirmation

set -euo pipefail

# --- Settings ----------------------------------------------------------------
# To use another release, change VERSION and SHA256 together (the official hash
# is on the release page on SourceForge). Older releases were named
# ...-amd64.hybrid.iso, so check the file name if a download returns 404.
VERSION="${VERSION:-1.99.3}"
SHA256="${SHA256:-ca774344ee84c09736510423b863273b72853925dd26b8f6570b14e6f570305e}"
UPLOAD="${UPLOAD:-1}"
PACK="${PACK:-tar}"
TAG="${TAG:-rootfs-${VERSION}}"
OUT="${OUT:-rootfs}"
PART_SIZE="${PART_SIZE:-1900M}"   # M = MiB; 1900 MiB is under the 2 GiB asset limit
KEEP_TOOLS="${KEEP_TOOLS:-0}"
KEEP_TEMP="${KEEP_TEMP:-0}"
YES="${YES:-0}"

ISO="ruscalinux-${VERSION}-amd64.iso"
URLS=(
  "https://downloads.sourceforge.net/project/ruscalinux/${VERSION}/${ISO}"
  "https://sourceforge.net/projects/ruscalinux/files/${VERSION}/${ISO}/download"
)
NEED_GB=22   # rough peak: squashfs (~5 GB) + unpacked rootfs (~13 GB) + margin
# -----------------------------------------------------------------------------

step() { printf '\n==> %s\n' "$*"; }
die()  { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

case "$PACK" in tar|squashfs) ;; *) die "PACK must be 'tar' or 'squashfs'" ;; esac
case "$UPLOAD" in 0|1) ;; *) die "UPLOAD must be 0 or 1" ;; esac
command -v apt-get >/dev/null || die "This script needs a Debian/Ubuntu/Kali-style system (apt)."

SUDO=""
if [ "$(id -u)" -ne 0 ]; then
  command -v sudo >/dev/null || die "Run as root, or install sudo."
  SUDO="sudo"
fi

START="$PWD"
WORK="$START/rusca-build"
case "$OUT" in /*) OUT_DIR="$OUT" ;; *) OUT_DIR="$START/$OUT" ;; esac
GH_REPO_ADDED=0
UPDATED=0

if [ -n "$(ls -A "$OUT_DIR" 2>/dev/null)" ]; then
  die "${OUT_DIR} already exists and is not empty. Move it away or use OUT=other_name."
fi

# Rough free-space check (warning only, the sizes are estimates)
free="$(df -BG --output=avail "$START" | tail -n1 | tr -dc '0-9')"
if [ "${free:-0}" -lt "$NEED_GB" ]; then
  echo "WARNING: only ${free:-?}G free; about ${NEED_GB}G is recommended." >&2
fi

# Keep the big files out of git so they can't end up in a commit
ignore_add() {
  grep -qxF "$1" .gitignore 2>/dev/null && return 0
  echo "$1" >> .gitignore
  echo "Added $1 to .gitignore"
}
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  ignore_add "rusca-build/"
  case "$OUT" in /*) ;; *) ignore_add "${OUT%/}/" ;; esac
fi

# --- Cleanup (runs on success, on errors and on Ctrl-C) ----------------------
pkgs_installed() {
  dpkg-query -W -f='${db:Status-Abbrev} ${binary:Package}\n' | awk '$1 == "ii" { print $2 }' | sort -u
}

# Removes only the packages that were NOT installed when the script started
# (including their dependencies), the gh apt source, and the apt download cache.
remove_tools() {
  local new count
  # Safety: never purge anything without a sane "before" snapshot.
  [ -s "$WORK/pkgs.before" ] || return 0
  [ "$(wc -l < "$WORK/pkgs.before")" -gt 50 ] || return 0
  pkgs_installed > "$WORK/pkgs.after"
  new="$(comm -13 "$WORK/pkgs.before" "$WORK/pkgs.after" | tr '\n' ' ')"
  count="$(wc -w <<<"$new")"
  if [ "$count" -gt 0 ] && [ "$count" -le 200 ]; then
    echo "Removing the packages this script installed: ${new}"
    # shellcheck disable=SC2086  # word splitting is intended: one argument per package
    $SUDO env DEBIAN_FRONTEND=noninteractive apt-get purge -y -qq $new >/dev/null \
      || echo "WARNING: could not remove all of them." >&2
  fi
  if [ "$GH_REPO_ADDED" -eq 1 ]; then
    $SUDO rm -f /etc/apt/sources.list.d/github-cli.list /etc/apt/keyrings/githubcli-archive-keyring.gpg
  fi
  $SUDO apt-get clean
}

cleanup() {
  local rc=$?
  trap - EXIT
  set +e
  $SUDO rm -rf "${OUT_DIR}.partial"
  if [ "$KEEP_TEMP" = 1 ]; then
    echo "Keeping the temporary files and tools: ${WORK}" >&2
  else
    [ "$KEEP_TOOLS" = 1 ] || remove_tools
    $SUDO rm -rf "$WORK"
  fi
  if [ "$rc" -eq 0 ]; then
    printf '\nDone. Result: %s (%s)\n' "$OUT_DIR" "$(du -sh "$OUT_DIR" 2>/dev/null | cut -f1)"
  fi
  exit "$rc"
}

mkdir -p "$WORK"
pkgs_installed > "$WORK/pkgs.before"
trap cleanup EXIT

# --- 1. Install what is needed -----------------------------------------------
step "Install what is needed"
apt_install() {
  if [ "$UPDATED" -eq 0 ]; then
    $SUDO apt-get update -qq || true
    UPDATED=1
  fi
  $SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "$@" >/dev/null
}

need=()
command -v curl >/dev/null                || need+=(curl)
[ -e /etc/ssl/certs/ca-certificates.crt ] || need+=(ca-certificates)
command -v unsquashfs >/dev/null          || need+=(squashfs-tools)
SEVENZ="$(command -v 7z || command -v 7zz || true)"
[ -n "$SEVENZ" ]                          || need+=(7zip)
if [ "$UPLOAD" = 1 ]; then
  command -v git >/dev/null               || need+=(git)
fi
if [ "${#need[@]}" -gt 0 ]; then
  echo "Installing: ${need[*]}"
  # older distros call the 7-Zip package p7zip-full
  apt_install "${need[@]}" || apt_install "${need[@]/7zip/p7zip-full}" || die "Could not install: ${need[*]}"
fi
SEVENZ="$(command -v 7z || command -v 7zz)" || die "7-Zip not found after install."

if [ "$UPLOAD" = 1 ] && [ "$PACK" = tar ]; then
  command -v pigz >/dev/null || apt_install pigz || true   # optional: faster gzip
fi

# GitHub CLI from the official apt repository (same steps as the GitHub docs,
# with curl instead of wget because curl is needed anyway)
if [ "$UPLOAD" = 1 ] && ! command -v gh >/dev/null; then
  echo "Installing the GitHub CLI (official apt repository)"
  KEYRING=/etc/apt/keyrings/githubcli-archive-keyring.gpg
  LIST=/etc/apt/sources.list.d/github-cli.list
  [ -e "$LIST" ] || GH_REPO_ADDED=1
  $SUDO mkdir -p -m 755 /etc/apt/keyrings
  curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | $SUDO tee "$KEYRING" >/dev/null
  $SUDO chmod go+r "$KEYRING"
  echo "deb [arch=$(dpkg --print-architecture) signed-by=${KEYRING}] https://cli.github.com/packages stable main" | $SUDO tee "$LIST" >/dev/null
  UPDATED=0   # the new source needs an apt update
  apt_install gh || die "Could not install gh."
fi

# --- 2. Check GitHub access BEFORE the long work -----------------------------
if [ "$UPLOAD" = 1 ]; then
  step "Check GitHub access"
  gh auth status >/dev/null 2>&1 \
    || die "gh is not logged in. Run 'gh auth login' (or set GH_TOKEN), then re-run. Or use UPLOAD=0."
  REPO="$(gh repo view --json nameWithOwner -q .nameWithOwner 2>/dev/null || true)"
  [ -n "$REPO" ] || die "No GitHub repo found in ${START}. Run this from your repo (already on GitHub), or use UPLOAD=0."
  BRANCH="$(gh repo view "$REPO" --json defaultBranchRef -q '.defaultBranchRef.name // empty' 2>/dev/null || true)"
  [ -n "$BRANCH" ] || die "${REPO} has no commits yet. Push your code first, then re-run."
  if gh release view "$TAG" -R "$REPO" >/dev/null 2>&1; then
    die "Release ${TAG} already exists in ${REPO}. Pick another name with TAG=..."
  fi
  RELEASE_DESC="${REPO}, tag ${TAG} (${PACK} parts of ${PART_SIZE})"
else
  RELEASE_DESC="none (UPLOAD=0)"
fi

if [ "$KEEP_TOOLS" = 1 ]; then TOOLS_DESC="kept"; else TOOLS_DESC="removed at the end"; fi
cat <<EOF

Plan
  ISO      RuscaLinux ${VERSION} (SHA-256 checked)
  Result   ${OUT_DIR}
  Release  ${RELEASE_DESC}
  Temp     everything else is deleted as soon as it has been used
  Tools    packages installed by this script are ${TOOLS_DESC}
EOF
if [ "$YES" != 1 ] && [ -t 0 ]; then
  read -r -p "Continue? [y/N] " ans || ans=""
  case "$ans" in y|Y|yes|YES) ;; *) die "Cancelled." ;; esac
fi

cd "$WORK"

# Packs are uploaded with gh, then deleted. $1 = part prefix, e.g. rootfs.tar.gz.part.
publish() {
  local prefix="$1" joined notes
  joined="${prefix%.part.}"
  sha256sum "${prefix}"* > rootfs.sha256
  notes="Join the parts: cat ${prefix}* > ${joined}   (check them first: sha256sum -c rootfs.sha256)"
  if [ "$PACK" = tar ]; then
    notes+=$'\n'"Unpack: mkdir rootfs && sudo tar --numeric-owner -xpf ${joined} -C rootfs"
  else
    notes+=$'\n'"Unpack: unsquashfs -d rootfs ${joined}"
  fi
  echo "Uploading to ${REPO} as ${TAG} ..."
  if ! gh release create "$TAG" -R "$REPO" "${prefix}"* rootfs.sha256 \
        --title "RuscaLinux ${VERSION} rootfs" --notes "$notes"; then
    KEEP_TEMP=1
    die "Upload failed. Parts and tools are kept in ${WORK}. Retry from there with: gh release upload ${TAG} ${prefix}* rootfs.sha256 --clobber -R ${REPO}  (run 'gh release create ${TAG} -R ${REPO}' first if the release does not exist yet)"
  fi
  rm -f "${prefix}"* rootfs.sha256   # uploaded, no longer needed
  echo "Release: $(gh release view "$TAG" -R "$REPO" --json url -q .url 2>/dev/null || echo "$TAG")"
}

# --- 3. ISO: download + verify -----------------------------------------------
iso_ok() {
  [ -f "$ISO" ] && echo "${SHA256}  ${ISO}" | sha256sum -c --status -
}

download_iso() {
  local url attempt
  for url in "${URLS[@]}"; do
    for attempt in 1 2 3; do
      echo "Download attempt ${attempt}: ${url}"
      # -L follow redirects to the mirror, -C - resume a partial download
      if curl -fL -C - --progress-bar -o "$ISO" "$url"; then
        return 0
      fi
      sleep 5
    done
  done
  return 1
}

step "Download the ISO (about 5.3 GB) and verify it"
if iso_ok; then
  echo "Already downloaded and verified."
else
  download_iso || die "Download failed. Check the connection and try again."
  iso_ok || die "SHA-256 mismatch. If you changed VERSION, change SHA256 too."
  echo "SHA-256 OK."
fi

# --- 4. Take filesystem.squashfs out of the ISO ------------------------------
step "Take the root filesystem image out of the ISO"
rm -rf iso
rc=0
"$SEVENZ" x -y -oiso "$ISO" >/dev/null || rc=$?
# 7-Zip exit code 1 means non-fatal warnings
[ "$rc" -le 1 ] || die "7-Zip failed to extract the ISO (exit code ${rc})."
rm -f "$ISO"   # the ISO is no longer needed

echo "Large files inside the ISO:"
find iso -maxdepth 4 -type f -size +10M -exec ls -lh {} +
SQUASHFS="$(find iso -maxdepth 4 -type f -name '*.squashfs' -printf '%s\t%p\n' | sort -nr | head -n1 | cut -f2- || true)"
[ -n "$SQUASHFS" ] || die "No .squashfs file found in the ISO (see the list above)."
echo "Using the largest .squashfs: ${SQUASHFS}"
mv "$SQUASHFS" filesystem.squashfs
rm -rf iso     # the rest of the ISO contents are not needed

# --- 5. (PACK=squashfs) release the squashfs as-is ---------------------------
if [ "$UPLOAD" = 1 ] && [ "$PACK" = squashfs ]; then
  step "Upload the squashfs as a release (already compressed, so just split)"
  split -b "$PART_SIZE" filesystem.squashfs rootfs.squashfs.part.
  publish rootfs.squashfs.part.
fi

# --- 6. Unpack into ./rootfs -------------------------------------------------
step "Unpack the root filesystem into ${OUT_DIR}"
$SUDO rm -rf "${OUT_DIR}.partial"
$SUDO unsquashfs -d "${OUT_DIR}.partial" filesystem.squashfs
for d in bin etc usr var; do
  [ -e "${OUT_DIR}.partial/$d" ] || [ -L "${OUT_DIR}.partial/$d" ] \
    || die "$d is missing from the unpacked rootfs; the extraction looks incomplete."
done
rm -f filesystem.squashfs   # the squashfs is no longer needed
[ -d "$OUT_DIR" ] && rmdir "$OUT_DIR" 2>/dev/null || true   # an empty leftover dir would swallow the mv
$SUDO mv "${OUT_DIR}.partial" "$OUT_DIR"

# --- 7. (PACK=tar) release the rootfs as .tar.gz parts -----------------------
if [ "$UPLOAD" = 1 ] && [ "$PACK" = tar ]; then
  step "Upload the rootfs as a release (.tar.gz in ${PART_SIZE} parts)"
  GZ="$(command -v pigz || command -v gzip)"
  echo "Compressing with ${GZ##*/} and splitting (takes a while)..."
  $SUDO tar --numeric-owner --xattrs -C "$OUT_DIR" -cpf - . | "$GZ" -c | split -b "$PART_SIZE" - rootfs.tar.gz.part.
  publish rootfs.tar.gz.part.
fi

step "Clean up"
# The exit trap now deletes ${WORK} and removes the tools this script installed.
