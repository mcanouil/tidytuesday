// Gribouille and Keisen come from the typst-render preamble
// (assets/typst/_preamble.typ), so this file does not import them.

// One row per documented event. `category` is one of six kinds of miracle and
// `year` the year of the event (the death year for incorrupt bodies, the year
// of recognition for Lourdes cures, except the four cures of 1858).
// Source: data/catholic_miracles.csv (TidyTuesday 2026-12-01).
#let raw = csv("data/catholic_miracles.csv", row-type: dictionary)
#let events = {
  raw
    .filter(r => r.year not in ("NA", ""))
    .map(r => (category: r.category, year: int(r.year)))
}
#assert(events.len() == 1990, message: "the number of dated events changed")

// Years below 100 are scrape errors as often as early legends: the 47 AD
// apparition at Le Puy carries the day of its feast (11 July) as its year.
#let le-puy = raw.find(r => r.event_id == "MAR_0006")
#assert(le-puy != none, message: "the Le Puy apparition MAR_0006 is gone")
#assert(le-puy.year == "11" and le-puy.details.contains("In 47") and le-puy.details.contains("July 11"), message: "the Le Puy year was corrected")
#let padre-pio = raw.find(r => r.category == "Stigmata" and r.details.contains("Pio (1887-1968)"))
#assert(padre-pio != none, message: "the Padre Pio stigmata row is gone")
#assert(padre-pio.year == "20", message: "the Padre Pio year was corrected")
#let first-year = 100
#let kept = events.filter(r => r.year >= first-year)
#assert(kept.len() == 1481, message: "the number of events dated AD 100 or later changed")
#assert(
  count(events.filter(r => r.year < first-year), "category").map(t => (t.category, t.n)).sorted()
    == (("Eucharistic Miracle", 2), ("Marian Apparition", 445), ("Miraculous Image", 41), ("Stigmata", 21)),
  message: "the events dated before AD 100 changed",
)

// One row per kind, from the top ridge down: its total and its busiest stretch.
#let kinds = (
  (category: "Eucharistic Miracle", total: 145, from: 1200, to: 1399, peak: 53, period: [the 1200s and 1300s]),
  (category: "Incorrupt Body", total: 91, from: 1500, to: 1599, peak: 18, period: [the 1500s]),
  (category: "Miraculous Image", total: 126, from: 1600, to: 1699, peak: 37, period: [the 1600s]),
  (category: "Marian Apparition", total: 1034, from: 1900, to: 1999, peak: 533, period: [the 1900s]),
  (category: "Stigmata", total: 29, from: 1900, to: 1999, peak: 20, period: [the 1900s]),
  (category: "Lourdes Healing", total: 56, from: 1900, to: 1919, peak: 28, period: [1900 to 1919]),
)
#assert(
  kept.map(r => r.category).dedup().sorted() == kinds.map(k => k.category).sorted(),
  message: "the kinds of miracle changed",
)
#for k in kinds {
  let rows = kept.filter(r => r.category == k.category)
  let peak = rows.filter(r => r.year >= k.from and r.year <= k.to).len()
  assert((rows.len(), peak) == (k.total, k.peak), message: k.category + " changed")
}

#let tally = count(kept.map(r => (..r, century: calc.div-euclid(r.year, 100) * 100)), "century", "category")
#let centuries(category) = (
  tally.filter(t => t.category == category).sorted(key: t => -t.n).map(t => (t.century, t.n))
)
#assert(
  kinds.filter(k => k.to - k.from == 99).all(k => centuries(k.category).first().first() == k.from),
  message: "the busiest century of a kind changed",
)
#assert(
  centuries("Eucharistic Miracle").slice(0, 2) == ((1200, 27), (1300, 26)),
  message: "the 1200s and 1300s are no longer the two busiest centuries for Eucharistic miracles",
)
#let lourdes-years = kept.filter(r => r.category == "Lourdes Healing").map(r => r.year)
#assert(
  (calc.min(..lourdes-years), calc.max(..lourdes-years)) == (1858, 2018),
  message: "the span of Lourdes years changed",
)
#let lourdes-by-cure = raw.filter(r => r.category == "Lourdes Healing" and not r.details.contains("recognized " + r.year))
#assert(
  lourdes-by-cure.len() == 4 and lourdes-by-cure.all(r => r.year == "1858" and r.details.contains("recognized 1862")),
  message: "the Lourdes cures dated by the cure instead of the recognition changed",
)

#let comma = format-comma()
// Gribouille places axis tick labels by anchor and ignores `element-text(align:)`
// for them (see element-text docs), so each two-line label aligns its own lines.
#let row-label(k) = align(right)[#k.category \ #text(size: 6.5pt)[#comma(k.peak) of #comma(k.total) in #k.period]]

// validate_palette.js (dataviz): #7b6bb0 passes every check on #fbfaf7 (light)
// and #0d1626 (dark).
#let ridge = rgb("#7b6bb0")
#let ink = theme-minimal().at("ink", default: black)
#let title-font = "Cinzel" // Roman inscription capitals, for a Church record
#let body-font = "Alegreya"

#plot(
  data: kept,
  mapping: aes(x: "year", y: "category"),
  layers: (
    geom-density-ridges(
      mapping: aes(height: after-stat("_scaled")),
      scale: 0.9,
      fill: ridge,
      colour: ridge,
      alpha: 0.8,
      adjust: 0.6,
    ),
  ),
  scales: scales(
    x: scale-continuous(breaks: (200, 600, 1000, 1400, 1800, 2000), limits: (first-year, 2030)),
    y: scale-discrete(
      limits: kinds.rev().map(k => k.category),
      labels: kinds.rev().map(row-label),
      expand: (auto, 40%),
    ),
  ),
  labels: labels(
    title: "Each Era Had Its Own Miracles",
    subtitle: [When #comma(kept.len()) documented Catholic miracles took place, with each kind scaled to its own peak],
    caption: [
      #comma(events.len() - kept.len()) events dated before AD 100 are left out: many of these dates are scrape errors. Incorrupt bodies are dated by death and Lourdes cures by recognition, except four cures of 1858. \
      Source: MiracleHunter, Carlo Acutis exhibition and Lourdes Sanctuary (TidyTuesday 2026-12-01). Author: #link("https://mickael.canouil.fr")[Mickaël CANOUIL].
    ],
    x: none,
    y: none,
  ),
  guides: guides(default: none),
  theme: theme-minimal(
    plot-title: element-text(font: title-font, size: 16pt, weight: "bold"),
    plot-subtitle: element-text(font: body-font, size: 8.5pt),
    plot-caption: element-text(font: body-font, size: 6pt, colour: ink.transparentize(30%)),
    axis-text: element-text(font: body-font, size: 8pt),
    panel-grid-major-y: element-blank(),
    panel-grid-minor-x: element-blank(),
  ),
  width: auto,
  height: auto,
)
