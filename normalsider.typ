// normalsider.typ
//
// Tæller normalsider efter SOP-reglerne (SOP-bogen, afsnittet "Længde"):
//   * 1 normalside = 2400 anslag inkl. mellemrum.
//   * Forside, indholdsfortegnelse, noter (fodnoter), litteraturliste,
//     figurer, tabeller og bilag tæller ikke med.
//   * Symbolsprog (matematik og kode): læreplanen for Studieområdet htx
//     (4.2.1) siger, at det KAN opgøres efter areal i stedet for anslag.
//     Begge dele kan vælges med indstillingerne `kode` og `formler`:
//       "areal"  (standard): fylder en beregning en halv side, tæller den
//                som en halv normalside.
//       "anslag": tegnene tælles som almindelige anslag (kode inkl. mellemrum
//                og indrykning, uden linjeskift; formler: hvert symbol = 1).
//
// Brug:
//   #import "normalsider.typ": normalsider, normalsider-slut, normalsider-tal
//   ... forside med #normalsider-tal() ...
//   #show: normalsider        // alt herefter tælles ...
//   #show: normalsider.with(kode: "anslag", formler: "anslag") // anden optælling
//   ...
//   #normalsider-slut         // ... indtil hertil (sæt den før litteraturlisten)
//
// Sådan tælles:
//   * Brødtekst og overskrifter: anslag inkl. mellemrum, som de står på siden
//     (gentagne mellemrum og linjeskift i kildekoden tæller som ét mellemrum).
//   * Kode i linjen (#raw("x") eller `x`): anslag, som almindelig tekst.
//   * Formler i linjen ($x$): arealet = bredde × én linjehøjde.
//   * Formler på egen linje ($ x $) og kodeblokke: arealet = højde (+ afstanden
//     over/under) × hele tekstbredden.
//   * Arealet regnes om til sider ved at dele med tekstområdet på en side
//     (siden minus margener).
//   * Springes over: indholdsfortegnelse, figurer (inkl. billedtekst),
//     tabeller, fodnoter, kildehenvisninger ([1]), billeder.

#let _ANSLAG = 2400

#let _anslag = state("normalsider-anslag", 0)
#let _areal = state("normalsider-areal", ()) // (page, y, sider) pr. formel/kodeblok
#let _sektioner = state("normalsider-sektioner", ()) // (level, title, anslag) pr. overskrift
#let _aktiv = state("normalsider-aktiv", false)
#let _i-areal = state("normalsider-i-areal", 0) // dybde: > 0 betyder "inde i noget, der ikke tælles igen"
#let _tilstand = state("normalsider-tilstand", (kode: "areal", formler: "areal"))

// ---------------------------------------------------------------- tekst --

#let _slut-vaerdi = "normalsider-slut"
// Markører rundt om indhold, der tælles separat (fx kodebokse), så teksten
// inde i dem ikke også tælles som brødtekst.
#let _skjul-start = "normalsider-skjul-start"
#let _skjul-slut = "normalsider-skjul-slut"
#let normalsider-slut = [#metadata(_slut-vaerdi)<normalsider-slut>#_aktiv.update(false)]

#let _spring-over = (
  math.equation, raw, figure, table, footnote, outline, page, bibliography,
  cite, ref, image, place, metadata,
)
#let _skift = (parbreak, pagebreak, colbreak)
#let _blokke = (
  block, list.item, enum.item, terms.item, grid, grid.cell, table.cell,
  align, pad, box, stack,
)
#let _felter = ("body", "children", "child", "term", "description")

// Teksten, som den ser ud på siden: et mellemrum tæller kun mellem to
// stykker tekst i samme afsnit. Returnerer (tekst før første overskrift,
// og én tekst pr. overskrift: (level, title, tekst)).
#let _opdel(items) = {
  let sektioner = ((level: 0, title: none, tekst: ""),)
  let venter = false
  let startet = false
  let skjult = 0
  for it in items {
    if it.kind == "stop" { break }
    if it.kind == "skjul" { skjult += 1; continue }
    if it.kind == "vis" { skjult -= 1; continue }
    if skjult > 0 and it.kind != "heading" { continue }
    if it.kind == "heading" {
      sektioner.push((level: it.level, title: it.title, tekst: ""))
      venter = false
      startet = false
    } else if it.kind == "text" {
      let s = it.text.replace(regex("[\r\n]"), "")
      if s == "" { continue }
      if venter and startet { sektioner.last().tekst += " " }
      sektioner.last().tekst += s
      venter = false
      startet = true
    } else if it.kind == "space" {
      venter = true
    } else if it.kind == "break" {
      venter = false
      startet = false
    }
  }
  sektioner
}

