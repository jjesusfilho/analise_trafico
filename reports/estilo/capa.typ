// Capa do relatório: usada no PDF e exportada como imagem para o Word
#let capa(titulo: "", subtitulo: "", autor: "", local: "São Paulo, 2026") = page(
  paper: "a4", margin: 0pt, footer: none, header: none,
  fill: gradient.linear(rgb("#1414d2"), rgb("#33128f"), rgb("#7a2470"), rgb("#b8324f"), angle: 60deg),
)[
  #let ouro = rgb("#f5c518")
  // Balança estilizada, em linhas translúcidas
  #let t = stroke(paint: rgb(255, 255, 255, 55), thickness: 7pt, cap: "round")
  #place(dx: 297pt, dy: 120pt, line(start: (0pt, 0pt), end: (0pt, 330pt), stroke: t))
  #place(dx: 130pt, dy: 160pt, line(start: (0pt, 0pt), end: (334pt, 0pt), stroke: t))
  #place(dx: 285pt, dy: 96pt, circle(radius: 12pt, stroke: t))
  #for x in (130pt, 464pt) {
    place(dx: x, dy: 160pt, line(start: (0pt, 0pt), end: (-62pt, 140pt), stroke: t))
    place(dx: x, dy: 160pt, line(start: (0pt, 0pt), end: (62pt, 140pt), stroke: t))
    place(dx: x - 74pt, dy: 300pt, curve(stroke: t, curve.line((148pt, 0pt)), curve.cubic((138pt, 54pt), (10pt, 54pt), (0pt, 0pt))))
  }
  #place(dx: 48pt, dy: 500pt, box(width: 480pt)[
    #set par(leading: .5em, justify: false)
    #set text(font: "Verdana", fill: white)
    #text(size: 27pt, weight: "bold", titulo)
    #v(4pt) #line(length: 120pt, stroke: 2.5pt + ouro) #v(4pt)
    #text(size: 15pt, subtitulo) #v(2pt)
    #text(size: 12pt, autor) \
    #text(size: 12pt, fill: ouro, local)
  ])
  // Faixa geométrica
  #place(bottom, rect(width: 100%, height: 92pt, fill: rgb("#000066"))[])
  #let cores = (ouro, rgb("#00b894"), rgb("#4d8df0"), rgb("#f0489b"))
  #for i in range(7) {
    let c = cores.at(calc.rem(i, 4))
    let x = i * 85.1pt
    for k in range(3) {
      let r = 36pt - k * 11pt
      let forma = if calc.rem(i, 3) == 0 { circle(radius: r, stroke: 3.5pt + c) } else if calc.rem(i, 3) == 1 { rotate(45deg, square(size: r * 1.42, stroke: 3.5pt + c)) } else { square(size: r * 2, stroke: 3.5pt + c) }
      place(bottom + left, dx: x, dy: 0pt, box(width: 85.1pt, height: 92pt, align(center + horizon, forma)))
    }
  }
]
