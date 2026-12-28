// Gribouille and Keisen come from the typst-render preamble
// (assets/typst/_preamble.typ), so this file does not import them.

// One row per journal, year and open access status. `apc_ lower` and
// `apc_ upper` (with the space) are the two estimates of the list price in US
// dollars. They differ when the sources disagree, and the figure uses the lower.
// Source: data/apc.csv (TidyTuesday 2026-12-29).
#let price(value) = if value.match(regex("^[0-9]+(\.[0-9]+)?$")) == none {
  none
} else {
  float(value)
}
#let journals = {
  csv("data/apc.csv", row-type: dictionary)
    .filter(r => r.pub_year == "2018")
    .map(r => (
      id: r.source_id,
      publisher: r.parent_publisher,
      status: r.oa_status,
      fee: price(r.at("apc_ lower")),
      upper: price(r.at("apc_ upper")),
    ))
}
#let hybrid = journals.filter(j => j.status == "hybrid")
#assert(
  hybrid.all(j => j.fee != none),
  message: "a hybrid journal of 2018 has no numeric fee",
)

// The journals of the author's publication list that the data covers, matched by
// ISSN and keyed by `source_id`. `row` is the line of the lower panel.
#let own-names = (
  "22509": (name: "Scientific Reports", row: 0),
  "6569": (name: "Diabetes & Metabolism", row: 1),
  "4981": (name: "Clinical Epigenetics", row: 2),
  "17728": (name: "Molecular Metabolism", row: 3),
  "3505": (name: "BMC Medicine", row: 4),
  "1753": (name: "Annals of Human Genetics", row: 5),
  "6577": (name: "Diabetes Research and Clinical Practice", row: 0),
  "12002": (name: "International Journal of Obesity", row: 1),
  "17748": (name: "Molecular Psychiatry", row: 2),
  "18108": (name: "Nature Communications", row: 3),
  "1327": (name: "American Journal of Human Genetics", row: 4),
  "16221": (name: "The Lancet Diabetes & Endocrinology", row: 5),
  "4428": (name: "Cell Reports", row: 1),
)
#let own = (
  journals.filter(j => j.id in own-names).map(j => j + own-names.at(j.id))
)

#let going-rate = 3000
#let at-rate(rows) = rows.filter(j => j.fee == going-rate).len()
#let publishers = (
  "Springer-Nature",
  "Sage",
  "Wiley",
  "Elsevier",
  "Taylor & Francis",
)
#let by-publisher = (
  publishers.map(p => (p, hybrid.filter(j => j.publisher == p))).to-dict()
)
#let rate-share(p) = calc.round(
  100 * at-rate(by-publisher.at(p)) / by-publisher.at(p).len(),
)
#let tf = by-publisher.at("Taylor & Francis")

#assert(
  (at-rate(hybrid), hybrid.len()) == (2121, 4802),
  message: "the count of hybrid journals at $3,000 changed",
)
#assert(
  calc.round(100 * at-rate(hybrid) / hybrid.len()) == 44,
  message: "the share of hybrid journals at $3,000 changed",
)
#assert(
  publishers.map(rate-share).slice(0, 4) == (96, 96, 34, 16),
  message: "a publisher's share at $3,000 changed",
)
#assert(
  (tf.filter(j => j.fee == 2950).len(), tf.len()) == (713, 721),
  message: "Taylor & Francis at $2,950 changed",
)
#assert(
  calc.round(100 * tf.filter(j => j.fee == 2950).len() / tf.len()) == 99,
  message: "the Taylor & Francis share changed",
)
#assert(
  by-publisher.at("Elsevier").map(j => j.fee).dedup().len() == 68,
  message: "the number of Elsevier fees changed",
)
#assert(
  (calc.min(..hybrid.map(j => j.fee)), calc.max(..hybrid.map(j => j.fee)))
    == (0, 5200),
  message: "the range of hybrid fees changed",
)
#assert(
  own.len() == own-names.len() and own.len() == 13,
  message: "a journal of the publication list is missing, or has two rows",
)
#assert(
  own.all(j => j.fee != going-rate and j.upper != going-rate),
  message: "one of the author's journals now lists $3,000",
)
#assert(
  own.filter(j => j.status == "hybrid").len() == 7,
  message: "the number of the author's hybrid journals changed",
)
#assert(
  own.filter(j => j.fee < going-rate).len() == 6,
  message: "the number of the author's journals under $3,000 changed",
)
#assert(
  own.sorted(key: j => (j.fee, j.name)).map(j => calc.round(j.fee))
    == (
      1539,
      2000,
      2067,
      2400,
      2483,
      2900,
      3200,
      3300,
      3600,
      4358,
      5000,
      5000,
      5000,
    ),
  message: "a fee of the author's journals changed",
)

// Fully open access journals; the others of 2018 list a fee per page.
#let gold = journals.filter(j => j.status == "gold" and j.fee != none)
#assert(
  (at-rate(gold), gold.len()) == (13, 661),
  message: "the count of fully open access journals at $3,000 changed",
)

// Bars of $50, so that $2,950 and $3,000 stay apart.
#let bin-width = 50
#let binned = hybrid.map(j => (
  fee: calc.round(j.fee / bin-width) * bin-width,
  publisher: j.publisher,
))
#assert(
  binned.filter(j => j.fee == going-rate).len() == at-rate(hybrid) + 1,
  message: "the $3,000 bar no longer holds a single other fee",
)

