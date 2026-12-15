-- Inserisce il codice dello script senza eseguirlo durante il render.
local parts, current = {}
for line in io.lines("materials/lab02/tutorial_completo.R") do
  local name = line:match("^# @lab02 (%w+)$")
  if name then
    assert(not parts[name], "Sezione LAB02 duplicata: " .. name)
    current = {}
    parts[name] = current
  elseif current then
    table.insert(current, line)
  end
end

function CodeBlock(block)
  local name = block.text:match("^# @lab02 (%w+)%s*$")
  if name then
    local lines = assert(parts[name], "Sezione LAB02 mancante: " .. name)
    block.text = table.concat(lines, "\n"):match("^%s*(.-)%s*$")
    return block
  end
end