#let _streng(items) = _opdel(items).map(x => x.tekst).join(" ").trim()

#let _flad(c) = {
  let t = type(c)
  if c == none { return () }
  if t == str { return ((kind: "text", text: c),) }
  if t == int or t == float or t == symbol { return ((kind: "text", text: str(c)),) }
  if t == array { return c.map(_flad).flatten() }
  if t != content { return () }

  let fn = c.func()
  let navn = repr(fn)
  if fn == metadata and c.value == _slut-vaerdi { return ((kind: "stop"),) }
  if fn == metadata and c.value == _skjul-start { return ((kind: "skjul"),) }
  if fn == metadata and c.value == _skjul-slut { return ((kind: "vis"),) }
  // Kode i linjen er en del af sætningen og tælles som tekst.
  if fn == raw and not c.at("block", default: false) { return ((kind: "text", text: c.text.replace(regex("\s+"), " ")),) }
  if navn == "space" or fn == linebreak { return ((kind: "space"),) }
  if fn in _skift { return ((kind: "break"),) }
  if fn == smartquote { return ((kind: "text", text: "\""),) }
  if fn in _spring-over { return () }
  if fn == heading {
    let niveau = if c.has("level") and c.level != auto { c.level } else {
      c.at("depth", default: 1) + c.at("offset", default: 0)
    }
    let titel = _streng(_flad(c.body))
    return ((kind: "heading", level: niveau, title: titel), .._flad(c.body), (kind: "break"))
  }
  if c.has("text") and type(c.text) == str { return ((kind: "text", text: c.text),) }

  let ud = ()
  let blok = fn in _blokke
  if blok { ud.push((kind: "break")) }
  for f in _felter {
    if not c.has(f) { continue }
    let v = c.at(f)
    if f == "children" and navn != "sequence" and type(v) == array {
      for barn in v {
        ud += _flad(barn)
        ud.push((kind: "break"))
      }
    } else {
      ud += _flad(v)
    }
  }
  if blok { ud.push((kind: "break")) }
  ud
}

// ---------------------------------------------------------------- areal --

// Al kode (raw) inde i et stykke indhold, som én tekst.
#let _kode-tekst(c) = {
  if type(c) == array { return c.map(_kode-tekst).join("") }
  if type(c) != content { return "" }
  if c.func() == raw { return c.text }
  let ud = ""
  for (k, v) in c.fields() {
    if type(v) == content or type(v) == array { ud += _kode-tekst(v) }
  }
  ud
}
// Anslag i kode: alt inkl. mellemrum og indrykning, men ikke linjeskift.
#let _kode-anslag(t) = t.replace(regex("[\r\n]"), "").clusters().len()

// Tegn i en formel: hvert tal, bogstav og symbol tæller 1.
#let _formel-tegn(c) = {
  if type(c) == str { return c.replace(regex("\s"), "").clusters().len() }
  if type(c) == symbol { return 1 }
  if type(c) == array { return c.map(_formel-tegn).sum(default: 0) }
  if type(c) != content { return 0 }
  if c.has("text") and type(c.text) == str { return _formel-tegn(c.text) }
  let n = 0
  for (k, v) in c.fields() {
    if k in ("block", "numbering", "supplement", "number-align", "alt") { continue }
    if type(v) in (content, array, str, symbol) { n += _formel-tegn(v) }
  }
  n
}
#let _margen(side) = {
  let m = page.margin
  let standard = 2.5 / 21 * calc.min(page.width, page.height)
  let v = if type(m) == dictionary {
    m.at(side, default: m.at(if side in ("left", "right") { "x" } else { "y" }, default: m.at("rest", default: auto)))
  } else { m }
  if v == auto { standard } else if type(v) == relative { v.length.to-absolute() } else { v.to-absolute() }
}
#let _tekstbredde() = page.width - _margen("left") - _margen("right")
#let _teksthoejde() = page.height - _margen("top") - _margen("bottom")