// Fonts: Bitter, a slab like the masthead of a journal, for the title; IBM Plex Sans for the rest.
#let slab = "Bitter"
#let sans = "IBM Plex Sans"

// Palette: one hue per publisher, a neutral grey for Elsevier, and orange for the author's journals.
// The five hues pass validate_palette.js on #fbfaf7 (light) and #0d1626 (dark).
#let ink = theme-minimal().at("ink", default: black)
#let paper = theme-minimal().at("paper", default: white)
#let dark = ink.oklab().components().first() > 50%
#let muted = ink.transparentize(35%)
#let colours = if dark {
  (
    rgb("#4a90d9"),
    rgb("#3f9d50"),
    rgb("#8b6cf0"),
    rgb("#8a93a3"),
    rgb("#e05aa0"),
  )
} else {
  (
    rgb("#2f6bb8"),
    rgb("#3f8f3a"),
    rgb("#7a4fc0"),
    rgb("#6b7280"),
    rgb("#b83280"),
  )
}
#let accent = if dark { rgb("#d9692a") } else { rgb("#c2510e") }
#let named(p, label: auto) = text(
  fill: colours.at(publishers.position(q => q == p)),
  weight: "bold",
  if label == auto { p } else { label },
)

#let note(..args) = annotate("text", font: sans, size: 7.5pt, ..args)
#let fee-limits = (0, 5300)
#let fee-axis = scale-continuous(
  limits: fee-limits,
  expand: (1%, 1%),
  breaks: (0, 1000, 2000, 3000, 4000, 5000),
  labels: v => "$" + (format-comma())(v),
)
#let panel-theme = theme-minimal(
  axis-text: element-text(font: sans, size: 6.5pt, colour: muted),
  axis-title: element-text(font: sans, size: 6.5pt, colour: ink),
  panel-grid-minor: element-blank(),
  panel-grid-major-x: element-blank(),
)
#let own-label(keep, offset, anchor) = geom-text(
  data: rows => rows.filter(keep),
  mapping: aes(nudge-x: offset),
  anchor: anchor,
  font: sans,
  size: 6.5pt,
)

#compose(
  defer(
    plot,
    data: count(binned, "fee", "publisher"),
    mapping: aes(x: "fee", y: "n", fill: "publisher"),
    layers: (
      geom-col(position: "stack", width: 0.9),
      note(
        x: 3080,
        y: 1750,
        label: [*#(format-comma())(at-rate(hybrid)) of #(format-comma())(hybrid.len())* hybrid journals\ list exactly \$3,000],
        anchor: "west",
      ),
      note(
        x: 2870,
        y: 680,
        label: [#named("Taylor & Francis") lists \$2,950],
        anchor: "east",
      ),
    ),
    scales: scales(
      x: fee-axis,
      y: scale-continuous(
        limits: (0, 2200),
        expand: (0%, 0%),
        breaks: breaks-width(500),
        labels: format-comma(),
      ),
      fill: scale-manual(values: colours, limits: publishers),
    ),
    coord: coord-cartesian(x-limits: fee-limits),
    labels: labels(x: none, y: "Hybrid journals"),
    guides: guides(default: none),
    theme: panel-theme,
  ),
  defer(
    plot,
    data: own,
    mapping: aes(x: "fee", y: "row", label: "name", fill: "status"),
    layers: (
      annotate(
        "vline",
        xintercept: going-rate,
        colour: muted,
        linetype: "dashed",
      ),
      geom-point(shape: "circle", colour: accent, stroke: 0.9pt, size: 1.7pt),
      own-label(j => j.fee < going-rate or j.fee >= 5000, -50, "east"),
      own-label(j => j.fee > going-rate and j.fee < 5000, 50, "west"),
    ),
    scales: scales(
      x: fee-axis,
      y: scale-continuous(limits: (-0.6, 5.6), breaks: ()),
      fill: scale-manual(values: (accent, paper), limits: ("hybrid", "gold")),
    ),
    coord: coord-cartesian(x-limits: fee-limits),
    labels: labels(
      x: "Fee to make one article open access (US dollars)",
      y: "My journals",
    ),
    guides: guides(default: none),
    theme: panel-theme,
  ),
  columns: 1,
  heights: (1.6, 1),
  gutter: 0.1cm,
  align-panels: true,
  labels: labels(
    title: "$3,000 Is the Going Rate for Open Access, Except Where I Publish",
    subtitle: [
      Hybrid journals sell subscriptions, and authors can pay a fee to make one article free to read. \
      In 2018, #named("Springer-Nature", label: "Springer Nature") and #named("Sage") asked \$3,000 in #rate-share("Sage")% of theirs, #named("Wiley") in #rate-share("Wiley")% and #named("Elsevier") in #rate-share("Elsevier")%. \
      The data covers #own.len() #text(fill: accent, weight: "bold")[journals I have published in], and none of them lists \$3,000 (filled dots: hybrid, open dots: fully open access).
    ],
    caption: [
      List prices of 2018, lower estimate, which can differ from what authors paid. Bars are \$50 wide.\
      Source: Butler et al. (2023), TidyTuesday 2026-12-29. Author: #link("https://mickael.canouil.fr")[Mickaël CANOUIL].
    ],
  ),
  theme: theme-minimal(
    plot-title: element-text(
      font: slab,
      size: 16pt,
      weight: "bold",
      colour: ink,
    ),
    plot-subtitle: element-text(font: sans, size: 7.5pt, colour: ink),
    plot-caption: element-text(
      font: sans,
      size: 5.5pt,
      colour: ink.transparentize(30%),
    ),
  ),
)
