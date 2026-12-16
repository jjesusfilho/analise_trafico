-- Word: página da capa (imagem inserida por finalizar_docx.ps1), sumário, listas e notas de fonte
local function cru(x) return pandoc.RawBlock("openxml", x) end
local function campo(instr)
  return cru('<w:p><w:r><w:fldChar w:fldCharType="begin" w:dirty="true"/></w:r><w:r><w:instrText xml:space="preserve">' .. instr ..
    '</w:instrText></w:r><w:r><w:fldChar w:fldCharType="separate"/></w:r><w:r><w:t>Clique com o botão direito e escolha Atualizar campo.</w:t></w:r><w:r><w:fldChar w:fldCharType="end"/></w:r></w:p>')
end
local function titulo(t) return pandoc.Div({pandoc.Para({pandoc.Str(t)})}, pandoc.Attr("", {}, {["custom-style"] = "Titulo Lista"})) end

local function solta(l)
  for _, item in ipairs(l.content) do for i, b in ipairs(item) do if b.t == "Plain" then item[i] = pandoc.Para(b.content) end end end
  return l
end

function Pandoc(doc)
  doc = doc:walk({BulletList = solta, OrderedList = solta})
  doc.blocks = doc.blocks:map(function(b)
    if b.t == "Para" and b.content[1] and b.content[1].text == "Fonte:" then return pandoc.Div({b}, pandoc.Attr("", {}, {["custom-style"] = "Fonte"})) end
    return b
  end)
  local secao = cru('<w:p><w:pPr><w:spacing w:before="0" w:after="0" w:line="20" w:lineRule="exact"/><w:sectPr><w:pgSz w:w="11906" w:h="16838"/>' ..
    '<w:pgMar w:top="1701" w:right="1134" w:bottom="1134" w:left="1701" w:header="0" w:footer="0" w:gutter="0"/></w:sectPr></w:pPr></w:p>')
  local ini = {secao, titulo("Sumário"), campo('TOC \\o "1-2" \\h \\z \\u')}
  for i, b in ipairs(ini) do table.insert(doc.blocks, i, b) end
  doc.meta.title, doc.meta.subtitle, doc.meta.author, doc.meta.date = nil, nil, nil, nil
  return doc
end
