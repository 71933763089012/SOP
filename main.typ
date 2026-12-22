#set document(title: "Nisseleg", author: "Albert Vinther", date: datetime(
  day: 22,
  month: 12,
  year: 2026,
  hour: 14,
  minute: 0,
  second: 0,
))

#import "normalsider.typ": normalsider, normalsider-areal, normalsider-detaljer, normalsider-slut, normalsider-tal
#import "@preview/lilaq:0.6.0" as lq
#import "@preview/tiaoma:0.4.0"

#let authors = [#context document.author.join(", ", last: " og ")]
#let smallTtiel = context document.title

// Math
#show math.equation: it => {
  show regex("\d+\.\d+"): it => {
    show ".": { "," + h(0pt) }
    it
  }
  it
}
#show highlight: it => [#box(fill: it.fill, stroke: it.stroke, radius: it.radius, outset: 2pt)[#it.body]]

// Code block
#let codeBlock(linjetal: true, kode) = normalsider-areal(block(
  stroke: 1pt + black,
  inset: if linjetal { (left: 12pt + 2.2em, rest: 12pt) } else { 12pt },
  width: 100%,
  fill: blue.darken(65%).transparentize(80%),
)[
  #set align(left)
  #show raw.line: it => {
    if linjetal {
      box(width: 0pt, move(dx: -3em, box(width: 2.2em, align(right, text(fill: luma(110))[#it.number]))))
    }
    it.body
  }
  #kode
])

#let _bilag-nummer(nums) = "Bilag " + nums.slice(1).map(str).join(".")
#let bilag(l: 0, titel) = heading(
  level: l + 2,
  supplement: [Bilag],
  numbering: (..nums) => _bilag-nummer(nums.pos()) + ":",
  titel,
)

#show outline.entry: it => {
  if it.element.func() == heading and it.element.supplement == [Bilag] {
    link(it.element.location(), it.indented(none, it.prefix() + [ ] + it.inner()))
  } else { it }
}

#show figure.where(kind: raw): set figure(supplement: [Kodestykke])

// Default page layout
#set page(
  header: context {
    if counter(page).get().first() > 0 {
      text(size: 11pt)[#smallTtiel #h(1fr) #authors\ #pad(line(length: 100%), top: -5pt, bottom: -8pt)]
    }
  },
  footer: context {
    let page = counter(page).get().first()
    if page > 0 {
      align(
        if calc.odd(page) { left } else { right },
        text(size: 11pt)[Side #page],
      )
    }
  },
  margin: (top: 2cm, bottom: 2cm),
)

// Indholdsfortegnelse
#let indholdsfortegnelse(min: none, max: none) = page(layout(område => {
  let toc(s) = block(width: område.width, text(size: s, outline(title: "Indholdsfortegnelse")))
  let højde(s) = measure(toc(s)).height
  let standard = text.size

  let x = højde(standard) / område.height
  let størrelse(k) = {
    let mål = k * område.height - (k - 1) * 1.5 * standard
    let (lav, høj) = (standard / 20, standard * 5)
    for _ in range(18) {
      let midt = (lav + høj) / 2
      if højde(midt) <= mål { lav = midt } else { høj = midt }
    }
    lav
  }
  let k = calc.max(1, calc.floor(x))
  let s = størrelse(k)
  let s2 = størrelse(k + 1)
  if calc.abs((s2 - standard).pt()) < calc.abs((s - standard).pt()) { s = s2 }

  if min != none { s = calc.max(s, min) }
  if max != none { s = calc.min(s, max) }
  text(size: s, outline(title: "Indholdsfortegnelse"))
}))

// Kilder
#let _fodnote-tal(n) = "[" + str(n) + "]"
#set footnote(numbering: _fodnote-tal)

#let source(key, supplement: auto) = {
  let tag = (key: key, side: repr(supplement))
  [#metadata(tag)<kilde-brug>]
  context {
    let side = here().page()
    let tidligere = query(selector(<kilde-brug>).before(here())).filter(m => (
      m.value == tag and m.location().page() == side
    ))
    if tidligere.len() <= 1 {
      footnote(if supplement == auto { cite(key) } else { cite(key, supplement: supplement) })
    } else {
      let første = tidligere.first().location()
      let nr = counter(footnote).at(første).first() + 1
      h(0pt, weak: true) + super(link(første, _fodnote-tal(nr)))
    }
  }
}

// Referencer
#show ref: it => {
  if it.element == none {
    source(it.target, supplement: it.supplement)
  } else if it.element.func() == heading and it.element.supplement == [Bilag] {
    let tekst = if it.supplement == auto {
      _bilag-nummer(counter(heading).at(it.element.location()))
    } else { it.supplement }
    link(it.target, tekst)
  } else if it.element.func() == heading and it.element.numbering == none {
    let tekst = if it.supplement == auto { ["#it.element.body"] } else { it.supplement }
    link(it.target, tekst)
  } else if it.element.func() == math.equation and it.element.numbering == none {
    let tekst = if it.supplement == auto { [$display(it.element.body)$] } else { it.supplement }
    link(it.target, tekst)
  } else {
    it
  }
}

// Fodnoter
#show footnote.entry: it => context {
  let loc = it.note.location()
  let side = loc.page()
  let numre = query(footnote)
    .filter(f => f.location().page() == side)
    .map(f => counter(footnote).at(f.location()).first())
  let bredde = calc.max(..numre.map(n => measure(_fodnote-tal(n)).width))
  let mellemrum = measure[a b].width - measure[ab].width
  grid(
    columns: (bredde, 1fr),
    column-gutter: mellemrum,
    link(loc, _fodnote-tal(counter(footnote).at(loc).first())), it.note.body,
  )
}

// Overskrifter og tekst
#set text(lang: "da", size: 12pt)
// Level 1:
#show heading.where(level: 1): set text(
  size: 22pt,
  weight: "bold",
  fill: blue.darken(40%),
)
#show heading.where(level: 1): set block(
  above: 18pt,
  below: 12pt,
)
// Level 2:
#show heading.where(level: 2): set text(
  size: 16pt,
  weight: "bold",
  fill: blue.darken(40%),
)
#show heading.where(level: 2): set block(
  above: 14pt,
  below: 9pt,
)
// Level 3:
#show heading.where(level: 3): set text(
  size: 13pt,
  weight: "bold",
  fill: blue.darken(40%),
)
#show heading.where(level: 3): set block(
  above: 14pt,
  below: 9pt,
)


// Forside
#page(
  margin: (top: 3.4cm, bottom: 3cm),
  header: [#pad(align(center + bottom)[#image("assets/Top.png")], top: 0.5cm, bottom: -0.5cm)],
  footer: [
    #grid(
      columns: (1fr, auto, 1fr),
      rows: auto,
      align: (left, center, right),
      [#align(bottom)[#pad([#context document.date.display()], bottom: 1cm)]],
      [#pad(image("assets/Bottom.png"), bottom: 0.5cm, top: -0.5cm)],
      [#align(bottom)[#pad(
        [#normalsider-tal() normalsider\ #context calc.round(normalsider-detaljer().i-alt * 2400) anslag],
        bottom: 1cm,
      )]],
    )
  ],
)[
  #set line(stroke: rgb("#4472C4"), length: 100%)
  #align(top + center)[
    #line()
    #pad(text(size: 18pt)[#title()], y: 8pt)
    #line()
  ]
  #align(horizon + center)[
    #show figure.caption: it => {
      set text(size: 9pt, style: "italic", fill: rgb("#475368"))
      set align(center)
      it
    }
    #figure(pad(image("assets/SecretSanta.png"), y: 5pt), caption: [#cite(<front-page-image>, form: "full")])
  ]
  #align(bottom + center)[
    #line()
    #set text(size: 14pt)
    #grid(
      columns: (1fr, 12pt, 1fr),
      rows: auto,
      gutter: 4pt,
      align: (right, center, left),
      [Skrevet af], [:], [#authors],
      [Fag], [:], [Matematik A og Programmering B],
      [Vejledere], [:], [Mirsad Kadribasic],
      [Skole], [:], [Aarhus Gymnasium, Aarhus C],
      [Klasse], [:], [24htcE],
    )
    #line()
  ]
]

// Opgaveformulering
#counter(page).update(1)
#page(margin: 0pt, header: none, footer: none)[
  #place(hide(heading(outlined: false)[Opgaveformulering]))
  #image("Opgaveformulering.pdf", width: 100%, height: 100%)
]

// Herfra tælles normalsider
#show: normalsider.with(kode: "anslag", formler: "anslag")

#heading(outlined: false)[Resumé]
Denne SOP undersøger hvordan deltagere i nisseleg bliver fordelt når man skiftes til at tage et navn fra en skål. Denne proces er nemlig ikke retfærdig. Dette er et relativt simpelt problem at løse teoretisk, men hvis man i praksis gerne vil kende sandsynlighedsfordelingen, ville det tage ufatteligt lang tid at udregne når der er mange deltagere.

SOP'en finder derfor alternative og mere komplicerede måder at udregne denne sandsynlighedsfordeling, men hvor at tidskompleksiteten er betydeligt lavere end for den naive metode.\
For at gøre det bliver der brugt flere sandsynlighedsteoretiske metoder til deduktivt at udlede matematiske formler, og der bliver analyseret programmer der bruger logikken bag den matematiske teori, til at designe den hurtige og den komplette algoritme.

Den naive metode bruger sandsynlighedstræer og har tidskompleksiteten $O(n dot n!)$, den komplette bruger stier og symmetri og har $O(n dot 2^n)$, og den hurtige deler navne op i få grupper og har $O(n^3 dot s dot 2^s)$ hvor $s$ hænger sammen med informationen.

Alle tre metoder bliver sammenlignet, både for udregningstiden per sandsynlighedsfordeling, men også for deres resultater der også bliver sammenlignet med en simulering af nisselegstrækninger for at sikre at resultaterne passer med virkeligheden, hvilket de gør.

Det bliver fundet at den bedste metode er en hybrid af den komplette og hurtige metode da den komplette metode er hurtigere med meget information og få deltagere, men af de to alene er den hurtige metode den bedste.\
Disse nye metoder kan udregne fordelingsmatricen på millisekunder til få minutter med mange personer og meget information. Med ingen information bliver fordelingsmatricen udregnet på under ét sekund af den hurtige metode for $30$ deltagere, og med information tager det $26$ sekunder at udregne den for $25$ deltagere.

// Indholdsfortegnelse
#indholdsfortegnelse()

// Resten af opgaven
= Introduktion
Du kender nok til nisseleg, den leg klassekamerater eller medarbejdere nogle gange leger op til jul.\
Præmissen er simpel: en gruppe af personer aftaler at give gaver til én anden person hver, hvor man ikke ved hvem man får gaver fra.\
Der er generelt to måder at vælge hvem der er nisse for hvem:
+ Én person bliver valgt som ansvarlig og vedkommende fordeler og fortæller alle hvem de er blevet nisse for.
+ Hvis der ingen ansvarlig er, skriver alle deres navn på en seddel der bliver lagt i en skål. Så skiftes man til at tage en seddel fra skålen. Hvis man trækker sit eget navn, lægger man det tilbage og trækker et nyt, og hvis den sidste trækker sit eget navn, lægges alle navne tilbage i skålen og der trækkes om.

Denne SOP beskæftiger sig kun med scenarie 2.

En stor del af nisseleg er anonymiteten, men scenarie 2 giver faktisk ikke komplet anonymitet @crane2017[s. 293]. Kig på de to første personer der trækker et navn fra skålen.\
Det antages at man trækker fuldstændigt tilfældigt blandt navne i skålen. Den første person der trækker, har lige stor sandsynlighed for at trække alle andre navne end sit eget, men når den næste person trækker, er den første persons navn med sikkerhed stadigvæk er i skålen, mens et andet navn er væk.

Derudover ved man for eksempel at den sidste person _ikke_ trak sig selv, og man ved også hvem man selv trak, og denne information ændrer også sandsynlighedsfordelingen.

Det at regne ud hvad den faktiske sandsynlighed er, er faktisk relativt let hvis man bruger den simpleste måde#footnote[Fremover kaldt for den "naive" metode.], men den kræver $O(n dot n!)$ udregninger hvor $n$ er antallet af personer der deltager. For 30 personer vil denne metode tage længere tid om at færdiggøre end $10^7$ gange universets alder ved en milliard operationer i sekundet#footnote[$30 dot 30! approx 8 dot 10^33$ operationer.].

Denne SOP vil undersøge alternative metoder til at udregne disse sandsynligheder, med det mål at udregne denne sandsynlighedsfordeling på under ét sekund for 30 personer.

