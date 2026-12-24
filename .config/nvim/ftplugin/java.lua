-- nvim-jdtls configuration for Java files
-- This runs every time a Java buffer is opened.
-- jdtls is excluded from mason-lspconfig's automatic_enable so it is
-- managed entirely here (allows workspace-aware root detection via bemol).

local jdtls = require('jdtls')

-- Unique data directory per project (avoids reindexing when switching projects)
local project_name = vim.fn.fnamemodify(vim.fn.getcwd(), ':p:h:t')
local workspace_dir = vim.fn.stdpath('data') .. '/jdtls-workspaces/' .. project_name

local bemol_folders, brazil_ws = require('bemol').ws_root_folders(vim.fs.dirname(vim.api.nvim_buf_get_name(0)))

-- In a Brazil workspace one jdtls serves every package; elsewhere, root at the project
local root_dir = brazil_ws or require('jdtls.setup').find_root({
  '.project',        -- bemol generates this
  'build.gradle.kts',
  'build.gradle',
  'settings.gradle.kts',
  'settings.gradle',
  'pom.xml',
  '.git',
})

local config = {
  -- Mason's jdtls wrapper picks the per-OS launcher config
  cmd = { 'jdtls', '--jvm-arg=-Xmx2g', '-data', workspace_dir },
  root_dir = root_dir,
  -- jdtls ignores shutdown while importing; a leftover server locks the shared -data workspace
  exit_timeout = true,
  init_options = {
    workspaceFolders = vim.tbl_map(vim.uri_from_fname, bemol_folders),
  },
  settings = {
    java = {
      -- Let bemol-generated .classpath/.settings handle most config
      configuration = {
        -- Detect runtimes installed on the system
        runtimes = {},
      },
      eclipse = { downloadSources = true },
      maven = { downloadSources = true },
      references = { includeDecompiledSources = true },
      format = { enabled = true },
      signatureHelp = { enabled = true },
      completion = {
        favoriteStaticMembers = {
          'org.junit.Assert.*',
          'org.junit.jupiter.api.Assertions.*',
          'org.mockito.Mockito.*',
        },
      },
      sources = {
        organizeImports = {
          starThreshold = 9999,
          staticStarThreshold = 9999,
        },
      },
    },
  },
  capabilities = require('cmp_nvim_lsp').default_capabilities(),
}

if brazil_ws then
  -- Bemol's .classpath is the project model; jdtls's Gradle and Maven import fail outside brazil-build
  -- and overwrite Bemol's .project and .classpath
  config.settings.java.import = { gradle = { enabled = false }, maven = { enabled = false } }
  -- jdtls reads import settings only from initialize; nvim-jdtls sends settings after it
  config.init_options.settings = config.settings
end

jdtls.start_or_attach(config)
