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

-- Status bar pills like nvim's lualine: a ▓▒░ fade between sections (theme's
-- [status] separators), but rounded caps on the outer ends. Yazi uses
-- sep_left.close both between mode and size and after size, so the outer
-- caps are set here: size ends with a cap, percent starts with one.
local CAP_L, CAP_R = "\u{E0B6}", "\u{E0B4}" -- Nerd Font half-circles

function Status:length()
	local h = self._current.hovered
	local style = self:style()
	return ui.Line({
		ui.Span(" " .. ya.readable_size(h and h.cha.len or 0) .. " "):style(style.alt),
		ui.Span(CAP_R):fg(style.alt:bg()),
	})
end

function Status:percent()
	local cursor, length = self._current.cursor, #self._current.files
	local percent = 0
	if cursor ~= 0 and length ~= 0 then
		percent = math.floor((cursor + 1) * 100 / length)
	end
	if percent == 0 then
		percent = " Top "
	elseif percent == 100 then
		percent = " Bot "
	else
		percent = string.format(" %2d%% ", percent)
	end

	local style = self:style()
	return ui.Line({
		ui.Span(" " .. CAP_L):fg(style.alt:bg()),
		ui.Span(percent):style(style.alt),
	})
end