== Afgrænsning
Denne SOP behandler kun scenariet hvor der ikke er nogen central enhed der fordeler nisserne og hvor det antages at personerne vælger fuldstændigt tilfældigt fra skålen. Det vil blive besluttet hvilken algoritme der er den bedste baseret på tidskompleksiteten for én udregning af fordelingsmatricen og metodens evne til at modtage information. Fordelingsmatricen vil være bestående af brøker der på den måde har ubegrænset præcision.\
Alle metoderne vil blive testet op til 30 personer#footnote[Eller indtil én fordelingsmatrix ikke kan udregnes på under 5 minutter eller løber tør for hukommelse.]. Metoderne blev også testet med og uden information. Simuleringsmetoden har ikke eksakte svar, men er med i diskussionen for at sammenligne eksakte svar med estimationer.

== Opgavens opbygning
SOP'en redegør først for den relevante matematiske teori i @sandsynlighedsteori hvorefter den analyserer hver af de 3 metoder for sig.\
Hver analyse af metoderne @naive, @complete og @fast starter med en matematisk analyse af det teoretiske grundlag for metoden, efterfulgt af en udregning af tidskompleksiteten for algoritmen. Derefter bliver der, for hver metode, lavet en analyse af et program der bruger det teoretiske grundlag fra den matematiske analyse. Her er der især fokus på lighederne mellem algoritmen og den matematiske teori.\
Alle de matematiske metoder bygger videre på metoden før.

I @kontrol bliver alle tre metoder sammenlignet med hinanden og med en simulering af nisselegstrækninger for at sikre at de alle virker korrekt. @tid[Der bliver her også udført en måling af udregningstiden for fordelingsmatricen ved de forskellige algoritmer, ved forskellige deltagere og både med og uden information].

Det bliver til sidst diskuteret i @diskussion og konkluderet @bedst[hvilken metode der er den bedste], og @simulering[den generelle tilgang af at udregne de eksakte brøker frem for at lave simuleringer] bliver også overvejet her.

= Metode
Tre forskellige matematiske metoder blev udledt deduktivt med sandsynlighedsteoretisk metoder fra @sandsynlighedsteori afsnittet, med det formål konkret at bestemme at algoritmerne vil holde for et vilkårligt antal deltagere.\
Hver matematisk metode blev omsat til algoritmer hvis teoretiske tidskompleksitet blev udregnet ved at formulere en måde at tælle baseoperationer. Hver af de tre algoritmer blev designet således at de returnerede eksakte brøker, hvilket gjorde det muligt at sammenligne dem, både med hinanden og resultaterne af mere end en million succesfulde simuleringer af nisselegstrækninger, uafhængigt af de matematiske metoder, for at afgøre om de matematiske metoder gav korrekte svar.

Algoritmerne blev hver kørt adskillige gange over en variation af deltagere og information med det formål at teste hvor lang tid én udregning af fordelingsmatricen tager og sammenligne den med den teoretiske tidskompleksitet for at bestemme hvilken algoritme der er den hurtigste under forskellige forhold og for at tage højde for de konstanter der frafalder ved udregningen af tidskompleksiteten.

Matematikken bidrager med et teoretisk grundlag og en måde at finde alternative metoder til udregningen af fordelingsmatricen.\
Programmeringen bygger på det teoretiske grundlag og relaterer det til virkeligheden ved at lave reelle beregninger og målinger og teste om teorien holder i praksis ved at finde fordelingsmatricerne når $n$ bliver større.

Denne SOP bruger anerkendte lærebøger til standardteorien og anerkendte artikler til at underbygge påstande. Formlerne udledt i SOPen er originale og bygger på egne resultater.

#pagebreak()
= Sandsynlighedsteori <sandsynlighedsteori>
== Trækninger som permutationer <trækninger-som-permutationer>
En trækning i nisseleg kan skrives som en funktion $nu$, hvor $nu(i) = "navnet som person" i "trækker"$. Hvert navn trækkes præcis én gang, så $nu$ rammer hvert navn præcis én gang. En sådan funktion fra ${0, dots, n-1}$ til sig selv kaldes en permutation.\
En permutation skrives for eksempel som $(0,2,1)$ og er en ombytning af alle elementerne i en mængde med størrelse $n$. Dette eksempel svarer til at person $0$ trak person $0$, person $1$ trak $2$ og $2$ trak $1$, men ifølge reglerne må man ikke trække sig selv, og det gjorde person $0$. En permutation hedder en fikspunktfri permutation når ingen "endte hvor de startede", altså en fikspunktfri permutation er når $nu(i) != i$ for alle $i$ i $nu$.\
Der er $n!$ permutationer af en mængde af størrelse $n$ da der først er $n$ muligheder, så $n-1$ og så videre. "$!$" hedder "Fakultet" og betyder at tage produktet af alle heltal fra $1$ til og med $n$. $0! = 1$ da den tomme delmængde kun kan fordeles på én måde @grinstead[s. 80].

Man kan tælle hvor mange fikspunktfri permutationer der er for en mængde med størrelse $n$ ved at starte med alle $n!$ permutationer og fjerne dem med fikspunkter. En permutation med fx to fikspunkter bliver trukket fra to gange. Så må man lægge den til igen, og så videre. Den teknik hedder inklusion-eksklusion og giver
$ D_n = n! dot (1 - 1/1! + 1/2! - 1/3! + dots + (-1)^n/n!). $
Parentesen er de første led i rækken for $display(e^(-1) = sum_(k in NN_0) (-1)^k/k!)$. Derfor er $D_n approx n!/e$, og cirka $37%$ af alle permutationer er fikspunktfri, uanset $n$ @grinstead[s. 105-106].

== Betinget sandsynlighed
I sandsynlighedsteori bruges notationen $P("hændelse")$ for sandsynligheden for at en hændelse i et givet udfaldsrum sker. Sandsynligheden for at person $1$ trækker person $0$ kan derfor skrives som $P("1 trækker 0")$ eller $P(nu(1) = 0)$, hvor udfaldsrummet er alle valide permutationer. I et eksempel hvor $n = 3$ kan det udregnes ved at tage sandsynligheden for at $nu = (1,0,2) "eller" (2,0,1)$. Det skrives som $P(nu = (1,0,2) "eller" nu = (2,0,1))$#footnote[Her er $P(nu = (1,0,2)) = 0$, da det vil kræve at person $2$ trækker sig selv.]. De to hændelser i eksemplet kan ikke ske samtidigt. Det kaldes disjunkte hændelser, og hvis to hændelser $A$ og $B$ er disjunkte, så er $P(A "eller" B) = P(A) + P(B)$. Dette kaldes additionsreglen. Hvis to hændelser derimod ikke er disjunkte, så gælder reglen $P(A "eller" B) = P(A) + P(B) - P(A "og" B)$ @grinstead[s. 22-24].\

Nogle gange afhænger sandsynligheden for at noget sker af om noget andet er sket. Sandsynligheden for at hændelse $A$ er sket hvis hændelse $B$ er sket, skrives som $P(A|B)$. $P(A|B)$ er sandsynligheden for at både $A$ og $B$ skete, så har man kun de tilfælde hvor begge skete, divideret med $P(B)$ for at gøre $B$ til det nye udfaldsrum, og man har formlen $display(P(A|B) = P(A "og" B) / P(B))$ @grinstead[s. 134]. To hændelser kaldes uafhængige, når $P(A|B) = P(A)$.

Med denne formel kan man komme frem til kædereglen @grinstead[s. 140]:
$
       P(A|B) & = P(A "og" B) / P(B) & arrow.l.r \
  P(A "og" B) & = P(A|B) dot P(B)
$ <kæderegel>
Kædereglen kan bruges når man kender $P(A|B)$, men ikke kender $P(A "og" B)$ og $P(B)$. Tag eksemplet: $A = "person 1 trækker 0"$, $B = "person 0 trækker 1"$. Så har man at $P(B) = 1/2$, fordi person $0$ vælger mellem navn $1$ og $2$. Derudover ved man at hvis person $0$ har taget navn $1$, så ligger ${0, 2}$ i skålen. Person $1$ trækker frit blandt de to. Derfor $P(A | B) = 1/2$, og derfor er $P(A "og" B) = 1/2 dot 1/2 = 1/4$.

Man kan udregne den generelle kæderegel @grinstead[s. 140] for $P(A_1 "og" A_2 "og" dots "og" A_n)$ ved at lade alle $A_i$ op til $A_(n-1)$ være én hændelse $alpha_(n-1)$, så har man at $P(A_1 "og" A_2 "og" dots "og" A_n) = P(alpha_(n-1)) dot P(A_n | alpha_(n-1))$, og så gør man det samme for $P(alpha_(n-1))$, og så får man at
$
  P(A_1 "og" A_2 "og" dots "og" A_n) = \
               P(A_1) dot P(A_2 | A_1) & dot P(A_3 | A_1 "og" A_2) dot dots dot P(A_n | A_1 "og" dots "og" A_(n-1))
$ <generelle-kæderegel>
Her svarer det til at hver $A_i$ er en persons træk, og så er sandsynligheden for hver permutation sandsynlighed $A_1 "og" A_2 "og" dots "og" A_n$. Den generelle kæderegel giver denne formel der giver den rekursive træstruktur som den naive metode bygger på.

== At trække forfra er at betinge
Når man trækker sit eget navn, så lægger man det tilbage igen. Det svarer til at trække ligeligt blandt alle andre navne fordi ingen af de andre navne bliver favoriseret, og et af dem ender med at blive taget.
Hvis den sidste person trækker sig selv, bliver man nødt til at starte forfra. Det giver en lignende effekt.\
Man definerer en hændelse $S = "trækningen lykkedes"$. Hvis man smider alle de fejlede forsøg væk og definerer $Z = P(S)$, så kan man sige at $P(nu|S) = P(nu)/Z$. Dette gælder fordi hvert forsøg er disjunkt og forholdet mellem hver permutation forbliver den samme. Dette svarer til $P(nu|S) = P(nu "og" S)/P(S)$. Da de permutationer hvor den sidste person trak sig selv er sorteret fra, bliver $P(nu "og" S) = P(nu)$ og man ender med $P(nu)/Z$.\
#let nuS = $display(nu_S)$
Fremover vil $nuS$ være mængden af gyldige permutationer $nu$ hvor det gælder at $P(nu "og" S) = P(nu)$.

Ved at bruge additionsreglen til at kombinere alle permutationer hvor $nu(i)=j$ får man formlen:
$ P(nu(i)=j | S) = display(sum_(nu in nuS, nu(i) = j) P(nu)) / Z $

== Fordelingsmatricen
Det endelige svar en algoritme der udregner sandsynlighedsfordelingen for nisseleg, ville være en fordelingsmatrix. Fordelingsmatricen er todimensionel, og kolonnerne er hvem der trækker, og rækkerne er hvem der bliver trukket.
#figure(
  table(
    columns: (auto, auto, auto, auto),
    table.header([trækker/\ trukket], align(bottom)[Prsn 0], align(bottom)[Prsn 1], align(bottom)[Prsn 2]),
    [Prsn 0], [$ 0% $], [$ 67% $], [$ 33% $],
    [Prsn 1], [$ 33% $], [$ 0% $], [$ 67% $],
    [Prsn 2], [$ 67% $], [$ 33% $], [$ 0% $],
  ),
  caption: [Fordelingsmatricen for $n = 3$],
  kind: table,
) <tabel_fordelingsmatrix>
På #ref(<tabel_fordelingsmatrix>) ser man fordelingsmatricen for $n = 3$. Hvis man gerne vil vide hvad sandsynligheden for at person $1$ trækker person $0$, så finder man blot feltet i kolonne $1$ og række $0$, hvilket er $67%$.\
Det er vigtigt at alle kolonner og rækker summerer til $100%$. Det er fordi at summen af en kolonne svarer til sandsynligheden for at den tilsvarende person har trukket, og summen af en række svarer til sandsynligheden for at den person er blevet trukket, og det er et krav i nisseleg at alle har trukket og er blevet trukket. Derudover kan man se at diagonalen altid er $0%$. Det er fordi der er $0%$ sandsynlighed for at man trækker sig selv.

== Tidskompleksitet <tidskompleksitet>
Tidskompleksitet er en teoretisk måde at måle tid på. Det kan være meget brugbart når man gerne vil vide hvilken algoritme der er hurtigst. Det er også muligt at måle hvor lang tid en udregning tager, men det afhænger af hvilken computer der udregner det, og fordi man derfor ikke kan sige noget om hvor lang tid et program tager at køre, er man ofte mere interesseret i hvor meget langsommere det bliver i forhold til en bestemt variabel @cormen[afsnit 2.2].

