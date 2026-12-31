-- Picker over nvim's built-in keys, read from `:help index`. Enter opens the
-- key's help page. Entries in that file look like this, with an optional note
-- number and the description sometimes wrapped onto lines indented by 3+ tabs:
--   |CTRL-W_v|	CTRL-W v	   split current window vertically
--   |gq|		gq{motion}	2  format Nmove text
local M = {}

local ENTRY_PATTERN = "^|(%S+)|\t+([^\t]+)\t+(.*)$"
local WRAPPED_PATTERN = "^\t\t\t+%s*(%S.*)$"
local NOTE_PATTERN = "^%s*[12]%s%s+"
-- The `:` commands start here; they aren't keys
local EX_COMMANDS_PATTERN = "%*ex%-cmd%-index%*"
-- Stands in for the description when it is wrapped entirely onto the next line
local NBSP = "\u{a0}"
-- Fits nearly all keys, in characters
local KEY_WIDTH = 24

local function parse_entry(line)
	local tag, key, desc = line:gsub(NBSP, " "):match(ENTRY_PATTERN)
	if not tag then
		return nil
	end
	-- Help tags are prefixed with their mode (`i_CTRL-R`), except in normal mode
	local mode = tag:match("^([icvo])_") or "n"
	return { tag = tag, mode = mode, key = vim.trim(key), desc = vim.trim((desc:gsub(NOTE_PATTERN, ""))) }
end

local function parse_index(lines)
	local keys, current = {}, nil
	for _, line in ipairs(lines) do
		if line:find(EX_COMMANDS_PATTERN) then
			break
		end
		local wrapped = line:match(WRAPPED_PATTERN)
		if wrapped and current then
			current.desc = vim.trim(current.desc .. " " .. wrapped)
		else
			current = parse_entry(line)
			table.insert(keys, current)
		end
	end
	return keys
end

-- The tag goes after a tab, which hides it from the picker (see `--with-nth`)
local function format_key(key)
	return ("%s │ %-" .. KEY_WIDTH .. "s │ %s\t%s"):format(key.mode, key.key, key.desc, key.tag)
end

local function open_help(selected)
	if selected[1] then
		vim.cmd.help(selected[1]:match("\t(.*)$"))
	end
end

function M.entries()
	local index_path = vim.env.VIMRUNTIME .. "/doc/index.txt"
	return vim.tbl_map(format_key, parse_index(vim.fn.readfile(index_path)))
end

function M.pick()
	require("fzf-lua").fzf_exec(M.entries(), {
		prompt = "Built-in keys> ",
		actions = { ["enter"] = open_help },
		fzf_opts = { ["--delimiter"] = "\t", ["--with-nth"] = "1", ["--no-multi"] = true },
	})
end

return M