// Tilføjer et areal (i sider) hvis vi er i den talte del.
#let _registrer(bredde, hoejde) = {
  if _aktiv.get() and _i-areal.get() == 0 {
    let a = (bredde / _tekstbredde()) * (hoejde / _teksthoejde())
    let p = here().position()
    _areal.update(x => x + ((page: p.page, y: p.y, a: a),))
  }
}

// Tilføjer et antal anslag (omregnet til sider) som "symbolsprog".
#let _registrer-anslag(n) = {
  if _aktiv.get() and _i-areal.get() == 0 {
    let p = here().position()
    _areal.update(x => x + ((page: p.page, y: p.y, a: n / _ANSLAG),))
  }
}

// Tæl et vilkårligt indhold efter areal (fx en kodeboks med ramme).
// Med kode: "anslag" tælles koden inde i stedet som anslag.
// Indholdet inde i tælles ikke igen.
#let normalsider-areal(body) = {
  context {
    if _tilstand.get().kode == "anslag" {
      _registrer-anslag(_kode-anslag(_kode-tekst(body)))
    } else {
      let h = measure(block(width: _tekstbredde(), body)).height
      _registrer(_tekstbredde(), h + par.spacing.to-absolute())
    }
  }
  [#metadata(_skjul-start)]
  _i-areal.update(x => x + 1)
  body
  _i-areal.update(x => x - 1)
  [#metadata(_skjul-slut)]
}

// ---------------------------------------------------------------- brug ---

// ------------------------------------------------- tal pr. afsnit ------

#let _foer(a, b) = a.page < b.page or (a.page == b.page and a.y < b.y)

#let _formater(x, decimaler) = {
  let s = str(calc.round(x, digits: decimaler))
  let dele = s.split(".")
  let rest = if dele.len() > 1 { dele.at(1) } else { "" }
  while rest.len() < decimaler { rest += "0" }
  if decimaler > 0 { dele.at(0) + "," + rest } else { dele.at(0) }
}

// Normalsider for afsnittet under overskriften `h` (inkl. underafsnit),
// eller none hvis overskriften ikke er i den talte del.
#let _afsnit(h, alle) = {
  let titel = _streng(_flad(h.body))
  let niveau = h.level
  let pos = h.location().position()
  // Hvilken forekomst af netop denne titel er det?
  let nr = alle.filter(x => x.level == niveau and _streng(_flad(x.body)) == titel and _foer(x.location().position(), pos)).len()
  let sek = _sektioner.final()
  let fundet = sek.enumerate().filter(((i, x)) => x.level == niveau and x.title == titel)
  if nr >= fundet.len() { return none }
  let k = fundet.at(nr).at(0)
  // Tekst: egen tekst + alle dybere underafsnit.
  let anslag = sek.at(k).anslag
  let j = k + 1
  while j < sek.len() and sek.at(j).level > niveau {
    anslag += sek.at(j).anslag
    j += 1
  }
  // Areal: alt mellem overskriften og næste overskrift på samme/højere niveau.
  let slut = query(<normalsider-slut>)
  let grænse = if slut.len() > 0 { slut.first().location().position() } else { none }
  for x in alle {
    let xp = x.location().position()
    if x.level <= niveau and _foer(pos, xp) {
      if grænse == none or _foer(xp, grænse) { grænse = xp }
      break
    }
  }
  let areal = _areal.final().filter(e => not _foer(e, pos) and (grænse == none or _foer(e, grænse))).map(e => e.a).sum(default: 0.0)
  anslag / _ANSLAG + areal
}