Tag for eksempel primtal. Hvis man gerne vil vide om $43$ er et primtal, så skal man tjekke om resten efter division er $0$ for alle tal mindre end eller lig med $sqrt(43)$: $43 mod 2 != 0$, $43 mod 3 != 0$ osv. Derfor tager det $sqrt(n)$ baseoperationer for at regne ud om $n$ er et primtal, og det siges derfor at denne metode er $O(sqrt(n))$ @knuth2[afsnit 4.5.4]. Hvis man så vil vide om en anden algoritme er hurtigere, udregner man blot dens tidskompleksitet og sammenligner hvilken der stiger hurtigst.

At bruge $O$ til at beskrive tidskompleksiteten kaldes "store O notation", men $O$ er kun en øvre grænse for hvor langsomt en algoritme er. Der er også store $Omega$ og store $Theta$, der giver henholdsvis en nedre grænse og en tæt grænse. Man kan kun bestemme store $Theta$ af en funktion hvis store $O$ og store $Omega$ er den samme, og så er store $Theta =$ store $O =$ store $Omega$ @cormen[afsnit 3.1].\
Definitionen for store O er at $f(n) = O(g(n))$, hvis der findes $c$ og $n_0$, så $f(n) <= c dot g(n)$ for alle $n ≥ n_0$.

For nisseleg er man interesseret i hvad tidskompleksiteten er i forhold til antallet af deltagere. Man kan hurtigt se at fordelingsmatricen har en række og en kolonne per person og derfor har størrelsen $n^2$ for $n$ personer, og fordi ethvert program skal udskrive $n^2$ sandsynligheder, og det tager mindst én operation pr. tal, så kan et program der udregner denne sandsynlighed ikke være hurtigere end $Omega(n^2)$.

Store $O$ notation ser kun på hvordan tiden vokser for store $x$, så konstanter og mindre led forsvinder, det vil sige at $3x^3-2x^2+10^10^10^10 = O(x^3)$ da når $x$ bliver større, bliver $10^10^10^10$ og $x^2$ mindre relativt til $x^3$ @cormen[afsnit 3.1].

== Simulering og usikkerhed <sim-og-usik>
En simulering vil ofte blive kørt flere gange. Hvis man siger at en simulering er kørt $N$ gange, kan man spørge hvad sandsynligheden for at en hændelse $A$ med sandsynligheden $p$ er sket præcist $eta$ gange. Så er $X$ en stokastisk variabel der "tæller" hvor mange gange den hændelse er sket. $X$ er en funktion fra udfaldsrummet til de reelle tal @grinstead[s. 1].\

Ved hver simulering kan $A$ ske, og med @generelle-kæderegel[kædereglen] ved man at sandsynligheden for at det sker de første $eta$ gange i streg og så aldrig igen derefter er $p^eta dot (1 - p)^(N-eta)$ fordi simuleringerne er uafhængige. Man ved også at alle rækkefølger hvor $A$ skete $eta$ gange er lige sandsynlige. Den sandsynlighed skal derfor ganges med antallet af måder at vælge $eta$ af de $N$ simuleringer på. Dette er $C(N, eta) = (N!)/(eta!(N-eta)!)$. Derfor er sandsynligheden for at $A$ sker $eta$ gange ved $N$ simuleringer:
$ P(X = eta) = C(N, eta) dot p^eta dot (1 - p)^(N-eta) $
hvilket er formlen for binomialfordelingen @grinstead[s. 99], se @binomialfordeling.\

#figure(
  {
    let N = 20
    let p = 0.3
    let etas = range(N + 1)
    lq.diagram(
      width: 12cm,
      height: 6cm,
      xlabel: $eta$,
      ylabel: $P(X = eta)$,
      xlim: (-1, N + 1),
      lq.bar(etas, etas.map(eta => calc.binom(N, eta) * calc.pow(p, eta) * calc.pow(1 - p, N - eta))),
    )
  },
  caption: [Binomialfordelingen for $N = 20$ og $p = 0,3$],
) <binomialfordeling>

For så at finde variansen, altså hvor meget man forventer at resultatet varierer fra det teoretiske, skal man først vide hvad der forventes. Det kan man gøre ved at tage summen over alle $eta$ ganget med sandsynligheden for at den værdi fremkommer:
$ E(X) = sum_(eta = 0)^N eta dot P(X = eta) $
$E$ er her en operation på en stokastisk variabel, der giver middelværdien af den stokastiske variabel @grinstead[s. 226].\
Variansen af $X$ er middelværdien af den kvadrerede afstand til middelværdien, skrevet som $"Var"(X) = E((X - E(X))^2)$, og spredningen er kvadratroden af variansen, $sigma(X) = sqrt("Var"(X))$. Spredningen er en slags typisk afstand mellem $X$ og dens middelværdi @grinstead[s. 257].

Hvis man kigger på én simulering, så er $P(X = 1) = p$ og $eta$ kan kun være $0$ eller $1$, så man kan skrive:
$
  "Var"(X) & = E((X - E(X))^2),                         && quad N = 1 \
           & = E((X - (0 dot (1 - p) + 1 dot p))^2),    && quad N = 1 \
           & = E((X - p)^2),                            && quad N = 1 \
           & = (0 - p)^2 dot (1 - p) + (1 - p)^2 dot p, && quad N = 1 \
           & = p (1 - p),                               && quad N = 1
$
$"Var"(X + Y) = "Var"(X) + "Var"(Y)$, hvis $X$ og $Y$ er uafhængige @grinstead[s. 259], og fordi at simuleringerne er uafhængige, så må $"Var"(X)$ være summen af $p(1-p)$ over $N$ simuleringer $= N dot p (1 - p)$.\
Hvis man så dividerer med $N^2$ på begge sider, får man $"Var"(X)/N^2 = p(1 - p)/N$, og tager man kvadratroden på begge sider, får man at $sigma(X)/N = sqrt(p(1 - p)/N)$, og da $sigma(X)/N$ svarer til den forventede spredning af den målte sandsynlighed, kan man sætte en grænse.

Til det bruger man at binomialfordelingen af $X$ ligner en normalfordeling. Fra normalfordelingen ved man, at hvis man gentog hele simuleringen mange gange, ville $X/N$ ligge inden for $plus.minus 2 sigma(X)/N$ cirka $95 %$ af gangene @grinstead[s. 334].\
$95 %$ er et relativt arbitrært tal, men det fungerer fint som en grænse. Derfor vil man gerne se at for en simulering, så er det kun $2 sqrt((hat(p)(1 - hat(p)))/N) < abs(p - hat(p))$ ved $5%$ af felterne hvor $hat(p)$ er den målte- og $p$ den teoretiske sandsynlighed.

Da $sigma(X)/N = sqrt(p(1 - p)/N)$ og $p(1- p)$ er konstant, så er spredningen proportional med $sqrt(1/N)$, altså man skal lave 100 gange så mange simuleringer for én ekstra decimal.

#pagebreak()
= Den naive metode <naive>
== Matematikken
Den simpleste måde at udregne fordelingsmatricen på er ved at lave et sandsynlighedstræ over alle mulighederne for hvert træk @grinstead[s. 24], se @sandsynlighedstræ3.
#figure(
  image("assets/probability-tree-3.png"),
  caption: [Sandsynlighedstræ for $n=3$.\ Lavet med #link("https://flowchart.fun/", "flowchart.fun")],
) <sandsynlighedstræ3>
Et sandsynlighedstræ er en simpel måde at illustrere trækningsforløb. Tag permutationen $nu = (1, 2, 0)$. Man følger blot grenene og dividerer med antallet af muligheder: $1/2 dot 1/2 dot 1 = 1/4$. Denne proces med at gange med reciprokken af antallet af muligheder ved hvert valg svarer direkte til @generelle-kæderegel[den generelle kæderegel].\
Yderst til højre er bladene med sandsynlighederne $1/2$, $1/4$ og $1/4$. Hvert blad er disjunkte, og hver permutation svarer til ét blad.\
For at tage højde for information såsom at den sidste person ikke trak sig selv, eller at $nu(i) != j$, så lader man $Z$ være summen over sandsynlighederne for hvert blad der passer med informationen, og så fjerner man de grene der ikke passer med informationen og dividerer de resterende grene med $Z$. Tag igen permutationen $nu = (1, 2, 0)$, men nu ved vi at den sidste ikke trak sig selv. Den eneste gren hvor det sker, er $(1,0,2)$ med sandsynligheden $1/4$, så $Z=1-1/4=3/4$. Vi regnede ud tidligere at $nu = (1, 2, 0)$ havde sandsynligheden $1/4$, men efter den nye information er sandsynligheden $1/4 \/ 3/4 = 1/3$.\
For så at finde $P(nu(i) = j)$, tages blot summen af sandsynlighederne for hver gren $nu$ hvor $nu(i) = j$, og der divideres med $Z$.

== Tidskompleksiteten
For at udregne fordelingsmatricen med denne metode skal man først lave et sandsynlighedstræ. Sandsynlighedstræet dækker ikke over alle $n!$ permutationer, men over alle fikspunktfri permutationer. I @trækninger-som-permutationer blev det vist at $D_n = n! dot (1 - 1/1! + dots + (-1)^n/n!)$, hvilket giver $n!/e$ når $n$ går mod uendeligt. Da $1/e$ er en konstant, frafalder den, og der er derfor $O(n!)$ grene på sandsynlighedstræet. Ved hver knude i træet skal algoritmen tjekke alle $n$ navne om de er en mulighed. Dette giver programmet tidskompleksiteten $O(n dot n!)$.\
Dette gælder dog kun hvis der ingen information er givet. Den nedre grænse for denne metode er $Omega(n^2)$ da det er muligt at give programmet nok information til at der kun er én gren med $n$ knuder der hver skal tjekke $n$ navne.

== Programmet
Et sandsynlighedstræ er blot en træstruktur der let kan beskrives af blot to klasser: en  #raw("class Tree", lang: "cs") der svarer til "Start" feltet i @sandsynlighedstræ3 og en #raw("class Branch", lang: "cs") der svarer til hver knude i sandsynlighedstræet. #raw("Branch", lang: "cs") er en rekursiv klasse der indeholder en liste af børn.

Denne træstruktur gør det muligt rekursivt at gennemgå alle grenene for hver knude ved at lave det tilsvarende antal grene indtil der ikke er flere muligheder tilbage, se @simpel-naive:
#figure(
  image("assets/Naive/simple.png"),
  caption: [Et forsimplet rutediagram over Naive-metoden fra @bilag-naive lavet med #link("https://miro.com/", "miro").\ En mere detaljeret version ligger i @bilag-naive-diagram.],
) <simpel-naive>
#pagebreak()
I @kodestykke-naive-recursive bliver træet rekursivt bygget. Der bliver holdt styr på hvem der er taget med #raw("alreadyTaken", lang: "cs") hvor den der bliver taget bliver sat til true, og #raw("Recursive", lang: "cs") køres igen hvorefter #raw("alreadyTaken", lang: "cs") backtrackes og bliver sat til false igen for på den måde at gennemgå alle muligheder. #raw("Options") inkrementeres uanset om den er udelukket eller ej, hvilket giver hver gren sin rigtige sandsynlighed.
#figure(
  codeBlock(raw(read("snippets/naive-recursive.txt"), lang: "cs")),
  caption: [#raw("void Recursive", lang: "cs") metoden der tilføjer grene i Naive metoden fra @bilag-naive],
) <kodestykke-naive-recursive>
Når fordelingsmatricen skal regnes ud, bruges @kodestykke-branch-evaluate der rekursivt gennemgår alle grene, udregner dens divisor og vægt og lægger dens vægt til dens korresponderende plads i fordelingsmatricen.\
#raw("divisor", lang: "cs") udregnes ved kædereglen. Ved hvert skridt bliver den ganget med #raw("Options", lang: "cs"), og når #raw("Options == 0", lang: "cs"), er det et blad, så den får sandsynligheden $1/"divisor"$.
#figure(
  codeBlock(raw(read("snippets/naive-branch-evaluate.txt"), lang: "cs")),
  caption: [Evaluate metoden i Branch klassen i Naive metoden fra @bilag-naive],
) <kodestykke-branch-evaluate>

