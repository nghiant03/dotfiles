local path = vim.fs.joinpath(vim.fn.stdpath("config"), "pkg.json")
local ok, manifest = pcall(vim.json.decode, vim.fn.readblob(path))
assert(ok, path .. ": " .. tostring(manifest))
assert(type(manifest) == "table" and vim.islist(manifest.dependencies), path .. ": expected a dependencies array")

local specs = vim.tbl_map(function(dependency)
  assert(
    type(dependency) == "table" and type(dependency.src) == "string" and dependency.src ~= "",
    path .. ": expected a dependency source"
  )
  local version = dependency.version
  if version ~= nil then
    assert(type(version) == "string", path .. ": expected a version string for " .. dependency.src)
    version = version:match("^'(.+)'$") or vim.version.range(version)
    assert(version, path .. ": invalid version for " .. dependency.src)
  end
  return { src = dependency.src, version = version }
end, manifest.dependencies)

require("config.hooks")
vim.pack.add(specs, { load = false, confirm = false })

require("plugins.ai")
require("plugins.cmp")
require("plugins.dap")
require("plugins.editing")
require("plugins.git")
require("plugins.lsp")
require("plugins.navigation")
require("plugins.theme")
require("plugins.treesitter")
require("plugins.type.csv")
require("plugins.type.jupyter")
require("plugins.type.md")
require("plugins.type.python")
require("plugins.type.tex")
require("plugins.ui")
