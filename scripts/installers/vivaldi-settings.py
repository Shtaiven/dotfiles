#!/usr/bin/env python3
"""Keep chosen Vivaldi settings in stow/vivaldi/settings.json.

Vivaldi's Preferences file mixes settings with account tokens and state that
changes constantly, so it can't be stowed. This copies only the settings listed
in KEEP, minus DROP.

    vivaldi-settings.py            # merge the repo's settings into Vivaldi
    vivaldi-settings.py --export   # save Vivaldi's settings to the repo
    vivaldi-settings.py --check    # exit 1 if they differ (the manifest probe)
"""

import argparse
import copy
import json
import os
import shutil
import sys
from pathlib import Path
from typing import Any

type Settings = dict[str, Any]

DOTFILES_DIR = Path(os.environ.get("DOTFILES_DIR", Path(__file__).resolve().parents[2]))
SAVED_SETTINGS = DOTFILES_DIR / "stow/vivaldi/settings.json"
CONFIG_HOME = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config"))

# Settings to save, as paths below "vivaldi" in Preferences
KEEP = (
    "address_bar",
    "appearance",
    "panels",
    "status_bar",
    "tabs",
    "toolbars",
    "workspaces.button",
)

# State stored among those settings
DROP = (
    "address_bar.show_search_suggestions_warning",
    "panels.web.elements",  # added by extensions, with temporary tab ids
    "tabs.button",
    "tabs.stacking.open_accordions",
)


def get_path(settings: Settings, path: str) -> Any:
    """The value at a dotted path, or None if it isn't set."""
    value: Any = settings
    for key in path.split("."):
        value = value.get(key, {})
    return value or None


def set_path(settings: Settings, path: str, value: Any) -> None:
    *parents, last = path.split(".")
    for key in parents:
        settings = settings.setdefault(key, {})
    settings[last] = value


def drop_path(settings: Settings, path: str) -> None:
    *parents, last = path.split(".")
    for key in parents:
        settings = settings.get(key, {})
    settings.pop(last, None)


def drop_favicons(settings: Settings) -> None:
    for panel in get_path(settings, "panels.web.removed_elements") or []:
        panel.pop("faviconUrl", None)


def pick_settings(vivaldi: Settings) -> Settings:
    """Only the settings worth saving."""
    picked: Settings = {}
    for path in KEEP:
        value = get_path(vivaldi, path)
        if value is not None:
            set_path(picked, path, copy.deepcopy(value))
    for path in DROP:
        drop_path(picked, path)
    drop_favicons(picked)
    return picked


def merge(base: Settings, changes: Settings) -> Settings:
    """Apply changes on top of base, keeping keys that only base has."""
    merged = dict(base)
    for key, value in changes.items():
        if isinstance(value, dict) and isinstance(merged.get(key), dict):
            value = merge(merged[key], value)
        merged[key] = value
    return merged


def is_applied(live: Settings, saved: Settings) -> bool:
    return merge(live, saved) == live


def is_running(profile_root: Path) -> bool:
    """SingletonLock links to "<host>-<pid>", and outlives a crash."""
    lock = profile_root / "SingletonLock"
    if not lock.is_symlink():
        return False
    pid = os.readlink(lock).rpartition("-")[2]
    return Path("/proc", pid).exists()


def write_preferences(path: Path, preferences: Settings) -> None:
    """Back up, then replace in one step so a failed write can't corrupt it."""
    shutil.copy2(path, path.with_name("Preferences.dots-backup"))
    new = path.with_name("Preferences.dots-new")
    shutil.copy2(path, new)  # keeps the file private
    new.write_text(json.dumps(preferences, ensure_ascii=False, separators=(",", ":")))
    new.replace(path)


def export_settings(preferences: Settings) -> int:
    settings = pick_settings(preferences["vivaldi"])
    text = json.dumps(settings, indent=2, sort_keys=True, ensure_ascii=False)
    SAVED_SETTINGS.write_text(text + "\n")
    print(f"  saved to {SAVED_SETTINGS}")
    return 0


def install_settings(profile_root: Path, path: Path, preferences: Settings) -> int:
    if is_running(profile_root):
        print("  Vivaldi is running and would undo the changes: close it and retry")
        return 1
    saved = json.loads(SAVED_SETTINGS.read_text())
    preferences["vivaldi"] = merge(preferences["vivaldi"], saved)
    write_preferences(path, preferences)
    print("  settings applied, previous ones are in Preferences.dots-backup")
    return 0


def check_settings(preferences: Settings) -> int:
    saved = json.loads(SAVED_SETTINGS.read_text())
    return 0 if is_applied(pick_settings(preferences["vivaldi"]), saved) else 1


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Sync chosen Vivaldi settings with stow/vivaldi/settings.json."
    )
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--export", action="store_true", help="save Vivaldi's settings")
    mode.add_argument("--check", action="store_true", help="exit 1 if they differ")
    parser.add_argument(
        "--profile-root",
        type=Path,
        default=CONFIG_HOME / "vivaldi",
        help="Vivaldi's data folder (default: %(default)s)",
    )
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    path = args.profile_root / "Default/Preferences"
    if not path.is_file():
        print("  no Vivaldi profile yet: start Vivaldi once, close it and retry")
        return 1

    preferences = json.loads(path.read_text())
    if args.export:
        return export_settings(preferences)
    if args.check:
        return check_settings(preferences)
    return install_settings(args.profile_root, path, preferences)


if __name__ == "__main__":
    sys.exit(main())