#pagebreak()
= Den komplette metode <complete>
== Matematikken <complete-mat>
For at gøre processen hurtigere, må man optimere sandsynlighedstræet. Dette kan gøres ved at samle grene hvor de samme navne er blevet trukket. Hvis man kigger på sandsynlighedstræet for $n=4$ i @sandsynlighedstræ4, kan man se at hver knude "husker" hvad hver person før dem trak, men for person $2$ er det lige meget om person $0$ trak $3$ og $1$ trak $2$ eller omvendt, fordi det eneste der er relevant for person $2$ er hvilke navne der er blevet trukket ved deres tur, ikke hvilken rækkefølge.
#figure(
  layout(size => {
    let billede = image("assets/probability-tree-4.png", width: size.width)
    let (width: b, height: h) = measure(billede)
    let kasse(y) = place(top + left, dx: 0.604 * b, dy: y * h, rect(width: 0.396 * b, height: 0.195 * h, stroke: 2pt))
    box(width: b, height: h, {
      billede
      kasse(-0.016)
      kasse(0.607)
    })
  }),
  caption: [Sandsynlighedstræ for $n=4$.\ Lavet med #link("https://flowchart.fun/", "flowchart.fun")],
) <sandsynlighedstræ4>
En permutation er en "sti" igennem tilstande hvor hver tilstand er en mængde $M$ af hvem der er blevet trukket, så en trækning svarer til
$ {} arrow {nu(0)} arrow {nu(0), nu(1)} arrow dots arrow {0, 1, 2, dots, n-1} $
hvor hvert skridt kaldes en "kant" der svarer til "$|M|$ træk $nu(|M|)$", og den kant har en vægt $w(|M|, nu(|M|))$.

Hver permutation giver præcis én sti fra ${}$ til den fulde mængde og hver sti præcis én permutation. $w(i,j)$ er ikke faktoren for $i$, men for $j$, og så er den "flyttet" til kanten hvor nogen trækker $j$. Det kan man fordi at $nu$ rammer alle navne præcis én gang, og rækkefølgen er derfor irrelevant, så
$ P(nu) = product_(i=0)^(n-1) w(i, nu(i)) $

$w$ afhænger af to ting:
1. antal sedler i skålen $n - j$.
2. Om den person $i$, der trækker navn $j$, kommer før eller efter $j$ i køen.
Hvis $i$ er efter $j$, så er $j$'s seddel i skålen og $w = 1/(n-j-1)$, ellers er $w = 1/(n-j)$, se @tabel_Vægtmatricen.
$
  w(i, j) = cases(
    1/(n-j)\, & space i < j,
    1/(n-j-1)\, & space i > j,
    0\, & space i=j
  )
$
#figure(
  table(
    columns: (auto, auto, auto, auto, auto),
    table.header([$i\/j$], [Prsn 0], [Prsn 1], [Prsn 2], [Prsn 3]),
    [Prsn 0], [$ 0 $], [$ 1\/3 $], [$ 1\/3 $], [$ 1\/3 $],
    [Prsn 1], [$ 1\/3 $], [$ 0 $], [$ 1\/2 $], [$ 1\/2 $],
    [Prsn 2], [$ 1\/2 $], [$ 1\/2 $], [$ 0 $], [$ 1 $],
    [Prsn 3], [$ 1 $], [$ 1 $], [$ 1 $], [$ 0 $],
  ),
  caption: [Vægtmatricen for $n = 4$],
  kind: table,
) <tabel_Vægtmatricen>

Ny information såsom $nu(i) != j$ kan tilføres ved at give den tilsvarende kant en vægt på $0$, altså at sætte felt $(i, j)$ i vægtmatricen til $0$.

Dette er hurtigere end den naive metode, da $w(i,j)$ kun afhænger af den der trækker og den der trækkes.\
Ligesom før er $Z$ summen af vægtene af alle stier fra ${}$ til den fulde mængde.

For så at finde summen af vægtene af alle stier, hvor person $i$ trækker $j$, skal man indse at en sådan sti har én kant der går fra en mængde $M$ med $|M| = i$ og $j in.not M$ til $M union {j}$. Enhver kombination af en forstykke-sti op til $M$ og en eftersti fra $M union {j}$ er en gyldig hel sti, hvor $i$ trækker $j$.

Lad forstykkerne have vægtene $a_1, a_2, dots$ og efterstykkerne $b_1, b_2, dots$. Så er stiernes vægte $a_k dot w(i, j) dot b_l$ for alle kombinationer af $k$ og $l$. Og efter den distributive lov er
$ sum_k sum_l (a_k dot w(i, j) dot b_l) = sum_k a_k dot sum_l b_l dot w(i, j) $

Definer $f(M) = display(sum_(k in M) (w(|M| - 1, k) dot f(M\\{k}))), f({}) = 1$. Så er $f(M)$ summen over vægtene på de måder, de første $|M|$ personer kan have trukket navnene i $M$, svarende til $display(sum_k a_k)$, se @tabel_f.

#let MF = $M_"fuld"$
Lad $M_"fuld" = {0, 1, dots, n-1}$ og definer $g(M) = display(sum_(k in MF\\M) (w(|M|, k) dot g(M union {k}))), g(MF) = 1$. Så svarer $g(M)$ til $display(sum_l b_l)$ da den er summen af vægtene for trækninger der færdiggør trækningen når tallene i $M$ er trukket, se @tabel_g.
#block(breakable: false)[
  #set text(size: 9.878649pt)
  #set table(inset: (x: 4pt, y: 4pt))
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 10pt,
    align: top,
    [#figure(
      table(
        columns: (auto, auto, auto),
        table.header([$M$], [udregning], [$f(M)$]),
        [${}$], [], [$1$],
        [${0}$], [$f({}) dot w(0,0) = 1 dot 0$], [$0$],
        [${1}$], [$f({}) dot w(0,1) = 1 dot 1\/3$], [$1/3$],
        [${2}$], [$f({}) dot w(0,2) = 1 dot 1\/2$], [$1/2$],
        [${3}$], [$f({}) dot w(0,3) = 1 dot 1$], [$1$],
        [${0,1}$],
        [$
            & f({0}) dot w(1,1)       & + \
            & f({1}) dot w(1,0)       &   \
          = & 0 dot 0 + 1\/3 dot 1\/3
        $],
        [$1/9$],
        [${0,2}$],
        [$
            & f({0}) dot w(1,2)           & + \
            & f({2}) dot w(1,0)           &   \
          = & 0 dot 1\/2 + 1\/2 dot 1 \/3
        $],
        [$1/6$],
        table.cell(colspan: 3)[...],
        [${0,1,2,3}$],
        [$
          & f({0,1,2}) dot w(3,3) & + \
          & f({0,1,3}) dot w(3,2) & + \
          & f({0,2,3}) dot w(3,1) & + \
          & f({1,2,3}) dot w(3,0) &  
        $],
        [$Z$],
      ),
      caption: [Udregning for $f(M)$ for $n = 4$],
      kind: table,
    ) <tabel_f>],
    [#figure(
      table(
        columns: (auto, auto, auto),
        table.header([$M$], [udregning], [$g(M)$]),
        [${0,1,2,3}$], [], [$1$],
        [${0,1,2}$], [$g({0,1,2,3}) dot w(3,3) = 1 dot 0$], [$0$],
        [${0,1,3}$], [$g({0,1,2,3}) dot w(3,2) = 1 dot 1$], [$1$],
        [${0,2,3}$], [$g({0,1,2,3}) dot w(3,1) = 1 dot 1\/2$], [$1/2$],
        [${1,2,3}$], [$g({0,1,2,3}) dot w(3,0) = 1 dot 1\/3$], [$1/3$],
        [${0,1}$],
        [$
            & g({0,1,2}) dot w(2,2) & + \
            & g({0,1,3}) dot w(2,3) &   \
          = & 0 dot 0 + 1 dot 1
        $],
        [$1$],
        [${0,2}$],
        [$
            & g({0,1,2}) dot w(2,1)   & + \
            & g({0,2,3}) dot w(2,3)   &   \
          = & 0 dot 1\/2 + 1\/2 dot 1
        $],
        [$1/2$],
        table.cell(colspan: 3)[...],
        [${}$],
        [$
          & g({0}) dot w(0,0) & + \
          & g({1}) dot w(0,1) & + \
          & g({2}) dot w(0,2) & + \
          & g({3}) dot w(0,3) &  
        $],
        [$Z$],
      ),
      caption: [Udregning for $g(M)$ for $n = 4$],
      kind: table,
    ) <tabel_g>],
  )
]

Til sidst skal stierne blot samles. Dette gøres ved at tage en sum af $f(M) dot g(M union {j}) dot w(i, j)$ over alle $M$ hvor $|M| = i and j in.not M$, så hver sti tælles én gang.\
Dermed er den endelige formel:
$
  P(nu(i) = j) = (display(sum_(M subset.eq MF and |M| = i and j in.not M)) (f(M) dot g(M union {j}) dot w(i, j)))/Z
$ <complete-formel>

== Tidskompleksiteten
Denne nye formels tidskompleksitet afhænger nu af hvor mange $M subset.eq MF$ der er. Dette kan beskrives ved at gå igennem $MF$ og for hvert navn vælge om det er med eller om det ikke er, svarer til at have to muligheder ved $n$ valg, hvilket giver $2^n$ forskellige kombinationer. Det vil sige at der højest er $2^n$ forskellige $M$ hvor $M subset.eq MF$. Fra hvert $M$ skal algoritmen tjekke alle $n$ navne $j$ om de er en valid kant, altså at $j in.not M$. Dette skal gøres tre gange, en for $f$, en for $g$ og en for den yderste sum over alle $M subset.eq MF and |M| = i and j in.not M$.\
Det vil sige at der bliver lavet cirka $3 dot n dot 2^n$ baseoperationer for hele fordelingsmatricen. Man behøver ikke at gøre det for hvert felt, fordi den sidste gennemgang lægger $f(M) dot w(|M|, j) dot g(M union {j})$  i feltet $(|M|, j)$ for hver kant $(M, j)$, så den ender med at samle alle felter i samme gennemgang, og algoritmen har derfor $O(n dot 2^n)$.

== Programmet
Den naive metode går igennem alle permutationer én gang. En måde at gøre den hurtigere er ved at gemme delresultater der blev udregnet tidligere. Dette kaldes dynamisk programmering @cormen[kap. 14], se @simpel-complete.

#figure(
  image("assets/Complete/simple.png", width: 72%),
  caption: [Et forsimplet rutediagram over den komplette metode fra @bilag-complete lavet med #link("https://miro.com/", "miro").\ En mere detaljeret version ligger i @bilag-complete-diagram.],
) <simpel-complete>

Den måde den komplette metode gør det på, er ved at lave en bit-maske, hvilket er et heltal hvor man bruger de individuelle bits i tallet. $13$ kan skrives som $1101$, men $1101$ kan også forstås som "med, ikke med, med, med", når man læser fra højre, hvilket svarer til $M = {0, 2, 3}$ og $n=4$. I @kodestykke-complete-forward er #raw("mask", lang: "cs") en bit-maske.
#figure(
  table(
    columns: (1fr, 1fr, 1fr),
    table.header([Matematik], [Kode], [Betydning]),
    [$|M|$], raw("bitCount[mask]", lang: "cs"), [Hvis tur det er.],
    // bit-counter: $ sum_(i = 0)^ceil(log_2(n-1)) floor((n mod 2^(i+1))/(2^i)) $
    [$j in M$], raw("(mask & bit) != 0", lang: "cs"), [Et boolsk udtryk der fortæller om $j$ er i $M$],
    [$M union {j}$], raw("mask | bit", lang: "cs"), [En binær operation der tilføjer $j$ til $M$],
    [$f(M) dot w(i, j) dot g(M union {j})$],
    raw("numerators[person, name] += prefixWeight * edgeWeight * suffixWeight", lang: "cs"),
    [Den operation hvorved at alle de stier der går igennem $nu(i) = j$ bidrager til sit korresponderende felt.],

    [$Z$], raw("forward[fullMask]", lang: "cs"), [Sandsynligheden for succes og normaliseringsfaktoren.],
  ),
  caption: [Forklaringstabel der relaterer variabler og funktioner i koden til matematikken],
  kind: table,
) <tabel_complete>
Koden gør stort set det samme som @complete-formel[den matematiske formel]. @tabel_complete laver en forsimplet oversættelse heraf. Men koden udregner ikke alle $n^2$ felter individuelt. I stedet, efter den har udregnet #raw("forward", lang: "cs") og #raw("backward", lang: "cs"), gennemgår den dem igen ligesom i @kodestykke-complete-forward, men hvor linje 20 erstattes med #raw("numerators[person, name] += prefixWeight * edgeWeight * suffixWeight", lang: "cs"), så den på den måde ikke skal lave hele udregningen igen for alle $n^2$ personer.\
#figure(
  codeBlock(raw(read("snippets/Complete-forward.txt"), lang: "cs")),
  caption: [Funktionen $f(M)$ fra @complete-mat[matematikafsnittet over], som kode.\ Koden er fra @bilag-complete[den komplette metode fra ]@bilag-complete],
) <kodestykke-complete-forward>
#raw("forward[mask]", lang: "cs") svarer til @tabel_f hvor den første kolonne svarer til #raw("mask", lang: "cs") og den tredje er #raw("forward", lang: "cs"). $f(M)$ er som bekendt en rekursiv funktion, men @kodestykke-complete-forward er ikke engang en funktion. Det er netop fordi at #raw("mask", lang: "cs") er en bit-maske, og en bit-maske er også et tal. For-løkken gennemgår alle #raw("mask", lang: "cs") og ændrer kun på #raw("forward[nextMask]", lang: "cs") ved at tænde en slukket bit. Dette gør at #raw("nextMask", lang: "cs") altid er større end #raw("mask", lang: "cs"), så #raw("mask", lang: "cs") er altid allerede blevet færdigbehandlet.

