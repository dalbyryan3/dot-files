-- Brazil workspace support, active only when a Bemol-generated .bemol directory
-- exists above the current file: https://w.amazon.com/bin/view/Bemol/#HnvimbuiltinLSP
local M = {}

function M.ws_root_folders(path)
  local bemol_dir = vim.fs.find('.bemol', { upward = true, type = 'directory', path = path })[1]
  if not bemol_dir then
    return {}
  end
  local file = io.open(bemol_dir .. '/ws_root_folders', 'r')
  if not file then
    return {}
  end
  local folders = {}
  for line in file:lines() do
    table.insert(folders, line)
  end
  file:close()
  return folders, vim.fs.dirname(bemol_dir)
end

-- Runs `bemol --watch` in the Brazil workspace holding path, once per workspace across nvim instances
function M.watch(path)
  local root = vim.fs.root(vim.fn.fnamemodify(path, ':p'), 'packageInfo')
  if not root or vim.fn.executable('bemol') == 0 then
    return
  end
  -- Not in .bemol, which bemol recreates on every run
  local pidfile = vim.fn.stdpath('state') .. '/bemol-watch' .. root:gsub('/', '%%') .. '.pid'
  local pid = vim.fn.filereadable(pidfile) == 1 and tonumber(vim.fn.readfile(pidfile)[1])
  if pid and vim.uv.kill(pid, 0) == 0 then
    return
  end
  local job = vim.fn.jobstart({ 'bemol', '--watch' }, {
    cwd = root,
    on_exit = function(_, code)
      if code ~= 0 and vim.v.exiting == vim.NIL then
        vim.notify('bemol --watch exited with code ' .. code, vim.log.levels.WARN)
      end
    end,
  })
  vim.fn.writefile({ tostring(vim.fn.jobpid(job)) }, pidfile)
end

return M
