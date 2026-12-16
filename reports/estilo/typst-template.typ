#import "estilo/capa.typ": capa

#let relatorio(titulo: "", subtitulo: "", autor: "", doc) = {
  let navy = rgb("#000080")
  let ouro = rgb("#f5c518")
  set document(title: titulo, author: autor)
  set text(font: "Arial", size: 12pt, lang: "pt", region: "BR", hyphenate: true)
  capa(titulo: titulo, subtitulo: subtitulo, autor: autor)
  // ABNT: 3 cm (superior e esquerda) e 2 cm (inferior e direita)
  set page(paper: "a4", margin: (top: 3cm, left: 3cm, right: 2cm, bottom: 2cm), numbering: "1", number-align: center)
  set par(justify: true, leading: .88em, spacing: 1.25em)
  set heading(numbering: "1.1")
  show heading: set text(font: "Verdana", fill: navy, weight: "bold", hyphenate: false)
  show heading: set par(justify: false, leading: .5em)
  show heading.where(level: 1): it => {
    pagebreak(weak: true)
    block(width: 100%, below: 1.6em, {
      block(below: 1em, text(size: 16pt, if it.numbering != none [#counter(heading).display() #h(.5em) #it.body] else { it.body }))
      line(length: 100%, stroke: 1.6pt + ouro)
    })
  }
  show heading.where(level: 2): it => block(above: 1.8em, below: 1.1em, text(size: 12.5pt, it))
  show link: set text(fill: navy)
  show ref: set text(fill: navy)
  set list(indent: .6em, spacing: 1.1em)
  set enum(indent: .6em, spacing: 1.1em)
  // Tabelas e figuras
  set table(stroke: (x, y) => if y == 0 { (top: 1pt, bottom: .6pt) }, inset: (x: 5pt, y: 4.5pt))
  show table: it => block(stroke: (bottom: 1pt), it)
  show table: set text(size: 9.5pt, hyphenate: false)
  show table: set par(justify: false, leading: .55em)
  show figure.caption: set text(size: 10.5pt)
  show figure.caption: set par(leading: .55em, justify: false)
  show figure: set block(above: 1.6em, below: .8em)
  show figure.where(kind: "quarto-float-tbl"): set block(breakable: false)
  // Nota de fonte: parágrafo que começa com "Fonte:"
  show regex("^Fonte: .*"): set text(size: 10pt)
  // Listas iniciais
  {
    show heading.where(level: 1): set heading(numbering: none, outlined: false)
    show outline.entry.where(level: 1): set text(weight: "bold")
    show outline: set par(leading: .7em, justify: false)
    outline(title: "Sumário", depth: 2, indent: 1.2em)
    show outline.entry: set text(weight: "regular")
    outline(title: "Lista de Figuras", target: figure.where(kind: "quarto-float-fig"))
    outline(title: "Lista de Tabelas", target: figure.where(kind: "quarto-float-tbl"))
  }
  doc
}
