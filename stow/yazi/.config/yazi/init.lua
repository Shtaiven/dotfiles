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

-- full-border.yazi: rounded borders around every column instead of plain
-- `│` dividers, matching the rounded pills. Colour: theme [mgr] border_style.
require("full-border"):setup({
	set = "rounded",
})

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

-- Tabs as separate rounded pills like nvim's lualine buffer pills, instead of
-- yazi's single bar with the active tab inset. Colours: the theme's [tabs].
function Tabs:redraw()
	if self.height() < 1 then
		return {}
	end

	local style = self:style()
	local lines, pos = {}, 0
	local max = math.max(1, math.floor(self._area.w / #cx.tabs) - 3) -- room for caps + gap
	for i = 1, #cx.tabs do
		local s = i == cx.tabs.idx and style.active or style.inactive
		local line = ui.Line({
			ui.Span(CAP_L):fg(s:bg()),
			ui.Span(ui.truncate(string.format(" %d %s ", i, cx.tabs[i].name), { max = max })):style(s),
			ui.Span(CAP_R):fg(s:bg()),
			ui.Span(" "),
		})
		lines[#lines + 1] = line
		self._offsets[i], pos = pos, pos + line:width() -- for mouse clicks
	end
	return ui.Line(lines):area(self._area)
end
