--- @since 26.9.1
-- usage.yazi: what takes the space here?
-- On the hovered folder: its total size and the biggest entries inside it.
-- On a selection: the total of all selected items.
-- Sizes come from `du -b -x` (apparent size, stays on one filesystem), run in the
-- background so Yazi never blocks. Unreadable folders are skipped quietly.

local TOP = 8 -- how many of the biggest entries to list

-- Selected paths, or the hovered one. Runs in the sync context (reads cx).
local targets = ya.sync(function()
	local tab, paths = cx.active, {}
	for _, url in pairs(tab.selected) do
		paths[#paths + 1] = tostring(url)
	end
	local h = tab.current.hovered
	if #paths == 0 and h then
		paths[1] = tostring(h.url)
		return paths, h.cha.is_dir
	end
	return paths, false
end)

-- 1536 → "1.5K", like ls -h. string.format("%.1f") would follow the locale's
-- decimal comma, so the decimal is built by hand.
local function readable(n)
	local units = { "B", "K", "M", "G", "T" }
	local i = 1
	while n >= 1024 and i < #units do
		n, i = n / 1024, i + 1
	end
	if i == 1 then return string.format("%dB", n) end
	local tenths = math.floor(n * 10 + 0.5)
	return string.format("%d.%d%s", tenths // 10, tenths % 10, units[i])
end

local function du(args)
	local out = Command("du"):arg(args):stdout(Command.PIPED):stderr(Command.NULL):output()
	local rows = {}
	if not out then return rows end
	for size, path in out.stdout:gmatch("(%d+)\t([^\n]+)") do
		rows[#rows + 1] = { size = tonumber(size), path = path }
	end
	return rows
end

local function notify(content, timeout)
	ya.notify { title = "Disk usage", content = content, timeout = timeout or 10 }
end

return {
	entry = function()
		local paths, is_dir = targets()
		if #paths == 0 then return end

		if #paths == 1 and is_dir then
			local dir = paths[1]
			-- One level deep (-a: files too): each child's total, then the folder itself (last line)
			local rows = du { "-a", "-b", "-x", "-d1", "--", dir }
			if #rows == 0 then return notify("Could not read " .. dir) end
			local total = table.remove(rows)
			table.sort(rows, function(a, b) return a.size > b.size end)
			local lines = { readable(total.size) .. "  " .. dir, "" }
			for i = 1, math.min(TOP, #rows) do
				local r = rows[i]
				local pct = total.size > 0 and math.floor(r.size * 100 / total.size + 0.5) or 0
				lines[#lines + 1] = string.format("%7s %3d%%  %s", readable(r.size), pct, r.path:match("[^/]+$"))
			end
			if #rows > TOP then lines[#lines + 1] = string.format("… and %d more", #rows - TOP) end
			return notify(table.concat(lines, "\n"))
		end

		-- Files or a selection: -c adds a "total" line at the end
		local args = { "-s", "-b", "-x", "-c", "--" }
		for _, p in ipairs(paths) do args[#args + 1] = p end
		local rows = du(args)
		if #rows == 0 then return notify("Could not read the selection") end
		local total = rows[#rows].size
		local what = #paths == 1 and paths[1]:match("[^/]+$") or (#paths .. " items")
		notify(readable(total) .. "  " .. what, 5)
	end,
}
