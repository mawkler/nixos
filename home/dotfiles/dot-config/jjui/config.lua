-- Shrink the preview so that the log is at least
-- `min_log_width` columns wide and the preview at most
-- `max_preview_width` columns wide. Terminals narrower than
-- `min_terminal_width` are left alone, since the same percentage is used for
-- the height when the preview is at the bottom (`P`) and it would get too short.
-- This is only evaluated at startup since jjui has no resize hook
local function limit_preview_width(config, limits)
  local tty = io.popen("stty size < /dev/tty 2>/dev/null")
  local cols = tty and tonumber((tty:read("*a") or ""):match("%d+%s+(%d+)"))
  if tty then tty:close() end
  if not cols or cols < limits.min_terminal_width then
    return
  end

  -- + 1 since the pane separator takes up one of the columns
  local max_for_log = math.floor(100 - (limits.min_log_width + 1) * 100 / cols)
  local max_for_preview = math.floor(limits.max_preview_width * 100 / cols)
  config.preview.width_percentage = math.min(config.preview.width_percentage, max_for_log, max_for_preview)
end

function setup(config)
  limit_preview_width(config, {
    min_terminal_width = 150,
    min_log_width = 70,
    max_preview_width = 100,
  })

  config.action("copy-change-id", function()
    local id = context.change_id()
    if id then
      copy_to_clipboard(id)
      flash("Copied: " .. id)
    end
  end, { desc = "copy change id", key = "Y", scope = "revisions" })

  config.action("copy-bookmark", function()
    local id = context.change_id()
    -- Close the bookmark pane so that `by` behaves like a single command
    jjui.ui.toggle_bookmark_pane()
    if not id then
      return
    end

    -- `closest_bookmark` is a revset alias defined in home/jj.nix
    local out, err = jj(
      "log", "-r", "closest_bookmark(" .. id .. ")", "--no-graph", "--ignore-working-copy", "--color",
      "never", "-T", 'local_bookmarks.map(|b| b.name() ++ "\n").join("")'
    )
    if err then
      flash({ text = err, error = true })
      return
    end

    local bookmarks = split_lines(out or "")
    if #bookmarks == 0 then
      flash("No bookmarks on " .. id .. " or its ancestors")
      return
    end

    local bookmark
    if #bookmarks > 1 then
      bookmark = choose({ options = bookmarks, title = "Copy bookmark" })
      if not bookmark then
        return
      end
    end

    copy_to_clipboard(bookmark)
    flash("Copied: " .. bookmark)
  end, { desc = "copy closest bookmark", key = "y", scope = "bookmark_pane" })

  -- View the diff in diffnav (file tree + fuzzy file search) instead of the
  -- built-in diff view.
  -- https://github.com/idursun/jjui/issues/366
  config.action("diffnav", function()
    local id = context.change_id()
    if not id then return end

    if os.execute("command -v diffnav >/dev/null 2>&1") ~= 0 then
      flash({ text = "diffnav is not installed", error = true })
      return
    end

    exec_shell("jj diff -r " .. id .. " --git | diffnav")
  end, { desc = "diff (diffnav)", key = "d", scope = "revisions" })

  -- Remove the revision's workspaces, including their directories on disk. Skips
  -- `default` since jj refuses to remove the workspace containing the repo, and
  -- the current one since jjui is running in it
  config.action("remove-workspaces", function()
    local id = context.change_id()
    if not id then return end

    local out, err = jj(
      "log", "-r", id, "--no-graph", "--ignore-working-copy", "--color", "never", "-T",
      'working_copies.filter(|w| !w.current_workspace() && stringify(w.name()) != "default")'
      .. '.map(|w| stringify(w.name()) ++ "\n").join("")'
    )
    if err then
      flash({ text = err, error = true })
      return
    end

    local workspaces = split_lines(out or "")
    if #workspaces == 0 then
      flash("No removable workspaces on " .. id)
      return
    end

    local remove = "Remove " .. table.concat(workspaces, ", ")
    if choose({ options = { remove, "Cancel" }, title = "Delete workspace from disk?" }) ~= remove then
      return
    end

    jj_async("workspace", "remove", unpack(workspaces))
    jjui.builtin.revisions.refresh()
  end, { desc = "remove workspaces", key = "w", scope = "revisions" })

  -- In the file details view, split the checked files (or the file under the
  -- cursor) out of the revision without opening the description editor
  -- (`true` as editor keeps the pre-filled description).
  config.action("details_split_no_editor", function()
    local files = context.checked_files()
    if #files == 0 then
      local file = context.file()
      if not file then
        flash("No file selected")
        return
      end
      files = { file }
    end

    local args = { "split", "-r", context.change_id(), "--config", "ui.editor='true'" }
    for _, file in ipairs(files) do
      table.insert(args, 'file:"' .. file:gsub("\\", "\\\\"):gsub('"', '\\"') .. '"')
    end

    jj_interactive(args)
    jjui.builtin.revisions.details.cancel()
    jjui.builtin.revisions.refresh()
  end, { key = "s", scope = "revisions.details", desc = "split (no editor)" })

  -- In the file details view, open the file under the cursor in $EDITOR. Note
  -- that this edits the file in the working copy, not in the selected revision
  config.action("details_edit_file", function()
    local file = context.file()
    if not file then
      flash("No file selected")
      return
    end

    -- File paths are relative to the repo root, which might not be the cwd
    local root, err = jj("root")
    if err then
      flash({ text = err, error = true })
      return
    end
    local path = root:gsub("%s+$", "") .. "/" .. file

    exec_shell((os.getenv("EDITOR") or "vim") .. " '" .. path:gsub("'", "'\\''") .. "'")
  end, { key = "e", scope = "revisions.details", desc = "edit file" })

  -- In the file details view, abandon only the checked files (or the file under
  -- the cursor). Restoring the files from the parent is the same as abandoning
  -- their changes
  config.bind({
    key = "a",
    action = "revisions.details.restore",
    scope = "revisions.details",
    desc = "abandon files",
  })

  -- The file details view only leaks keys to the `ui` scope, not `revisions`,
  -- so the default `u` (undo) needs binding there too
  config.bind({
    key = "u",
    action = "ui.open_undo",
    scope = "revisions.details",
    desc = "undo",
  })

  -- Operation modes don't fall back to `revisions`, so each needs binding;
  -- these are the scopes that bind pgup/pgdown to revisions.page_* by default
  for _, scope in ipairs({
    "revisions", "revisions.rebase", "revisions.squash", "revisions.revert",
    "revisions.duplicate", "revisions.abandon", "revisions.absorb", "revisions.set_parents",
    "revisions.diff_range", "revisions.new_between", "revisions.bookmark_target",
  }) do
    config.bind({ key = "ctrl+f", action = "revisions.page_down", scope = scope, desc = "page down" })
    config.bind({ key = "ctrl+b", action = "revisions.page_up", scope = scope, desc = "page up" })
  end
  -- Swap the inline describe defaults so that enter accepts and alt+enter
  -- inserts a new line
  config.bind({
    key = "enter",
    action = "revisions.inline_describe.accept",
    scope = "revisions.inline_describe",
    desc = "accept",
  })
  config.bind({
    key = "alt+enter",
    action = "revisions.inline_describe.new_line",
    scope = "revisions.inline_describe",
    desc = "new line",
  })
end
