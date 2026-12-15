-- Inserisce i blocchi R dei tutorial nelle pagine Quarto senza eseguirli.
-- Nel QMD: un blocco r contenente soltanto '# @lab03 nome' o '# @lab04 nome'.
-- Nello script: lo stesso commento apre il blocco, il marker successivo lo chiude.
local paths = {
  lab03 = "materials/lab03/analisi_guidata.R",
  lab04 = "materials/lab04/lab04_guidato.R"
}
local cache = {}

local function read_parts(lab)
  if cache[lab] then return cache[lab] end
  local f = assert(io.open(paths[lab], "r"), "Tutorial non trovato: " .. paths[lab])
  local parts, current = {}, nil
  for line in f:lines() do
    local marker_lab, name = line:match("^#%s+@(lab0[34])%s+([%w_%-]+)%s*$")
    if marker_lab then
      assert(marker_lab == lab, "Marker del laboratorio errato: " .. line)
      assert(not parts[name], "Marker duplicato: " .. lab .. " " .. name)
      current = {}
      parts[name] = current
    elseif current then
      table.insert(current, line)
    end
  end
  f:close()
  cache[lab] = parts
  return parts
end

function CodeBlock(block)
  local lab, name = block.text:match("^%s*#%s+@(lab0[34])%s+([%w_%-]+)%s*$")
  if not lab then return nil end
  local parts = read_parts(lab)
  local lines = assert(parts[name], "Marker mancante: " .. lab .. " " .. name)
  local code = table.concat(lines, "\n"):match("^%s*(.-)%s*$")
  assert(code ~= "", "Blocco vuoto: " .. lab .. " " .. name)
  block.text = code
  return block
end
