// Gribouille and Keisen come from the typst-render preamble
// (assets/typst/_preamble.typ), so this file does not import them.

// One row per area and year, with `n`, the number of finds reported as treasure.
// A few areas have two rows for a year, so the rows are summed. "Unknown" is
// not an area. There is no data for 2009 to 2011, and 2025 is provisional.
// Source: data/treasure.csv (TidyTuesday 2026-12-22).
#let totals = {
  csv("data/treasure.csv", row-type: dictionary)
    .filter(r => r.Area != "Unknown")
    .fold((:), (acc, r) => {
      let by-year = acc.at(r.Area, default: (:))
      by-year.insert(r.Year, by-year.at(r.Year, default: 0) + int(r.n))
      acc + ((r.Area): by-year)
    })
}
#let years = totals.values().first().keys().map(int).sorted()
#let at(area, year) = totals.at(area).at(str(year))
#let leaders = years.map(y => (
  year: y,
  area: totals.keys().sorted(key: a => -at(a, y)).first(),
))
#let first-years(area) = leaders.filter(l => l.area == area).map(l => l.year)

#let area-count = 12
#let top = (
  totals
    .keys()
    .sorted(key: a => -totals.at(a).values().sum())
    .slice(0, area-count)
)
#let (rival, leader) = ("Hampshire", "Norfolk")

#assert(
  years == range(1998, 2009) + range(2012, 2026),
  message: "the years with data changed",
)
#assert(years.len() == 25, message: "the number of years with data changed")
#assert(
  first-years(leader).len() == 23,
  message: "the number of years with Norfolk first changed",
)
#assert(
  first-years(rival) == (2019, 2025),
  message: "the years with Hampshire first changed",
)
#assert(
  leaders.all(l => (
    totals.keys().filter(a => at(a, l.year) == at(l.area, l.year)).len() == 1
  )),
  message: "a year has a tie for first place",
)
#assert(
  (at(rival, 1998), at(rival, 2019), at(rival, 2024), at(rival, 2025))
    == (5, 104, 110, 173),
  message: "Hampshire's finds changed",
)
#assert(
  (at(leader, 1998), at(leader, 2019), at(leader, 2024), at(leader, 2025))
    == (40, 88, 138, 118),
  message: "Norfolk's finds changed",
)
#assert(
  calc.max(..years.map(y => at(leader, y))) == 138,
  message: "Norfolk's highest year changed",
)
#assert(at("Kent", 2025) == 116, message: "Kent in 2025 changed")
#assert(
  totals.keys().sorted(key: a => -at(a, 2025)).slice(0, 3)
    == (rival, leader, "Kent"),
  message: "the first three areas of 2025 changed",
)
#assert(
  top.sorted()
    == (
      "Dorset",
      "Essex",
      "Hampshire",
      "Kent",
      "Lincolnshire",
      "Norfolk",
      "Oxfordshire",
      "Somerset",
      "Suffolk",
      "Wiltshire and Swindon",
      "Yorkshire, East",
      "Yorkshire, North",
    ),
  message: "the areas with the most finds changed",
)

// `run` breaks each line at the years without data.
#let other = "other"
#let points = (
  top
    .map(a => years.map(y => (
      year: y,
      n: at(a, y),
      area: if a in (rival, leader) { a } else { other },
      run: a + if y < 2009 { " before" } else { " after" },
    )))
    .flatten()
)
#assert(
  calc.max(..points.filter(p => p.area == other).map(p => p.n)) == 116,
  message: "the highest value of the other areas changed",
)
#let two = points.filter(p => p.area != other)

// Fonts: Frank Ruhl Libre, a serif with an old printed look, for the title; Public Sans for the rest.
#let serif = "Frank Ruhl Libre"
#let sans = "Public Sans"

// Palette: gold for Hampshire and blue for Norfolk. The pair passes
// validate_palette.js on #fbfaf7 (light) and #0d1626 (dark). The other areas are a quiet grey.
#let ink = theme-minimal().at("ink", default: black)
#let dark = ink.oklab().components().first() > 50%
#let muted = ink.transparentize(30%)
#let (gold, blue) = if dark {
  (rgb("#c98a1e"), rgb("#5a8fd8"))
} else {
  (rgb("#96650a"), rgb("#2f6bb8"))
}
#let quiet = ink.transparentize(75%)

#let note(..args) = annotate("text", font: sans, size: 7pt, ..args)

#plot(
  data: points.filter(p => p.area == other),
  mapping: aes(x: "year", y: "n", group: "run", colour: "area"),
  layers: (
    geom-line(stroke: 0.7pt),
    geom-line(data: two, stroke: 2pt),
    geom-point(
      data: two.filter(p => p.area == rival and p.year in first-years(rival)),
      size: 2.4pt,
      stroke: none,
      fill: gold,
    ),
    note(
      x: 2025.4,
      y: at(rival, 2025),
      label: [*#rival*\ #at(rival, 2025) finds],
      anchor: "west",
      colour: gold,
    ),
    note(
      x: 2025.4,
      y: at(leader, 2025) + 5,
      label: [*#leader*\ #at(leader, 2025) finds],
      anchor: "west",
      colour: blue,
    ),
    annotate(
      "segment",
      x: 2019,
      xend: 2019,
      y: at(rival, 2019) + 3,
      yend: 151,
      colour: gold,
      stroke: 0.6pt,
    ),
    note(
      x: 2019,
      y: 162,
      label: [#rival first,\ #at(rival, 2019) to #at(leader, 2019)],
      colour: gold,
    ),
    note(x: 2010, y: 60, label: [No data for\ 2009 to 2011], colour: muted),
  ),
  scales: scales(
    x: scale-continuous(
      limits: (1998, 2028.5),
      breaks: (1998, 2003, 2008, 2012, 2016, 2019, 2025),
    ),
    y: scale-continuous(
      limits: (0, 180),
      expand: (0%, 2%),
      breaks: (0, 50, 100, 150),
    ),
    colour: scale-manual(
      values: (gold, blue, quiet),
      limits: (rival, leader, other),
    ),
  ),
  labels: labels(
    title: "Hampshire Overtook Norfolk for Treasure Finds in 2025",
    subtitle: [
      People who find old gold, silver or hoards in England, Wales and Northern Ireland must report them as treasure.\
      #text(fill: blue, weight: "bold")[Norfolk] had the most finds in #first-years(leader).len() of the #years.len() years with data, and #text(fill: gold, weight: "bold")[Hampshire] in the other two, 2019 and 2025. Grey lines are ten other areas.
    ],
    caption: [
      The #area-count areas with the most finds over all years. 2025 is provisional. The legal definition of treasure widened in July 2023.\
      Source: Department for Culture, Media and Sport, TidyTuesday 2026-12-22. Author: #link("https://mickael.canouil.fr")[Mickaël CANOUIL].
    ],
    x: none,
    y: "Treasure finds reported in the year",
  ),
  guides: guides(default: none),
  theme: theme-minimal(
    plot-title: element-text(
      font: serif,
      size: 17pt,
      weight: "bold",
      colour: ink,
    ),
    plot-subtitle: element-text(font: sans, size: 7.5pt, colour: ink),
    plot-caption: element-text(font: sans, size: 5.5pt, colour: muted),
    axis-text: element-text(font: sans, size: 6.5pt, colour: muted),
    axis-title: element-text(font: sans, size: 6.5pt, colour: ink),
    panel-grid-minor: element-blank(),
    panel-grid-major-x: element-blank(),
  ),
  width: auto,
  height: auto,
)