#raw("backward", lang: "cs") fungerer som bekendt som det omvendte af #raw("forward", lang: "cs"). Den starter ved $g(#MF) = 1$, og i stedet for at tilføje til #raw("backward[nextMask]", lang: "cs"), så læser den #raw("backward[nextMask]", lang: "cs") og tilføjer til #raw("backward[mask]", lang: "cs").

#pagebreak()
= Den hurtige metode <fast>
== Matematikken <fast-mat>
Fremover vil navnene i skålen være opdelt i "gamle navne", hvilket er navne der tilhører personer der allerede har trukket, og "fremtidige navne", hvilket er navne der tilhører personer der endnu ikke har trukket, inklusiv en selv.

Der er kun én regel, der gør en nisselegstrækning anderledes end en tilfældig trækning, og det er at man ikke må trække sit eget navn, men alle andre navne i skålen ved ens tur er helt ens med lige stor sandsynlighed.

Et gammelt navn er derfor et navn, som ingen herfremover vil "reagere" på. Af den grund er det lige meget om et gammelt navn er $0$, $1$ eller $2$, og det vil blive ved med at være lige meget, fordi vedkommende allerede har trukket.\
Det gør ikke at alle gamle navne har lige sandsynlige for at være i skålen, men gør at man kan tænke på dem som én samlet enhed.

Blandt de fremtidige navne er det vigtigt at vide om ens eget navn er blandt dem, men indtil videre er der ikke nogle af de fremtidige navne der er blevet forskelsbehandlet, inklusiv ens eget navn, hvilket giver ens eget navn lige så stor sandsynlighed som alle andre fremtidige navne. Hvis der er $m$ fremtidige navne blandt $N = n - i$ navne i skålen, så ved man også at ens eget navn er i puljen med sandsynlighed $P("eget navn i skålen") = m/N$.

Hvert træk i en trækning kan nu opdeles i om der blev trukket et gammelt eller fremtidigt navn. Definer en funktion
$
  & f_n (i, m) = P("Der er" m "fremtidige navne i skålen når person" i "trækker" | n "deltagere") \
  & "hvor" m <= n-i "og" i <= n
$ <fast_base_formel>
Denne sandsynlighed svarer til sandsynligheden for at, efter personen før $i$ har trukket, $m' = m$ hvor $m'$ er hvad $m$ bliver til efter en trækning.

Når person $i$ trækker og der er $m$ fremtidige navne, så er der 4 muligheder, se @tabel_fast_options.
#figure(
  table(
    columns: (58pt, 2.6cm, 2.6cm),
    rows: (35pt, 2.6cm, 2.6cm),
    table.header([], [$i$'s eget navn i skålen], [$i$'s navn ikke i skålen]),
    [$i$ tager et gammelt navn],
    align(center + horizon, text(size: 25pt)[1.]),
    align(center + horizon, text(size: 25pt)[2.]),

    [$i$ tager et fremtidigt navn],
    align(center + horizon, text(size: 25pt)[3.]),
    align(center + horizon, text(size: 25pt)[4.]),
  ),
  caption: [Mulige udfald for $i$ ved $i$'s tur.],
  kind: table,
) <tabel_fast_options>
Fremover vil $N$ være antallet af navne i skålen.\
For hver mulighed kan man udregne hvordan $m$ ændrer sig og hvad hver ændrings sandsynlighed er:
+ $P("udfald "1)$:\
  Som bekendt er $P(i"'s eget navn i skålen") = m/N$, men da hændelsen "$i "tager et gammelt navn"$" ikke er uafhængig af "$i"'s eget navn i skålen"$", bruges i stedet @kæderegel[kædereglen]:
  $
        & P(i"'s eget navn i skålen og" i "tager et gammelt navn") \
      = & P(i "tager et gammelt navn" | i"'s eget navn i skålen") \
    dot & P(i"'s eget navn i skålen")
  $
  Hvis $i$'s eget navn er i skålen, så er der $N - 1$ mulige navne i skålen, hvoraf $N - m$ er gamle navne, derfor er
  $
    P("udfald "1) & = (N - m)/(N - 1) dot m/N \
                  & = (m(N - m))/(N(N - 1))
  $
+ $P("udfald "2)$:\
  Sandsynligheden for at $i$'s navn ikke er i skålen er $(N - m)/N$. Man bruger igen kædereglen, men hvis $i$'s navn ikke er i skålen, er der i stedet $N$ mulige navne i skålen og stadig $N - m$ gamle navne. Derfor er
  $
    P("udfald "2) & = (N - m)/N dot (N - m)/N \
                  & = ((N - m)/N)^2
  $
+ $P("udfald "3)$:\
  Igen er $i$'s eget navn i skålen med sandsynlighed $m/N$, og igen bruges kædereglen. Der er $N - 1$ mulige navne i skålen, hvoraf $m$ er fremtidige navne, men ét af de fremtidige navne er ens eget, hvilket giver $m-1$ mulige fremtidige navne. Derfor er
  $
    P("udfald "3) & = (m - 1)/(N - 1) dot m/N \
                  & = (m(m-1))/(N(N - 1))
  $
+ $P("udfald "4)$:\
  $i$'s navn er ikke i skålen med sandsynlighed $(N - m)/N$. Der er $N$ mulige navne i skålen, hvoraf $m$ er fremtidige navne, og kædereglen bruges, så
  $
    P("udfald "4) & = m/N dot (N - m)/N \
                  & = (m(N - m))/N^2
  $

Disse 4 udfald giver tilsammen $(m(N - m))/(N(N - 1)) + ((N - m)/N)^2 + (m(m-1))/(N(N - 1)) + (m(N - m))/N^2 = 100%$.\
Derudover udregnes hvor meget $m$ ændres med i hvert tilfælde. $m$ ændres kun af to ting. Den ene er hvis ens eget navn er i skålen. Fordi man ikke trækker sit eget navn og ens eget navn var fremtidigt, bliver det gammelt, og $m$ falder med $1$. Derudover falder $m$ hvis man tager et fremtidigt navn, se @tabel_fast_options_probabilities.

