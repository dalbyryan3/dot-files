local lazypath = vim.fn.stdpath('data') .. '/lazy/lazy.nvim'
local uv = vim.uv or vim.loop

-- Auto-install lazy.nvim if not present
if not uv.fs_stat(lazypath) then
  print('Installing lazy.nvim....')
  vim.fn.system({
    'git',
    'clone',
    '--filter=blob:none',
    'https://github.com/folke/lazy.nvim.git',
    '--branch=stable',
    lazypath,
  })
  print('Done.')
end

vim.opt.rtp:prepend(lazypath)

-- Always show the sign column so diagnostics don't shift the display
vim.opt.signcolumn = 'yes'
-- Lower CursorHold delay for faster document highlight (default 4000ms)
vim.opt.updatetime = 300

if vim.g.neovide then
  -- Neovide draws Nerd Font glyphs itself; terminals need a Nerd Font installed
  vim.g.have_nerd_font = true
  vim.g.neovide_cursor_animation_length = 0
  vim.g.neovide_position_animation_length = 0
  vim.g.neovide_scroll_animation_length = 0
  -- Neovide forwards keys as-is, so Cmd-V needs a mapping: https://neovide.dev/faq.html
  vim.keymap.set({ 'n', 'i', 'v', 't' }, '<D-v>', function()
    vim.api.nvim_paste(vim.fn.getreg('+'), true, -1)
  end, { silent = true, desc = 'Paste' })
  -- nvim_paste does not insert into the command line
  vim.keymap.set('c', '<D-v>', '<C-R>+', { desc = 'Paste' })
  vim.keymap.set({ 'n', 'i', 'v' }, '<D-s>', vim.cmd.write, { desc = 'Save' })
end