// Tegnes ovenpå hver side: tallet i højre margen ud for hver overskrift.
#let _margen-tal(decimaler) = context {
  let side = here().page()
  let alle = query(heading)
  let her = alle.filter(h => h.location().page() == side)
  for h in her {
    let n = _afsnit(h, alle)
    if n == none { continue }
    let p = h.location().position()
    let midt = measure(h).height / 2 - 4.5pt // midt ud for overskriftens linje
    place(top + left, dx: page.width - _margen("right") + 6pt, dy: p.y + midt, box(width: _margen("right") - 10pt,
      text(size: 9pt, fill: rgb("#c0392b"), weight: if h.level == 1 { "bold" } else { "regular" })[
        #_formater(n, decimaler) ns
      ]))
  }
}

// ---------------------------------------------------------------- brug ---

// afsnit: vis normalsider pr. overskrift i højre margen (til at holde øje
// med længden; sæt den til false før aflevering).
// kode / formler: "areal" (standard) eller "anslag", se øverst.
#let normalsider(body, afsnit: false, decimaler: 2, kode: "areal", formler: "areal") = {
  assert(kode in ("areal", "anslag"), message: "kode skal være \"areal\" eller \"anslag\"")
  assert(formler in ("areal", "anslag"), message: "formler skal være \"areal\" eller \"anslag\"")
  _tilstand.update((kode: kode, formler: formler))
  let sektioner = _opdel(_flad(body))
  _sektioner.update(sektioner.slice(1).map(x => (level: x.level, title: x.title, anslag: x.tekst.clusters().len())))
  _anslag.update(sektioner.map(x => x.tekst.clusters().len()).sum())
  _aktiv.update(true)

  // Arealet registreres FØR formlen/koden, så det hører til afsnittet, den står i.
  // (Registreret efter, havnede en formel sidst i et afsnit i det næste afsnit.)
  // Formler inde i en formel (fx en #let med $...$) tælles ikke igen.
  show math.equation.where(block: false): it => {
    context {
      if formler == "anslag" { _registrer-anslag(_formel-tegn(it.body)) } else {
        let m = measure(it)
        let linje = 1em.to-absolute() + par.leading.to-absolute()
        _registrer(m.width, calc.max(m.height, linje))
      }
    }
    _i-areal.update(x => x + 1)
    it
    _i-areal.update(x => x - 1)
  }
  show math.equation.where(block: true): it => {
    context {
      if formler == "anslag" { _registrer-anslag(_formel-tegn(it.body)) } else {
        _registrer(_tekstbredde(), measure(it).height + par.spacing.to-absolute())
      }
    }
    _i-areal.update(x => x + 1)
    it
    _i-areal.update(x => x - 1)
  }
  // Figurer, tabeller, fodnoter og indholdsfortegnelsen tæller ikke med,
  // heller ikke formler eller kode inde i dem.
  // Kode i en figur (kodestykke) tæller dog stadig efter areal, for det er kode, ikke en illustration.
  show figure: it => if it.kind == raw { it } else { _i-areal.update(x => x + 1); it; _i-areal.update(x => x - 1) }
  show table: it => { _i-areal.update(x => x + 1); it; _i-areal.update(x => x - 1) }
  show footnote.entry: it => { _i-areal.update(x => x + 1); it; _i-areal.update(x => x - 1) }
  show outline: it => { _i-areal.update(x => x + 1); it; _i-areal.update(x => x - 1) }
  show raw.where(block: true): it => {
    context {
      if kode == "anslag" { _registrer-anslag(_kode-anslag(it.text)) } else {
        _registrer(_tekstbredde(), measure(it).height + par.spacing.to-absolute())
      }
    }
    _i-areal.update(x => x + 1)
    it
    _i-areal.update(x => x - 1)
  }

  if afsnit {
    set page(foreground: _margen-tal(decimaler))
    body
  } else {
    body
  }
}

// Detaljer: (anslag, tekst-sider, areal-sider, i-alt)
#let normalsider-detaljer() = {
  let a = _anslag.final()
  let ar = _areal.final().map(e => e.a).sum(default: 0.0)
  (anslag: a, tekst: a / _ANSLAG, areal: ar, i-alt: a / _ANSLAG + ar)
}

// Antal normalsider med `decimaler` decimaler og dansk komma, fx "17,43".
#let normalsider-tal(decimaler: 2) = context _formater(normalsider-detaljer().i-alt, decimaler)