#figure(
  table(
    columns: (58pt, 2.6cm, 1.5cm, 2.6cm, 1.5cm),
    table.header(
      [],
      table.cell(colspan: 2)[$i$'s eget navn i skålen],
      table.cell(colspan: 2)[$i$'s navn ikke i skålen],
    ),
    [$i$ tager et gammelt navn], $ (m(N - m))/(N(N - 1)) $, $m - 1$, $ ((N - m)/N)^2 $, $m$,
    [$i$ tager et fremtidigt navn], $ (m(m-1))/(N(N - 1)) $, $m - 2$, $ (m(N - m))/N^2 $, $m - 1$,
  ),
  caption: [Sandsynlighederne for mulige udfald for $i$ ved $i$'s tur.],
  kind: table,
) <tabel_fast_options_probabilities>

Da både tilfælde 1 og 4 giver $m' = m - 1$, bliver de lagt sammen $display((m(N - m))/(N(N - 1)) + (m(N - m))/N^2 = (m(N - m)(2N - 1))/(N^2(N - 1)))$, og man ender med @tabel_fast_m_change_probabilities.
#figure(
  table(
    columns: (auto, auto, auto),
    table.header($ m' = m $, $ m' = m - 1 $, $ m' = m - 2 $),
    $ ((N - m)/N)^2 $, $ (m(N - m)(2N - 1))/(N^2(N - 1))) $, $ (m(m-1))/((N - 1) N) $,
  ),
  caption: [Sandsynlighederne for mulige ændringer af $m$ ved $i$'s tur.],
  kind: table,
) <tabel_fast_m_change_probabilities>

@fast_base_formel[$display(f_n (i, m))$] er som bekendt sandsynligheden for at der er $m$ fremtidige navne i skålen ved $i$'s tur. Dette kan nu beskrives som sandsynligheden for at personen før en ændrede $m$ til at være det aktuelle $m$:
$
  f_n (i, m) & = f_n (i-1, m) dot ((N - m)/N)^2, quad                         &   N & = n-i+1 \
             & + f_n (i-1, m_1) dot (m_1(N - m_1)(2N - 1))/(N^2(N - 1)), quad & m_1 & = m + 1 \
             & + f_n (i-1, m_2) dot (m_2(m_2-1))/((N - 1) N), quad            & m_2 & = m + 2 \
  f_n (0, n) & = 1
$
Ligesom i @complete[den komplette metode], så finder man sandsynligheden for en kant ved at bygge alle stierne før og efter den kant. Her er $f_n (i, m)$ #raw("forward", lang: "cs"), men #raw("backward", lang: "cs") mangler stadig.\
#raw("backward", lang: "cs") bruger igen de samme principper, bare baglæns. Det svarer til formlen under hvor startværdien ændrer sig og $m_1$ og $m_2$ frafalder til fordel for deres originale versioner.
$
  g_n (i, m) & = g_n (i + 1, m) dot ((N - m)/N)^2, quad                 & N & = n-i \
             & + g_n (i + 1, m - 1) dot (m(N - m)(2N - 1))/(N^2(N - 1)) \
             & + g_n (i + 1, m - 2) dot (m(m-1))/((N - 1) N) \
  g_n (n, 0) & = 1
$
Disse formler fortæller ikke noget om $P(nu(i)=j)$, og hvis de gjorde, ville det ødelægge princippet da man så ved hvornår $j$ bliver taget.\
For at overkomme dette kan man tilføje en parameter $J$ der holder styr på om $j$ er blevet taget og er $0$ når den er taget og $1$ når den ikke er, og så forskelsbehandle $j$:\
Hver trækning deles yderligere op, således at faktoren $J$ også kommer med. Alle andre navne behandles stadig ligeligt, og $j$ har stadig samme sandsynlighed for at blive trukket.\
Forskellen er at $j$ hverken er "gammel" eller "fremtidig". Den er for sig, og $"gamle navne" + "fremtidige navne" + J = N$.\
For at gøre det lidt lettere at overskue, bruges $k=i-1$ som personen før $i$, $j$ som personen der holdes øje med, og $q=N-m-J$ er antal gamle navne i skålen.

Nu hvor der er 3 kategorier man kan trække i, så bliver de 4 muligheder til 6, og formlerne ændrer sig heraf. Disse 6 udfald kan ses i @tabel_fast_options_probabilities_J. Spørgsmålet om ens eget navn er i skålen, har nu sandsynligheden
$ P("eget navn i skålen") = cases(m/N\,space &j<i, m/(N-1)\,space &j>i, J\,space &j=i) $
da den afhænger af om $j$ tilhører nogen der allerede har trukket.\
Fremover defineres $p = P("eget navn i skålen")$.

#figure(
  table(
    columns: (58pt, 2cm, 1.5cm, 2cm, 1.5cm),
    rows: (auto, 2cm, 2cm, 2cm, auto, 2cm, 2cm),
    table.header(
      [$j != i$], table.cell(colspan: 2)[$i$'s eget navn i skålen], table.cell(colspan: 2)[$i$'s navn ikke i skålen]
    ),
    [$i$ tager et gammelt navn],
    align(center + horizon, $ (q p)/(N - 1) $),
    $m - 1$,
    align(center + horizon, $ (q(1-p))/N $),
    $m - 0$,

    [$i$ tager et fremtidigt navn],
    align(center + horizon, $ (p(m-1))/(N - 1) $),
    $m - 2$,
    align(center + horizon, $ (m (1-p))/N $),
    $m - 1$,

    [$i$ tager $j$],
    align(center + horizon, $ (J p)/(N - 1) $),
    $ m - 1\ J=0 $,
    align(center + horizon, $ (J(1 - p))/N $),
    $ m - 0\ J=0 $,

    table.header([$j = i$], table.cell(colspan: 2)[$J = 1$], table.cell(colspan: 2)[$J = 0$]),
    [$i$ tager et gammelt navn],
    align(center + horizon, $ q/(N - 1) $),
    $m - 0$,
    align(center + horizon, $ q/N $),
    $m - 0$,

    [$i$ tager et fremtidigt navn],
    align(center + horizon, $ m/(N - 1) $),
    $m - 1$,
    align(center + horizon, $ m/N $),
    $m - 1$,
  ),
  caption: [Sandsynlighederne for mulige udfald for $i$ ved $i$'s tur.],
  kind: table,
) <tabel_fast_options_probabilities_J>
#pagebreak()
Formlerne er cirka de samme som før, kun nogle af faktorerne er anderledes, og den bliver nu også delt op i når $k, i = j$ og $k, i != j$:
For $k != j$:
$
  f_(n,j) (i, m, J = 1) = & f_(n,j) (k, m,   & J = 1) dot & (q(1-p))/N \
                        + & f_(n,j) (k, m_1, & J = 1) dot & ((q_1 p_1)/(N - 1) + (m_1 (1-p_1))/N) \
                        + & f_(n,j) (k, m_2, & J = 1) dot & (p_2(m_2-1))/(N - 1)
$
For $k = j$:
$
  f_(n,j) (i, m, J = 1) = & f_(n,j) (k, m,   & J = 1) & dot q/(N-1) \
                        + & f_(n,j) (k, m_1, & J = 1) & dot m_1/(N-1)
$
For $i != j$
$
  g_(n,j) (i, m, J = 0) = & g_(n,j) (l, m,      & J = 0) dot & (q_i (1-p_i))/N_i \
                        + & g_(n,j) (l, m_(-1), & J = 0) dot & ((q_i p_i)/(N_i - 1) + (m (1-p_i))/N_i) \
                        + & g_(n,j) (l, m_(-2), & J = 0) dot & (p_i (m-1))/(N_i - 1)
$
For $i = j$
$
  g_(n,j) (i, m, J = 0) = & g_(n,j) (l, m,      & J = 0) & dot q_i/(N_i) \
                        + & g_(n,j) (l, m_(-1), & J = 0) & dot m/(N_i)
$
Hvor det er bestemt at:
$
  & f_(n,j) (0, n-1, J = 1) & = 1 \
  & g_(n,j) (n, 0, J = 0)   & = 1
$
$
  &k = i - 1,quad &m_1 = m + 1,&quad N=n-k, quad &q&= N-m-J, quad &p&=& cases(m/N\,space &j<k, m/(N-1)\,space &j>k)\
  &l = i + 1,quad &m_2 = m + 2&,quad N_i=n-i&q_1&= N-m_1-J, quad &p_1&=& cases(m_1/N\,space &j<k, m_1/(N-1)\,space &j>k)\
  &&m_(-1) = m - 1&&q_i&= N_i-m-J, quad &p_2&=& cases(m_2/N\,space &j<k, m_2/(N-1)\,space &j>k)\
  &&m_(-2) = m - 2&&&&p_i&=& cases(m/N_i\,space &j<i, m/(N_i-1)\,space &j>i)
$

Når man skal udregne $P("Succesfuld trækning") = Z$, så bruges $Z = f_n (n,0)$ der ikke holder øje med $j$. Ligesom i @complete[den komplette metode], og af samme grund, så kan man udregne sandsynligheden for $nu(i)=j$ ved at samle alle stier op til $i$ hvor $j$ er i skålen og alle stier efter $i$ hvor $j$ blev taget samt sandsynligheden for at tage $j$: $P(i "tager" j) = 1/(n - i) dot (1-p_i) + 1/(n - i - 1) dot p_i$.\
$g$ afhænger af hvad $i$ trak, men det kan beskrives som en sum af hvert tilfælde ganget med dens sandsynlighed, så der defineres funktionen:
$
  G_(n,j)(i,m) = & g_(n,j) (i + 1, m, 0)     & dot & (1 - p)/N \
               + & g_(n,j) (i + 1, m - 1, 0) & dot & (p)/(N - 1) \
$
Hvor $N = n - i$ og $p = cases(m/N\,space &j<i, m/(N-1)\,space &j>i)$.\
De to brøker der ganges på $g_(n,j)$ i $G$ svarer til sandsynligheden for at $i$ trækker $j$ ved deres tur givet antallet af fremtidige navne $m$, og den endelige sum indeholder derfor kun produktet af de to funktioner:
$
  P(nu(i) = j) & = cases(
                   0\,space & i = j,
                   display(sum_(m = 0)^(n-i) (f_(n,j)(i, m, 1) dot G_(n,j)(i, m)))/Z\,space & "ellers"
                 ) \
$
Denne formel kan dog ikke tage højde for yderligere information, men information er altid et forhold en eller flere personer har til ét eller flere navne. Det svarer til at holde øje med det navn på samme måde som der holdes øje med $j$. Tag for eksempel den information at $nu(alpha) != beta$, så holdes der øje med $beta$, og så, når $alpha$ trækker, kan $alpha$ ikke trække $beta$. Al logikken og metoderne forbliver de samme.

== Tidskompleksiteten
Strukturen for udregningen er på mange måder den samme som for @complete[den komplette metode], men der er to store forskelle.\

Den første er størrelsen af #raw("forward", lang: "cs") og #raw("backward", lang: "cs"). I @complete[den komplette metode] havde de størrelsen $O(2^n)$, men ved denne hurtige metode er det i stedet en todimensionel tabel, hvor den ene side har længde $n$ og den anden $n + 1$ da den svarer til $m$ der går fra $0$ til og med $n$, det vil sige at tilstanden har en størrelse af $O(n^2)$, hvilket er en betydelig forbedring.

Tidskompleksiteten for den hurtige metode afhænger meget mere end de andre algoritmer af informationen.\
Den hurtige metode har ikke evnen til at kende forskel på de forskellige navne med mindre de er en del af tilstanden, og al information kræver man holder øje med et navn. Så hvis man lader $s$ være antallet af navne man holder øje med, så bliver tilstanden $O(n^2 dot 2^s)$ da det svarer til at tilføje en bit-maske af størrelsen $s$.\
Derudover er der $s+2=O(s)$ kanter fra en given tilstand da man kan trække enten et gammelt navn, et fremtidigt navn eller et navn der bliver holdt øje med, så en gennemgang har en tidskompleksitet på $O(n^2 dot s dot 2^s)$, og der er én gennemgang for hver person $j$. Derfor er tidskompleksiteten for den hurtige metode $O(n^3 dot s dot 2^s)$.

#pagebreak()
== Programmet
Programmet forløber i en lignende struktur af @complete[den komplette metode] da den også skal køre både #raw("forward", lang: "cs") og #raw("backward", lang: "cs"), men den skal køre flere kombinationer baseret på den givne information, se @simpel-fast.
#figure(
  image("assets/Fast/simple.png", width: 90%),
  caption: [Et forsimplet rutediagram over den hurtige metode fra @bilag-fast lavet med #link("https://miro.com/", "miro").\ En mere detaljeret version ligger i @bilag-fast-diagram.],
) <simpel-fast>
#pagebreak()
For at holde styr på hvilke navne @bilag-fast[den hurtige algoritme] holder øje med, bruges en bitmaske ligesom i @complete[den komplette metode]. På @simpel-fast ser man at programmet vælger hvilke navne den skal følge. Man markerer navne med det formål at holde øje med hvilke navne i skålen person $i$ må og ikke må trække. Når algoritmen holder øje med at $i$ ikke må trække over halvdelen af navnene, så er det hurtigere at holde øje med hvilke navne $i$ _godt_ må trække. Begge dele bruger samme logik, men der holdes øje med forskellige navne. I @kodestykke-fast-tracking ser man hvordan den deler det op i to, hvorefter den vælger den mindste af de to puljer.
#figure(
  codeBlock(raw(read("snippets/fast-tracking.txt"), lang: "cs")),
  caption: [Algoritme der vælger hvordan navne bliver holdt øje med.\ Koden er fra @bilag-fast[den hurtige metode fra ]@bilag-fast],
) <kodestykke-fast-tracking>
Alle navne der bliver holdt øje med, får deres korresponderende sandsynlighed for at blive trukket regnet ud sammen. Derfor bliver der først kørt én grundkørsel hvor alle de fulgte navne bliver regnet, hvorefter de resterende navne bliver regnet ud.

#pagebreak()
#raw("forward", lang: "cs") og #raw("backward", lang: "cs") virker på lignende vis af @complete[den komplette metode]. Den største forskel er #raw("Move()", lang: "cs") funktionen. I @kodestykke-fast-moves bliver #raw("Move()", lang: "cs") givet en tilstand #raw("(int k, int m, int mask)", lang: "cs"), og den fortæller hvilke kanter der går ud af den tilstand. Her bruger den ikke bare et enkelt $j$, men en bit-maske til at holde styr på mere information. Den returnerer en #raw("List<Move>", lang: "cs") hvor #raw("Move", lang: "cs") er en struct der kun indeholder sandsynlighed for den kant, hvordan #raw("mask", lang: "cs") og #raw("m", lang: "cs") ændrer sig samt navnet på den der blev trukket hvis man ved det.
#figure(
  codeBlock(raw(read("snippets/fast-moves.txt"), lang: "cs")),
  caption: [Funktionen der finder samtlige kanter fra en given tilstand.\ Koden er fra @bilag-fast[den hurtige metode fra ]@bilag-fast],
) <kodestykke-fast-moves>

