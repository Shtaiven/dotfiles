-- Plugins are listed in package.toml; `ya pkg install` (run by `dots install yazi`)
-- fetches them into ~/.config/yazi/plugins.

-- git.yazi: status signs (modified, untracked, ignored, ...) next to entries
-- inside a git repo. Registered as fetchers in yazi.toml.
require("git"):setup({
	order = 1500, -- position among linemode parts; after the size
})

-- starship.yazi: the starship prompt in the header instead of the bare path.
-- Only its first line is shown, so the two-line prompt fits.
require("starship"):setup()
