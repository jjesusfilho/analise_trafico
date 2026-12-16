#show: doc => relatorio(
  titulo: "$title$",
  subtitulo: "$subtitle$",
  autor: "$for(by-author)$$it.name.literal$$sep$, $endfor$",
  doc,
)
