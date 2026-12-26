#!/usr/bin/env bash
# Link Papirus icons into the Cosmic_irus-Dark icon theme (stow/cosmic).
#
# The theme's index.theme puts COSMIC and Pop ahead of Papirus-Dark, which keeps
# COSMIC's symbols but also its folders and its own app icons. The theme's own
# directories are searched before any of those, so this fills them with links to
#   * Papirus's folders and other places, with the folders in one color
#   * Papirus's icons for the COSMIC apps, under the names COSMIC looks up, from
#     https://github.com/PapirusDevelopmentTeam/papirus-icon-theme/pull/4409
# It only ever writes links inside the theme, never to the system's Papirus. Run
# it again after a Papirus update to pick up icons that were added or renamed.
#
# Usage: cosmic-irus-icons.sh [--check] [COLOR]
#   COLOR    a Papirus folder color (default: palebrown)
#   --check  exit 0 if the links are already up to date
set -euo pipefail

SRC="/usr/share/icons/Papirus-Dark"
DEST="${XDG_DATA_HOME:-${HOME}/.local/share}/icons/Cosmic_irus-Dark"
SIZES=(16 22 24 32 48 64 96 128)

# COSMIC app icon -> Papirus icon
APPS=(
  "com.system76.CosmicAppLibrary pop-cosmic-applications"
  "com.system76.CosmicEdit accessories-text-editor"
  "com.system76.CosmicFiles system-file-manager"
  "com.system76.CosmicInitialSetup welcome-screen"
  "com.system76.CosmicLauncher pop-cosmic-launcher"
  "com.system76.CosmicMonitor utilities-system-monitor"
  "com.system76.CosmicPlayer multimedia-video-player"
  "com.system76.CosmicScreenshot applets-screenshooter"
  "com.system76.CosmicSettings utilities-tweak-tool"
  "com.system76.CosmicStore software-store"
  "com.system76.CosmicTerm utilities-terminal"
  "com.system76.CosmicViewer multimedia-photo-viewer"
  "com.system76.CosmicWorkspaces pop-cosmic-workspaces"
)

check=false
if [[ "${1:-}" == "--check" ]]; then
  check=true
  shift
fi
color="${1:-palebrown}"

if [[ ! -d "${SRC}" ]]; then
  echo "${SRC} not found; install the Papirus icon theme first" >&2
  exit 1
fi

# Every folder color ships a folder-<color>-documents.svg
colors="$(
  cd "${SRC}/64x64/places"
  for f in folder-*-documents.svg; do
    f="${f#folder-}"
    echo "${f%-documents.svg}"
  done
)"
if ! grep -qxF -- "${color}" <<<"${colors}"; then
  echo "unknown folder color '${color}'; pick one of:" "${colors//$'\n'/ }" >&2
  exit 1
fi

# Print "<path in the theme> <link target>" for every link the theme should have.
wanted_links() {
  local size dir pair
  for size in "${SIZES[@]}"; do
    dir="${size}x${size}"
    if [[ -d "${SRC}/${dir}/places" ]]; then
      # -printf '%l' is the link's target: folder.svg -> folder-blue.svg
      find "${SRC}/${dir}/places/" -maxdepth 1 -name '*.svg' -printf '%f %l\n' |
        awk -v colors="${colors}" -v color="${color}" \
          -v src="${SRC}/${dir}/places" -v dir="${dir}/places" '
          BEGIN {
            n = split(colors, list, "\n")
            for (i = 1; i <= n; i++) is_color[list[i]] = 1
          }
          { target[$1] = $2 }
          function resolve(name) {
            while (target[name] != "" && (target[name] in target)) name = target[name]
            return name
          }
          function color_of(name, part) {
            split(name, part, /[-.]/)
            return (part[2] in is_color) ? part[2] : ""
          }
          END {
            # Only the default color is replaced: folder-root is red on purpose
            default_color = color_of(resolve("folder.svg"))
            for (name in target) {
              # Skip the per-color files themselves (folder-red-music.svg)
              if (color_of(name) != "") continue
              file = resolve(name)
              if (default_color != "" && color_of(file) == default_color) {
                recolored = file
                sub("-" default_color, "-" color, recolored)
                if (recolored in target) file = recolored
              }
              print dir "/" name, src "/" file
            }
          }'
    fi
    for pair in "${APPS[@]}"; do
      if [[ -e "${SRC}/${dir}/apps/${pair#* }.svg" ]]; then
        echo "${dir}/apps/${pair% *}.svg ${SRC}/${dir}/apps/${pair#* }.svg"
      fi
    done
  done
}

wanted="$(wanted_links | LC_ALL=C sort)"

if "${check}"; then
  [[ -d "${DEST}" ]] || exit 1
  current="$(find "${DEST}" -mindepth 3 -type l -printf '%P %l\n' | LC_ALL=C sort)"
  [[ "${current}" == "${wanted}" ]]
  exit
fi

mkdir -p "${DEST}"
find "${DEST}" -mindepth 3 -type l -delete
for size in "${SIZES[@]}"; do
  mkdir -p "${DEST}/${size}x${size}/places" "${DEST}/${size}x${size}/apps"
done
while read -r link target; do
  printf '%s\0%s\0' "${target}" "${DEST}/${link}"
done <<<"${wanted}" | xargs -0 -n 2 ln -s

echo "linked $(wc -l <<<"${wanted}") Papirus icons into ${DEST} (${color} folders)"