#pagebreak()
= Resultater
== Kontrol af metoderne <kontrol>
#grid(
  columns: (1fr, 1fr),
  gutter: 10pt,
  [#figure(
    table(
      columns: (1cm, 1cm, 1cm, 1cm, 1cm, 1cm, 1cm),
      rows: (1cm, 1cm, 1cm, 1cm, 1cm, 1cm, 1cm),
      align: (center + horizon),
      table.header(text(size: 10pt)[*Info*], [$ 0 $], [$ 1 $], [$ 2 $], [$ 3 $], [$ 4 $], [$ 5 $]),
      [$ 0 $], [$ 0 $], [$ 0 $], [$ 0 $], [$ 1 $], [$ 0 $], [$ 0 $],
      [$ 1 $], [], [$ 0 $], [], [$ 0 $], [], [],
      [$ 2 $], [], [], [$ 0 $], [$ 0 $], [], [],
      [$ 3 $], [$ 0 $], [], [], [$ 0 $], [], [],
      [$ 4 $], [], [], [], [$ 0 $], [$ 0 $], [],
      [$ 5 $], [], [], [], [$ 0 $], [], [$ 0 $],
    ),
    caption: [Den information der blev givet ved de $3$ følgende resultater.],
  ) <info>],
  [#figure(
    table(
      columns: (1cm, 1cm, 1cm, 1cm, 1cm, 1cm, 1cm),
      rows: (1cm, 1cm, 1cm, 1cm, 1cm, 1cm, 1cm),
      align: (center + horizon),
      table.header(text(size: 10pt)[*Naive*], [$ 0 $], [$ 1 $], [$ 2 $], [$ 3 $], [$ 4 $], [$ 5 $]),
      [$ 0 $], $ 0/1 $, $ 0/1 $, $ 0/1 $, $ 1/1 $, $ 0/1 $, $ 0/1 $,
      [$ 1 $], $ 27/109 $, $ 0/1 $, $ 69/218 $, $ 0/1 $, $ 26/109 $, $ 43/218 $,
      [$ 2 $], $ 111/436 $, $ 561/2180 $, $ 0/1 $, $ 0/1 $, $ 146/545 $, $ 24/109 $,
      [$ 3 $], $ 0/1 $, $ 263/1090 $, $ 121/545 $, $ 0/1 $, $ 162/545 $, $ 261/1090 $,
      [$ 4 $], $ 97/436 $, $ 493/2180 $, $ 227/1090 $, $ 0/1 $, $ 0/1 $, $ 187/545 $,
      [$ 5 $], $ 30/109 $, $ 30/109 $, $ 138/545 $, $ 0/1 $, $ 107/545 $, $ 0/1 $,
    ),
    caption: [Resultatet for @naive[den naive metode].],
  ) <naive-result>],

  [#figure(
    table(
      columns: (1cm, 1cm, 1cm, 1cm, 1cm, 1cm, 1cm),
      rows: (1cm, 1cm, 1cm, 1cm, 1cm, 1cm, 1cm),
      align: (center + horizon),
      table.header(text(size: 10pt)[*Comp lete*], [$ 0 $], [$ 1 $], [$ 2 $], [$ 3 $], [$ 4 $], [$ 5 $]),
      [$ 0 $], $ 0/1 $, $ 0/1 $, $ 0/1 $, $ 1/1 $, $ 0/1 $, $ 0/1 $,
      [$ 1 $], $ 27/109 $, $ 0/1 $, $ 69/218 $, $ 0/1 $, $ 26/109 $, $ 43/218 $,
      [$ 2 $], $ 111/436 $, $ 561/2180 $, $ 0/1 $, $ 0/1 $, $ 146/545 $, $ 24/109 $,
      [$ 3 $], $ 0/1 $, $ 263/1090 $, $ 121/545 $, $ 0/1 $, $ 162/545 $, $ 261/1090 $,
      [$ 4 $], $ 97/436 $, $ 493/2180 $, $ 227/1090 $, $ 0/1 $, $ 0/1 $, $ 187/545 $,
      [$ 5 $], $ 30/109 $, $ 30/109 $, $ 138/545 $, $ 0/1 $, $ 107/545 $, $ 0/1 $,
    ),
    caption: [Resultatet for @complete[den komplette metode].],
  ) <complete-result>],
  [#figure(
    table(
      columns: (1cm, 1cm, 1cm, 1cm, 1cm, 1cm, 1cm),
      rows: (1cm, 1cm, 1cm, 1cm, 1cm, 1cm, 1cm),
      align: (center + horizon),
      table.header(text(size: 10pt)[*Fast*], [$ 0 $], [$ 1 $], [$ 2 $], [$ 3 $], [$ 4 $], [$ 5 $]),
      [$ 0 $], $ 0/1 $, $ 0/1 $, $ 0/1 $, $ 1/1 $, $ 0/1 $, $ 0/1 $,
      [$ 1 $], $ 27/109 $, $ 0/1 $, $ 69/218 $, $ 0/1 $, $ 26/109 $, $ 43/218 $,
      [$ 2 $], $ 111/436 $, $ 561/2180 $, $ 0/1 $, $ 0/1 $, $ 146/545 $, $ 24/109 $,
      [$ 3 $], $ 0/1 $, $ 263/1090 $, $ 121/545 $, $ 0/1 $, $ 162/545 $, $ 261/1090 $,
      [$ 4 $], $ 97/436 $, $ 493/2180 $, $ 227/1090 $, $ 0/1 $, $ 0/1 $, $ 187/545 $,
      [$ 5 $], $ 30/109 $, $ 30/109 $, $ 138/545 $, $ 0/1 $, $ 107/545 $, $ 0/1 $,
    ),
    caption: [Resultatet for @fast[den hurtige metode].],
  ) <fast-result>],
)

I @naive-result @fast-result[-] kan man se resultaterne af de 3 algoritmer da de blev kørt med informationen givet i @info hvor et $0$ betyder at $nu(i) != j$, $1$ betyder at $nu(i) = j$ og tomme felter er ingen information. Det kan ses at alle resultaterne er helt ens, og selvom dette ikke er bevis for at alle algoritmerne altid virker, tages det, sammen med teorien i tidligere afsnit, som et tegn på succes.

== Simulering af nisseleg
For at være sikker på at de forskellige metoder var korrekte, blev der udført cirka 1.500.000 succesfulde simuleringer af nisselegstrækninger med det resultat der ses i @sim-result.

#grid(
  columns: (1fr, 1fr),
  row-gutter: 10pt,
  column-gutter: 3pt,
  figure(
    table(
      columns: (1cm, 1cm, 1cm, 1cm, 1cm, 1cm, 1cm),
      rows: (1cm, 1cm, 1cm, 1cm, 1cm, 1cm, 1cm),
      align: (center + horizon),
      table.header(text(size: 10pt)[*Info*], [$ 0 $], [$ 1 $], [$ 2 $], [$ 3 $], [$ 4 $], [$ 5 $]),
      [$ 0 $], [$ 0 $], [$ 0 $], [$ 0 $], [$ 1 $], [$ 0 $], [$ 0 $],
      [$ 1 $], [], [$ 0 $], [], [$ 0 $], [], [],
      [$ 2 $], [], [], [$ 0 $], [$ 0 $], [], [],
      [$ 3 $], [$ 0 $], [], [], [$ 0 $], [], [],
      [$ 4 $], [], [], [], [$ 0 $], [$ 0 $], [],
      [$ 5 $], [], [], [], [$ 0 $], [], [$ 0 $],
    ),
    caption: [Den information der blev givet ved simulering.],
  ),
  [#figure(
    table(
      columns: (1cm, 1cm, 1cm, 1cm, 1cm, 1cm, 1cm),
      rows: (1cm, 1cm, 1cm, 1cm, 1cm, 1cm, 1cm),
      align: (center + horizon),
      table.header(text(size: 10pt)[*Sim*], [$ 0 $], [$ 1 $], [$ 2 $], [$ 3 $], [$ 4 $], [$ 5 $]),
      [$ 0 $], [$ 0% $], [$ 0% $], [$ 0% $], [$ 100% $], [$ 0% $], [$ 0% $],
      [$ 1 $], [$ 25% $], [$ 0% $], [$ 32% $], [$ 0% $], [$ 24% $], [$ 20% $],
      [$ 2 $], [$ 26% $], [$ 26% $], [$ 0% $], [$ 0% $], [$ 27% $], [$ 22% $],
      [$ 3 $], [$ 0% $], [$ 24% $], [$ 22% $], [$ 0% $], [$ 30% $], [$ 24% $],
      [$ 4 $], [$ 22% $], [$ 23% $], [$ 21% $], [$ 0% $], [$ 0% $], [$ 34% $],
      [$ 5 $], [$ 27% $], [$ 28% $], [$ 25% $], [$ 0% $], [$ 20% $], [$ 0% $],
    ),
    caption: [Resultatet af 1.513.864  succesfulde simuleringer. Program i @bilag-simulering.],
  ) <sim-result>],
)

#let ph = $hat(p)$
Simuleringen er uafhængig af de andre algoritmer og beskriver blot trækningen i sin simpleste form. Hvert felt i matricen #ph er en stokastisk variabel $S_(i,j)$, der tæller hvor mange gange en trækning resulterer i at $i$ trak $j$, divideret med antallet af simuleringer $N$. Men for at bestemme om det teoretiske stemmer tilstrækkeligt med simuleringerne, skal man vide hvor meget #ph forventes at variere fra den rigtige sandsynlighed $p$.

I @sim-og-usik blev det krav vurderet til at $2 sqrt((ph(1 - ph))/N) < abs(p - ph)$ ved højest $5%$ af felterne i matricen. I @sim-succes ses værdierne for $abs(p - ph)/(2 sqrt((ph(1 - ph))/N))$.

#figure(
  table(
    columns: (1cm, 1cm, 1cm, 1cm, 1cm, 1cm, 1cm),
    rows: (1cm, 1cm, 1cm, 1cm, 1cm, 1cm, 1cm),
    align: (center + horizon),
    table.header(text(size: 10pt)[*Sim*], [$ 0 $], [$ 1 $], [$ 2 $], [$ 3 $], [$ 4 $], [$ 5 $]),
    [$ 0 $], [$ - $], [$ - $], [$ - $], [$ - $], [$ - $], [$ - $],
    [$ 1 $], [$ 0","26 $], [$ - $], [$ 0","51 $], [$ - $], [$ 0","37 $], [$ 0","08 $],
    [$ 2 $], [$ 0","62 $], [$ 0","97 $], [$ - $], [$ - $], [$ 0","27 $], [$ 0","66 $],
    [$ 3 $], [$ - $], [$ 0","16 $], [$ 0","81 $], [$ - $], [$ 0","35 $], [$ 0","25 $],
    [$ 4 $], [$ 0","34 $], [$ 0","22 $], [$ 0","44 $], [$ - $], [$ - $], [$ 0","87 $],
    [$ 5 $], [$ 0","67 $], [$ 0","59 $], [$ 0","19 $], [$ - $], [$ 0","30 $], [$ - $],
  ),
  caption: [Værdierne $abs(p - ph)/(2 sqrt((ph(1 - ph))/N))$ fra simuleringen i @sim-result.\ Felter med "$-$" er der hvor informationen var givet på forhånd.],
) <sim-succes>
Alle felter er under $1$, det vil sige at $2 sqrt((ph(1 - ph))/N) < abs(p - ph)$ gælder for ingen af felterne.

== Målt tidskompleksitet <tid>

#let data(navn) = {
  let rækker = csv("Code/Benchmark/benchmark.csv", row-type: dictionary).filter(r => (
    r.algorithm == navn and r.status == "ok"
  ))
  (rækker.map(r => int(r.n)), rækker.map(r => float(r.mean_ms)))
}
#let algoritmer = (
  (navn: "Naive", farve: blue, f: n => n * calc.fact(n), f-navn: $n dot n!$),
  (navn: "Complete", farve: orange, f: n => n * calc.pow(2, n), f-navn: $n dot 2^n$),
  (navn: "Fast", farve: red, f: n => calc.pow(n, 4) * calc.pow(1.3, n), f-navn: $n^4 · 1,3^n$),
)

#figure(
  lq.diagram(
    width: 12cm,
    height: 8cm,
    yscale: "log",
    xlabel: $n$,
    ylabel: [Tid pr. udregning (ms)],
    legend: (position: bottom + right),
    ..algoritmer
      .map(a => {
        let (xs, ys) = data(a.navn)
        let c = ys.last() / (a.f)(xs.last())
        let ns = range(xs.first(), xs.last() + 1)
        (
          lq.plot(xs, ys, label: a.navn, color: a.farve),
          lq.plot(ns, ns.map(n => c * (a.f)(n)), label: a.f-navn, color: a.farve, mark: none, stroke: (dash: "dashed")),
        )
      })
      .flatten(),
  ),
  caption: [Målt tid per fordelingsmatrix med information.\ Program i @bilag-benchmark.],
) <graf-tid-info>

Tiden på @graf-tid-info blev målt ved at køre alle algoritmerne med $n=3..30$ deltagere eller indtil algoritmen brugte mere end $5$ minutter på at udregne én fordelingsmatrix eller indtil den løb tør for hukommelse#footnote[Programmet blev kørt på Linux (Ubuntu 26.04.1 LTS) med .NET version 10.0.405 som release.\ Computeren har en AMD Ryzen AI 7 350 CPU og 32 GB DDR5 RAM, hvoraf programmet blev givet cirka 9 GB.]. For hvert $n$ fik hver algoritme $5$ minutter til at udregne fordelingsmatricen så mange gange som muligt, og grafen viser middelværdien.

Ved udregningen blev der også defineret at man havde en $10%$ sandsynlighed for hver person at vide hvad vedkommende trak og at for hver person var der en $40%$ sandsynlighed for at man vidste at $nu(i) != j$ for en vilkårlig $i$ og $j$. Grundet dette steg informationen proportionalt med $n$, og da den hurtige metode også afhænger af informationen, forventes det ikke længere at den passer med $n^3$. $s$ er antallet af navne der bliver holdt øje med, og der er $10%$ sandsynlighed for at man ved hvem $j$ blev trukket af, så koden følger det navn. Derudover bliver der lavet $0,4n$ "par" hvor man ved at $nu(i)!=j$, og grundet den måde de bliver valgt, er der en $10%$ sandsynlighed for personen der trækker allerede har information om sig, så der er i realiteten cirka $0,36n$ "funktionelle" par.\
Sandsynligheden for at man ikke ved hvem der trak $j$ er $90%$, og for hvert par er $P("Det ikke giver information om "j)=1-1/n$, så sandsynligheden for at der ingen information er om $j$ er $90% dot (1-1/n)^(0,36n) approx 90% dot e^(-0,36) approx 0,63$. Derfor er sandsynligheden for at der er information om $j$ cirka $0,37$, og når $s approx 0,37n$ indsættes i $O(n^3 dot s dot 2^s) approx O(n^4 dot 2^(0,37n)) approx O(n^4 dot 1,3^n)$.

$n dot n!$ og $n^4 dot 1,3^n$ passer meget godt til den naive og hurtige metode, og $n dot 2^n$ passer nogenlunde til den komplette metode.