require('lazy').setup({
  -- Colorscheme (overrides .vimrc's joshdick/onedark.vim which remains for plain vim)
  {
    'navarasu/onedark.nvim',
    lazy = false,
    priority = 1000,
    config = function()
      vim.cmd([[set termguicolors]])
      require('onedark').setup({
        style = 'dark',
        -- Comment/@comment/@lsp.type.comment all paint comments (LSP semantic tokens win when attached)
        highlights = {
          Comment = { fg = '$fg' },
          ['@comment'] = { fg = '$fg' },
          ['@comment.documentation'] = { fg = '$fg' },
          ['@lsp.type.comment'] = { fg = '$fg' },
        },
      })
      require('onedark').load()
    end,
  },
  -- Tpope essentials (mirror .vimrc for nvim-specific loading)
  {'tpope/vim-commentary'},
  {'tpope/vim-sleuth'},
  {'tpope/vim-fugitive'},
  {'tpope/vim-obsession'},
  {'tpope/vim-surround'},
  {'tpope/vim-repeat'},
  {'tpope/vim-unimpaired'},
  {'tpope/vim-eunuch'},
  {'tpope/vim-vinegar'},
  {'tpope/vim-flagship'},
  {'tpope/vim-tbone'},
  {'tpope/vim-rsi'},
  {'tpope/vim-abolish'},
  { 'lewis6991/gitsigns.nvim', config = true },
  {'ntpeters/vim-better-whitespace'},
  {'junegunn/fzf'},
  {'junegunn/fzf.vim'},
  -- LSP infrastructure
  {'mason-org/mason.nvim'},
  {'mason-org/mason-lspconfig.nvim'},
  {'neovim/nvim-lspconfig'},
  -- Java LSP (ftplugin-driven, not auto-enabled by mason-lspconfig)
  {'mfussenegger/nvim-jdtls'},
  -- Autocompletion
  {'hrsh7th/nvim-cmp'},
  {'hrsh7th/cmp-nvim-lsp'},
  {'hrsh7th/cmp-buffer'},
  {'hrsh7th/cmp-cmdline'},
  {'hrsh7th/cmp-vsnip'},
  {'hrsh7th/vim-vsnip'},
  -- UI
  {
    'folke/trouble.nvim',
    dependencies = { 'nvim-tree/nvim-web-devicons' },
    opts = vim.g.have_nerd_font and {} or {
      icons = {
        indent = { fold_open = 'v ', fold_closed = '> ' },
        folder_open = '',
        folder_closed = '',
      },
      -- Same groups as the default diagnostics mode, minus the file icon
      modes = {
        diagnostics = { groups = { { 'directory' }, { 'filename', format = '{basename} {count}' } } },
      },
    },
  },
  {
    'akinsho/bufferline.nvim',
    version = '*',
    -- Off by default; load with :Lazy load bufferline.nvim
    lazy = true,
    dependencies = { 'nvim-tree/nvim-web-devicons' },
    opts = vim.g.have_nerd_font and {} or {
      options = {
        show_buffer_icons = false,
        buffer_close_icon = 'x',
        close_icon = 'x',
        left_trunc_marker = '<',
        right_trunc_marker = '>',
      },
    },
  },
  {
    'OXY2DEV/markview.nvim',
    lazy = false,
  },
  {
    'windwp/nvim-autopairs',
    event = 'InsertEnter',
    config = true,
  },
  {
    'lukas-reineke/indent-blankline.nvim',
    main = 'ibl',
  },
  {
    'nvim-treesitter/nvim-treesitter',
    branch = 'main',
    lazy = false,
    build = ':TSUpdate',
    config = function()
      vim.api.nvim_create_autocmd('FileType', {
        callback = function(ev)
          if pcall(vim.treesitter.start, ev.buf) and ev.match ~= 'java' then
            vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
          end
        end,
      })
    end,
  },
})

---
-- LSP setup (native Neovim 0.11+ pattern, replaces lsp-zero)
---

-- Advertise cmp capabilities to all language servers
local lsp_capabilities = require('cmp_nvim_lsp').default_capabilities()
vim.lsp.config('*', {
  capabilities = lsp_capabilities,
})

-- Per-server configuration via vim.lsp.config (replaces lsp-zero handlers)
vim.lsp.config('lua_ls', {
  settings = {
    Lua = {
      runtime = { version = 'LuaJIT' },
      workspace = {
        library = vim.api.nvim_get_runtime_file('', true),
        checkThirdParty = false,
      },
    },
  },
})

vim.lsp.config('basedpyright', {
  settings = {
    basedpyright = {
      analysis = {
        typeCheckingMode = 'standard',
      },
    },
  },
})

vim.lsp.config('smithy_ls', {
  cmd = { 'smithy-language-server' },
})

-- Mason installs servers, mason-lspconfig auto-enables them via vim.lsp.enable()
require('mason').setup({
  -- A tool installed outside Mason wins, e.g. a tree-sitter CLI built where Mason's binary cannot run
  PATH = 'append',
  pip = {
    install_args = { '--constraint', os.getenv('HOME') .. '/.config/pip/constraints.txt' },
  },
})
-- c, lua, vim, vimdoc, query, markdown, and markdown_inline ship with Neovim
local ts_parsers = {
  'java', 'kotlin',
  'javascript', 'typescript', 'html',
  'elixir', 'heex',
  'smithy',
}
local function install_ts_parsers()
  require('nvim-treesitter').install(ts_parsers)
end
local function tree_sitter_runs()
  return vim.fn.executable('tree-sitter') == 1 and vim.system({ 'tree-sitter', '--version' }):wait().code == 0
end
if tree_sitter_runs() then
  install_ts_parsers()
else
  local registry = require('mason-registry')
  registry.refresh(vim.schedule_wrap(function()
    local pkg = registry.get_package('tree-sitter-cli')
    -- Mason's prebuilt binary needs a recent glibc, so it does not run on older systems
    local function install_or_warn()
      if tree_sitter_runs() then
        return install_ts_parsers()
      end
      vim.notify('tree-sitter CLI unavailable, so only built-in parsers work. Install it, e.g. with Rust:'
        .. ' cargo install tree-sitter-cli --locked', vim.log.levels.WARN)
    end
    if pkg:is_installed() then
      return install_or_warn()
    end
    pkg:install({}, vim.schedule_wrap(install_or_warn))
  end))
end

require('mason-lspconfig').setup({
  ensure_installed = {
    'ts_ls', 'basedpyright', 'ruby_lsp', 'smithy_ls',
    'kotlin_language_server', 'eslint', 'lua_ls', 'jdtls',
  },
  -- jdtls is managed by nvim-jdtls via ftplugin, not auto-enabled here
  automatic_enable = {
    exclude = { 'jdtls' },
  },
})

-- LSP keymaps and document highlight on attach
vim.api.nvim_create_autocmd('LspAttach', {
  callback = function(ev)
    local opts = { buffer = ev.buf }
    vim.keymap.set('n', 'gd', vim.lsp.buf.definition, opts)
    vim.keymap.set('n', 'gh', vim.lsp.buf.hover, opts)
    vim.keymap.set('n', 'gr', vim.lsp.buf.references, opts)
    vim.keymap.set('n', 'gz', vim.lsp.buf.rename, opts)
    vim.keymap.set('n', 'g.', vim.lsp.buf.code_action, opts)
    vim.keymap.set('n', 'tr', function() require('trouble').toggle('diagnostics') end, opts)

    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    for _, folder in ipairs(require('bemol').ws_root_folders(vim.fs.dirname(ev.file))) do
      local known = vim.iter(client and client.workspace_folders or {}):any(function(f) return f.name == folder end)
      if not known then
        vim.lsp.buf.add_workspace_folder(folder)
      end
    end

    -- Highlight other references of symbol under cursor
    if client and client:supports_method('textDocument/documentHighlight') then
      vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
        buffer = ev.buf,
        -- recheck live clients (autocmd survives LspStop/restart/crash)
        callback = function()
          for _, c in ipairs(vim.lsp.get_clients({ bufnr = 0 })) do
            if c:supports_method('textDocument/documentHighlight') then
              vim.lsp.buf.document_highlight()
              return
            end
          end
        end,
      })
      vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
        buffer = ev.buf,
        callback = vim.lsp.buf.clear_references,
      })
    end
  end,
})

