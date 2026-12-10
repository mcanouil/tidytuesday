// Gribouille and Keisen come from the typst-render preamble
// (assets/typst/_preamble.typ), so this file does not import them.

// One row per documented event. `category` is one of six kinds of miracle and
// `year` the year of the event (the death year for incorrupt bodies, the year
// of recognition for Lourdes cures).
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
#let kept = events.filter(r => r.year >= 100)
#assert(kept.len() == 1481, message: "the number of events dated AD 100 or later changed")
#let dropped(category) = events.filter(r => r.category == category and r.year < 100).len()
#assert(
  (dropped("Marian Apparition"), dropped("Miraculous Image"), dropped("Stigmata"), dropped("Eucharistic Miracle"))
    == (445, 41, 21, 2),
  message: "the events dated before AD 100 changed",
)

#let order = (
  "Lourdes Healing",
  "Stigmata",
  "Marian Apparition",
  "Miraculous Image",
  "Incorrupt Body",
  "Eucharistic Miracle",
)
#assert(
  kept.map(r => r.category).dedup().sorted() == order.sorted(),
  message: "the categories changed",
)

#let in-category(category) = kept.filter(r => r.category == category)
#let in-years(category, from, to) = in-category(category).filter(r => r.year >= from and r.year <= to).len()

#let eucharistic = in-category("Eucharistic Miracle").len()
#let eucharistic-peak = in-years("Eucharistic Miracle", 1200, 1399)
#let incorrupt = in-category("Incorrupt Body").len()
#let incorrupt-peak = in-years("Incorrupt Body", 1500, 1599)
#let image = in-category("Miraculous Image").len()
#let image-peak = in-years("Miraculous Image", 1600, 1699)
#let marian = in-category("Marian Apparition").len()
#let marian-peak = in-years("Marian Apparition", 1900, 1999)
#let stigmata = in-category("Stigmata").len()
#let stigmata-peak = in-years("Stigmata", 1900, 1999)
#let lourdes = in-category("Lourdes Healing").len()
#let lourdes-peak = in-years("Lourdes Healing", 1900, 1919)
#assert((eucharistic, eucharistic-peak) == (145, 53), message: "Eucharistic miracles changed")
#assert((incorrupt, incorrupt-peak) == (91, 18), message: "incorrupt bodies changed")
#assert((image, image-peak) == (126, 37), message: "miraculous images changed")
#assert((marian, marian-peak) == (1034, 533), message: "Marian apparitions changed")
#assert((stigmata, stigmata-peak) == (29, 20), message: "stigmata changed")
#assert((lourdes, lourdes-peak) == (56, 28), message: "Lourdes cures changed")
#let busiest-century(category) = {
  let counts = range(1, 21).map(c => (c * 100, in-years(category, c * 100, c * 100 + 99)))
  counts.sorted(key: c => -c.at(1)).first().first()
}
#assert(
  (
    busiest-century("Incorrupt Body"),
    busiest-century("Miraculous Image"),
    busiest-century("Marian Apparition"),
    busiest-century("Stigmata"),
  )
    == (1500, 1600, 1900, 1900),
  message: "the busiest century of a kind changed",
)
#assert(
  range(1, 21).filter(c => c not in (12, 13)).all(c => in-years("Eucharistic Miracle", c * 100, c * 100 + 99) < 26)
    and in-years("Eucharistic Miracle", 1200, 1299) == 27
    and in-years("Eucharistic Miracle", 1300, 1399) == 26,
  message: "the 1200s and 1300s are no longer the two busiest centuries for Eucharistic miracles",
)
#let lourdes-years = in-category("Lourdes Healing").map(r => r.year)
#assert(
  (calc.min(..lourdes-years), calc.max(..lourdes-years)) == (1858, 2018),
  message: "the span of Lourdes recognitions changed",
)

#let comma = format-comma()
#let notes = (
  (category: "Eucharistic Miracle", year: 1150, label: [#eucharistic-peak of #eucharistic in the 1200s and 1300s]),
  (category: "Incorrupt Body", year: 1000, label: [#incorrupt-peak of #incorrupt in the 1500s]),
  (category: "Miraculous Image", year: 1200, label: [#image-peak of #image in the 1600s]),
  (category: "Marian Apparition", year: 1500, label: [#comma(marian-peak) of #comma(marian) in the 1900s]),
  (category: "Stigmata", year: 1820, label: [#stigmata-peak of #stigmata in the 1900s]),
  (category: "Lourdes Healing", year: 1850, label: [#lourdes-peak of #lourdes in 1900 to 1919]),
)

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
    geom-text(
      data: notes,
      mapping: aes(x: "year", y: "category", label: "label"),
      inherit-aes: false,
      anchor: "east",
      nudge-y: 0.25,
      size: 7pt,
      font: body-font,
    ),
  ),
  scales: scales(
    x: scale-continuous(breaks: (200, 600, 1000, 1400, 1800, 2000), limits: (100, 2030)),
    y: scale-discrete(limits: order, expand: (auto, 40%)),
  ),
  labels: labels(
    title: "Every Kind of Miracle Has Its Own Century",
    subtitle: [When #comma(kept.len()) documented Catholic miracles took place, with each kind scaled to its own peak],
    caption: [
      #comma(events.len() - kept.len()) events dated before AD 100 are left out: many of these dates are scrape errors. Incorrupt bodies are dated by death and Lourdes cures by recognition. \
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