#let data(navn) = {
  let rækker = csv("Code/Benchmark/no-info.csv", row-type: dictionary).filter(r => (
    r.algorithm == navn and r.status == "ok"
  ))
  (rækker.map(r => int(r.n)), rækker.map(r => float(r.mean_ms)))
}
#let algoritmer = (
  (navn: "Complete", farve: orange, f: n => n * calc.pow(2, n), f-navn: $n dot 2^n$),
  (navn: "Fast", farve: red, f: n => calc.pow(n, 3), f-navn: $n^3$),
)
#figure(
  lq.diagram(
    width: 11cm,
    height: 6cm,
    yscale: "log",
    xlabel: $n$,
    ylabel: [Tid pr. udregning (ms)],
    legend: (position: bottom + right),
    ..algoritmer
      .map(a => {
        let (xs, ys) = data(a.navn)
        let c = ys.last() / (a.f)(xs.last())
        let ns = range(xs.first(), xs.last() + 1)
        (
          lq.plot(xs, ys, label: a.navn, color: a.farve),
          lq.plot(ns, ns.map(n => c * (a.f)(n)), label: a.f-navn, color: a.farve, mark: none, stroke: (dash: "dashed")),
        )
      })
      .flatten(),
  ),
  caption: [Målt tid per fordelingsmatrix uden information.\ Program i @bilag-benchmark.],
) <graf-tid-ingen-info>

På @graf-tid-ingen-info ses kun den komplette metode og den hurtige metode hvor der kun er den information man har inden nogen trækker, og der passer den hurtige metode bedre på $n^3$ linjen, men de er begge to cirka lige langsommere end forventet.\
Ved målingerne på @graf-tid-ingen-info blev der brugt $10$ minutter per $n$ og algoritme.

#pagebreak()
= Diskussion <diskussion>
== Vurderingskriterier
Enhver algoritme der ikke giver korrekte eksakte brøker er ikke med i vurderingen om hvilken metode der er den bedste. Derudover er der to mål metoderne bliver vurderet på.\
Den vigtigste er tiden for en udregning. Jo længere tid man skal vente på at se resultatet, desto værre, så en algoritme med en lav tidskompleksitet  er god.\
Det andet mål er information. En god algoritme bør kunne opdatere fordelingsmatricen baseret på ny information.

== Hvilken metode er bedst? <bedst>
Det kan startes med at siges at den naive metode _ikke_ er den bedste. Den er langsommere end både den komplette og hurtige metode selv med information når $n>8$, se @graf-tid-info, og når $n$ er så lille, er der ingen af dem der tager meget mere end et par millisekunder for en udregning.

Både den hurtige og komplette metode har fordele og ulemper. Den hurtige metode er asymptotisk hurtigere da, så længe $s = c dot n, 0<c<1$, så er dens tidskompleksitet mindre end $O(n dot 2^n)$. Dog kan det ses på @graf-tid-info at det først er ved $n=18$ at den hurtige metode bliver hurtigere end den komplette når $s approx 0,37n$. Til gengæld kan det også ses på @graf-tid-ingen-info at, når der ingen ny information er, så er den hurtige metode meget hurtigere end den komplette for $n>10$, og den stiger markant langsommere.

Den bedste metode er derfor ikke én af disse metoder. Det er en hybrid mellem den hurtige og komplette metode hvor én metode bliver valgt baseret på $n$ og $s$, så bruges den hurtige hvis
$
  n^3 dot s dot 2^s & < n dot 2^n arrow.l.r \
  n^2 dot s dot 2^s & < 2^n
$
Af de to metoder er den hurtige metode den bedste da både den og den komplette metode kan tage imod information, men den hurtige metode næsten altid har en lavere tidskompleksitet.\
Det tager relativt store $n$ for den at indhente den komplette metode, men da det ofte er store grupper af elever eller medarbejdere på en arbejdsplads der leger nisseleg og man sjældent har meget information, så har den hurtige metode ofte alle fordelene over den komplette.

== Eksakt beregning eller simulering <simulering>
Det er også værd at nævne at hvis den eksakte brøk ikke var vigtig, så ville simulering af nisselegstrækning være bedre på mange måder. @sim-result viser med mere end en million succesfulde simuleringer var ingen af felterne mere end en tiendedel af et procentpoint fra det rigtige resultat, og simuleringer bruger meget mindre hukommelse da de største tal de skal opbevare er antallet af simuleringer, og de skal kun opbevare det én gang per felt i fordelingsmatricen.

En simulering af nisselegstrækninger er også rimelig hurtig, da den relative usikkerhed $epsilon = sigma/p = sqrt((1 - p)/(N p))$ og $p approx 1/n$ så
$
  epsilon approx sqrt((1 - 1/n)/(N 1/n)) arrow.l.r\
  epsilon approx sqrt((n - 1)/N) arrow.l.r\
  N approx (n - 1)/epsilon^2 arrow.l.r\
  N = O(n)
$
det vil sige for en konstant relativ usikkerhed $epsilon$, så kræver det $O(n)$ simuleringer for $n$ personer, og hver simulering går igennem $n$ personer, så tidskompleksiteten er $O(n^2)$.

Derudover lider de eksakte algoritmer af at skulle lave operationer med tal så store som $n!$. Dette er også grunden til at, selvom informationen ikke vokser med $n$ på @graf-tid-ingen-info, så stiger tiden per udregning stadig hurtigere end forventet for både den komplette og hurtige metode. Dette kan nemlig være på grund af at "baseoperationen" den teoretiske tidskompleksitet blev udregnet ud fra, ikke er helt fast. Begge algoritmer bruger #raw("Fraction", lang: "cs") klassen#footnote[Se @bilag-deltkode] der bruger #raw("BigInteger", lang: "cs") til at repræsentere både nævner og tæller, og operationer med #raw("BigInteger", lang: "cs") bruger $O(b)$ til addition hvor $b$ er antallet af bits i tallet @knuth2[afsnit 4.3.1], så addition med $n!$ koster altså $log_2(n!) approx n log_2(n)$ @cormen[afsnit 3.3], og multiplikation og division koster endnu mere.

Men som nævnt i @sim-og-usik[afsnittet om simulering], så kræver bare én ekstra decimal at man ganger antallet af simuleringer med hundrede. Dette kan gøre at man skal lave mange hundrede millioner simuleringer, før man får et godt resultat. Simuleringer skal også fjerne alle de trækninger der ikke passer med informationen. Ved simuleringen i @sim-result blev 10 millioner simuleringer kørt, men kun cirka 1,5 millioner var succesfulde.

Alt i alt er simuleringer gode til hvis man kan acceptere noget mindre end perfektion og ikke har meget information.

== Perspektivering
I @tidskompleksitet[afsnittet om tidskompleksitet] blev en nedre grænse for en nisselegsalgoritme sat til $Omega(n^2)$, men selv med ingen information er den hurtige metode $O(n^3)$. Det lykkedes ikke at bevise hverken om det er eller ikke er muligt at lave sådan en algoritme. Med vilkårlig information, så er $Z$ permanenten af vægtmatricen med information. Permanenten af en kvadratisk matrix $A in RR^(n times n)$ er defineret som summen over alle mulige produkter, hvor der vælges præcis ét element fra hver række og hver søjle af $A$.\
At udregne permanenten er et \#P-komplet problem @valiant1979, så man kan ikke forvente at der findes en polynomiel algoritme til at udregne $Z$ medmindre $"P"="NP"$ @cormen[kap. 34], da det er et specialtilfælde heraf.\
Derudover er der problemet med #raw("BigInteger", lang: "cs"), der gør det svært i sandhed at komme ned på $O(n^2)$.

#pagebreak()
= Konklusion
For at udregne sandsynligheden i hvert felt i fordelingsmatricen som en bestemt brøk, er det ikke nok at simulere trækninger, men man bliver i stedet nødt til at bruge sandsynlighedsteoretiske metoder til teoretisk at bestemme en præcis formel for hvert felt.

Der blev konstrueret 3 forskellige eksakte algoritmer der hver bygger på sit eget matematiske princip.

Den første metode, kaldet "den naive metode", bruger simple sandsynlighedstræer til at udregne vægten for hver eneste fikspunktfri permutation, og så samler den dem til sidst i fordelingsmatricen. Denne metode har en tidskompleksitet på $O(n dot n!)$ og er den langsomste metode.

Den anden metode, kaldet "den komplette metode", samler i stedet alle stier igennem en kant hvor $i$ trak $j$ og bruger at det er lige meget i hvilken rækkefølge navnene er blevet trukket op til din tur, kun hvilke der er trukket. Dette gør at den kun behøver at søge i rum på størrelse $O(2^n)$. Denne metode har en tidskompleksitet på $O(n dot 2^n)$ og er den hurtigste metode når der ikke er mange mennesker og at man har meget information.

Den sidste metode, kaldet "den hurtige metode", deler navnene i skålen op i kategorier hvor alle navne i disse kategorier kan blive behandlet ens. Ulempen er at der som udgangspunkt kun er $3$ kategorier, men for hvert navn man har information om, så kommer endnu en kategori, og dermed fordobles kombinationerne den skal undersøge. Denne metode har en tidskompleksitet på $O(n^3 dot s dot 2^s)$ hvor $s$ er antallet af navne med information, og er den hurtigste metode når der er mange mennesker eller der kun er lidt information.

Den bedste metode ville være en hybrid mellem den hurtige og komplette metode, men blandt de 3 blev det dømt til at være den hurtige metode, da det var den der var hurtigst i de fleste tilfælde.

Simulering af nisselegstrækninger er også en god måde at udregne fordelingsmatricen på, men en simulering kan aldrig blive eksakt, og da den skal frasortere alle simuleringer hvor informationen ikke passede med trækningen, kan den blive upræcis eller langsom med meget information.

Alle metoderne blev sammenlignet med hinanden og med en simulering af nisselegstrækninger for at sikre at resultaterne passer med virkeligheden. Alle tre metoder gav identiske svar, og simuleringen var inden for $2 sigma$ ved hvert felt i fordelingsmatricen for $6$ personer.

Målet var at lave en algoritme der kunne udregne fordelingsmatricen for 30 personer på under ét sekund, og den hurtige metode gjorde det på cirka $270"ms"$ uden information, men det lod sig ikke gøre ved $s approx 0,37n$. Forsøget løb her tør for hukommelse ved $n=26$, og den hurtige metode færdiggjorde $n=25$ på cirka $26$ sekunder.

#normalsider-slut
#pagebreak()
#bibliography(
  "bibliography.bib",
  style: "harvard-cite-them-right",
  title: "Kilder",
)
#pagebreak()
= Bilag
#let github-url = "https://github.com/71933763089012/SOP"
#bilag(l: 0)[Koden på GitHub] <bilag-github>
#figure(
  link(github-url, tiaoma.qrcode(github-url, width: 6cm)),
  caption: [QR kode til GitHub med koden: #link(github-url)],
)

#bilag(l: 0)[Delt kode] <bilag-deltkode>
#codeBlock[
  #raw(read("Code/Common/Shared.cs"), lang: "cs")
]
#bilag(l: 0)[Den naive metode] <bilag-naive>
#codeBlock[
  #raw(read("Code/Naive/Program.cs"), lang: "cs")
]
#bilag(l: 1)[Naive metode diagram] <bilag-naive-diagram>
#image("assets/Naive/main.png")
#image("assets/Naive/recursive.png")
#image("assets/Naive/evaluate.png")
#bilag(l: 0)[Den komplette metode] <bilag-complete>
#codeBlock[
  #raw(read("Code/Complete/Program.cs"), lang: "cs")
]
#bilag(l: 1)[Den komplette metode diagram] <bilag-complete-diagram>
#image("assets/Complete/main.png")
#image("assets/Complete/forward.png")
#image("assets/Complete/backward.png")
#image("assets/Complete/tællere.png")

#bilag(l: 0)[Den hurtige metode] <bilag-fast>
#codeBlock[
  #raw(read("Code/Fast/Program.cs"), lang: "cs")
]
#bilag(l: 1)[Den hurtige metode diagram] <bilag-fast-diagram>
#image("assets/Fast/main.png")
#image("assets/Fast/run.png")
#image("assets/Fast/forward.png")
#image("assets/Fast/backward.png")
#image("assets/Fast/søjler.png")
#image("assets/Fast/moves.png")

#bilag(l: 0)[Simulering] <bilag-simulering>
#codeBlock[
  #raw(read("Code/Simulation/Program.cs"), lang: "cs")
]

#bilag(l: 0)[Benchmark] <bilag-benchmark>
#codeBlock[
  #raw(read("Code/Benchmark/Program.cs"), lang: "cs")
]