---
-- Document highlight (native, replaces vim-illuminate)
---
local exclude_highlight_ft = { 'help', 'git', 'markdown', 'snippets', 'text',
  'gitconfig', 'alpha', 'dashboard', 'dirbuf', 'dirvish', 'fugitive' }

vim.api.nvim_set_hl(0, 'LspReferenceText', { link = 'Visual' })
vim.api.nvim_set_hl(0, 'LspReferenceRead', { link = 'Visual' })
vim.api.nvim_set_hl(0, 'LspReferenceWrite', { link = 'Visual' })

vim.api.nvim_create_autocmd('ColorScheme', {
  pattern = '*',
  callback = function()
    vim.api.nvim_set_hl(0, 'LspReferenceText', { link = 'Visual' })
    vim.api.nvim_set_hl(0, 'LspReferenceRead', { link = 'Visual' })
    vim.api.nvim_set_hl(0, 'LspReferenceWrite', { link = 'Visual' })
  end,
})

require('ibl').setup({
  indent = { char = '|' },
  scope = { enabled = true },
  exclude = {
    filetypes = exclude_highlight_ft,
    buftypes = { 'terminal' },
  },
})

---
-- Autocompletion config
---
local cmp = require('cmp')

cmp.setup({
  snippet = {
    expand = function(args)
      vim.fn['vsnip#anonymous'](args.body)
    end,
  },
  mapping = cmp.mapping.preset.insert({
    ['<Tab>'] = cmp.mapping(function(fallback)
      if cmp.visible() then
        local entry = cmp.get_selected_entry()
        if not entry then
          cmp.select_next_item({ behavior = cmp.SelectBehavior.Insert })
        else
          cmp.confirm()
        end
      else
        fallback()
      end
    end, { 'i', 's', 'c' }),
    ['<C-u>'] = cmp.mapping.scroll_docs(-4),
    ['<C-d>'] = cmp.mapping.scroll_docs(4),
    ['<C-Space>'] = cmp.mapping.complete(),
    ['<C-c>'] = cmp.mapping.abort(),
    -- cmdline only
    ['<C-n>'] = { c = cmp.mapping.select_next_item() },
    ['<C-p>'] = { c = cmp.mapping.select_prev_item() },
    ['<C-e>'] = { c = cmp.mapping.abort() },
    ['<C-y>'] = { c = cmp.mapping.confirm({ behavior = cmp.ConfirmBehavior.Insert, select = true }) },
  }),
  sources = cmp.config.sources({
    { name = 'nvim_lsp' },
    { name = 'vsnip' },
  }, {
    {
      name = 'buffer',
      option = {
        get_bufnrs = function()
          return vim.api.nvim_list_bufs()
        end,
      },
    },
  }),
  experimental = {
    ghost_text = true,
  },
})

cmp.setup.cmdline('/', {
  sources = { { name = 'buffer' } },
})

cmp.setup.cmdline(':', {
  sources = cmp.config.sources(
    { { name = 'path' } },
    { { name = 'cmdline' } }
  ),
})

vim.api.nvim_create_autocmd('BufReadPost', {
  callback = function(ev) require('bemol').watch(ev.file) end,
})

-- :Files over the git-tracked files of every Brazil workspace package, per the fzf.vim README "Customizing Files command" example
vim.cmd([[
command! -bang WFiles
  \ if empty(findfile('packageInfo', '.;')) | echohl WarningMsg | echom 'Not in Brazil workspace' | echohl None |
  \ else | call fzf#vim#files(fnamemodify(findfile('packageInfo', '.;'), ':p:h'),
  \ fzf#vim#with_preview({'source': 'for d in src/*/; do git -C "$d" ls-files | sed "s|^|$d|"; done'}), <bang>0) | endif
]])

-- Fugitive only marks visible status windows stale on save; reload them now
vim.api.nvim_create_autocmd('BufWritePost', {
  callback = function(ev) vim.fn['fugitive#DidChange'](ev.buf) end,
})
