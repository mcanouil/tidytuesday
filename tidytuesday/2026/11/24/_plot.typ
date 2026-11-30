// Gribouille and Keisen come from the typst-render preamble
// (assets/typst/_preamble.typ), so this file does not import them.

// locations: one row per place, with its country, its coordinates and
// `n_productions`, the number of titles filmed there.
// production_locations: one row per Wikidata filming location (P915) statement.
// productions: one row per film or TV series, used to find Derrick by title.
// Source: data/*.csv (TidyTuesday 2026-11-24).
#let places = csv("data/locations.csv", row-type: dictionary)
#let links = csv("data/production_locations.csv", row-type: dictionary)
#let productions = csv("data/productions.csv", row-type: dictionary)

#let derrick = productions.find(p => p.title == "Derrick")
#assert(derrick != none, message: "Derrick is no longer in productions.csv")
#assert((derrick.year, derrick.end_year) == ("1974", "1998"), message: "Derrick's run changed")
#let munich = places.find(p => p.name == "Munich")
#assert(munich != none, message: "Munich is no longer in locations.csv")

// A place found in no other title has `n_productions` equal to 1.
#let derrick-ids = links.filter(l => l.production_id == derrick.production_id).map(l => (l.location_id, true)).to-dict()
#let link-counts = links.fold((:), (acc, l) => { acc.insert(l.location_id, acc.at(l.location_id, default: 0) + 1); acc })
#assert(
  places.filter(p => p.n_productions == "1").all(p => link-counts.at(p.location_id, default: 0) == 1),
  message: "a place marked as used once appears under more than one title",
)
#let single-use = places.filter(p => p.n_productions == "1").map(p => (p.location_id, true)).to-dict()
#let only-tag = "Found in no other title"
#let other-tag = "Every other place"
#let source(p) = if p.location_id in derrick-ids and p.location_id in single-use { only-tag } else { other-tag }

// Great-circle distance in km from the Munich point of locations.csv.
#let (la1, lo1) = (float(munich.latitude) * 1deg, float(munich.longitude) * 1deg)
#let km(p) = {
  let (la2, lo2) = (float(p.latitude) * 1deg, float(p.longitude) * 1deg)
  let a = calc.pow(calc.sin((la2 - la1) / 2), 2) + calc.cos(la1) * calc.cos(la2) * calc.pow(calc.sin((lo2 - lo1) / 2), 2)
  2 * 6371 * calc.asin(calc.sqrt(a)) / 1rad
}

// Panel A: places per country, Derrick's own places split out.
#let tagged = places.filter(p => p.country not in ("", "NA")).map(p => (country: p.country, source: source(p)))
#let ranked(rows) = count(rows, "country").sorted(key: r => (-r.n, r.country)).map(r => r.country)
#let top = ranked(tagged).slice(0, 10)
#let without-derrick = ranked(tagged.filter(r => r.source == other-tag))
#let germany = tagged.filter(r => r.country == "Germany")
#let germany-rest = germany.filter(r => r.source == other-tag).len()

// Panel B: Derrick's places by distance from Munich, in 5 km bands; the last band holds every place past 100 km.
#let derrick-places = places.filter(p => p.location_id in derrick-ids).map(p => (km: km(p), source: source(p)))
#let band-width = 5
#let last-band = 100
#let banded = derrick-places.map(p => p + (band: calc.min(calc.floor(p.km / band-width) * band-width, last-band) + band-width / 2))
#let median-km = median(derrick-places.map(p => p.km)).y
#let far = derrick-places.filter(p => p.km > last-band)
#assert(far.len() > 0, message: "no place lies beyond 100 km, so the farthest distance cannot be computed")
#let farthest = calc.round(calc.max(..far.map(p => p.km)))
#let only-count = derrick-places.filter(p => p.source == only-tag).len()

// The next title by places found in no other title.
#let single-by-title = count(links.filter(l => l.location_id in single-use), "production_id").sorted(key: r => -r.n)
#assert(single-by-title.len() >= 2, message: "fewer than two titles have places found in no other title")
#let runner-up = productions.find(p => p.production_id == single-by-title.at(1).production_id)
#assert(runner-up != none, message: "the runner-up title is missing from productions.csv")

#assert(derrick-places.len() == 173, message: "Derrick's place count changed")
#assert(only-count == 164, message: "Derrick's places found in no other title changed")
#assert(germany.filter(r => r.source == only-tag).len() == 163, message: "Derrick's German places found in no other title changed")
#assert((germany.len(), germany-rest) == (409, 246), message: "Germany's place counts changed")
#assert(top.position(c => c == "Germany") == 4, message: "Germany is no longer 5th")
#assert(without-derrick.position(c => c == "Germany") == 6, message: "Germany without Derrick is no longer 7th")
#assert(
  top == ("France", "United States", "United Kingdom", "Spain", "Germany", "Czech Republic", "Italy", "Finland", "Sweden", "Canada"),
  message: "the top 10 countries changed",
)
#assert(single-by-title.at(0).production_id == derrick.production_id, message: "Derrick no longer leads")
#assert((runner-up.title, single-by-title.at(1).n) == ("Doctor Who", 31), message: "the runner-up changed")
#assert(without-derrick.slice(4, 7) == ("Czech Republic", "Italy", "Germany"), message: "the countries that pass Germany without Derrick changed")
#assert(banded.filter(p => p.band < band-width).len() == 73, message: "the first 5 km band no longer holds 73 places")
#assert(calc.round(median-km, digits: 1) == 8.4, message: "the median distance changed")
#assert(derrick-places.filter(p => p.km <= 10).len() == 92, message: "places within 10 km changed")
#assert((far.len(), farthest) == (14, 503), message: "places beyond 100 km changed")

// Fonts: Oswald, condensed like 1970s television credits, for the titles; IBM Plex Sans for the rest.
#let display = "Oswald"
#let sans = "IBM Plex Sans"

// Palette, contrast (WCAG) on #fbfaf7 (light) and #0d1626 (dark):
// gold #9a6a12 4.53:1, grey #8a8f99 3.11:1 (light); gold #e0b35a 9.28:1, grey #6b7280 3.75:1 (dark).
// Checked as WCAG contrast ratios, not with validate_palette.js.
#let ink = theme-minimal().at("ink", default: black)
#let dark = ink.oklab().components().first() > 50%
#let gold = if dark { rgb("#e0b35a") } else { rgb("#9a6a12") }
#let grey = if dark { rgb("#6b7280") } else { rgb("#8a8f99") }
#let fill-scale = scale-manual(values: (gold, grey), limits: (only-tag, other-tag))

#let note(..args) = annotate("text", font: sans, size: 6.5pt, colour: ink, ..args)

#let panel-theme = theme-minimal(
  plot-title: element-text(font: display, size: 9pt, colour: ink),
  axis-text: element-text(font: sans, size: 6.5pt, colour: ink.transparentize(25%)),
  axis-title: element-text(font: sans, size: 6.5pt, colour: ink),
  panel-grid-minor: element-blank(),
)

#compose(
  defer(
    plot,
    data: tagged.filter(r => r.country in top),
    mapping: aes(x: "country", fill: "source"),
    layers: (
      geom-bar(width: 0.75),
      note(x: "Germany", y: germany.len() + 20, label: [#germany.len() places, #germany-rest without _Derrick_], anchor: "west"),
    ),
    scales: scales(
      x: scale-discrete(limits: top),
      y: scale-continuous(limits: (0, 1300), expand: (0%, 0%), breaks: (0, 400, 800, 1200)),
      fill: fill-scale,
    ),
    coord: coord-flip(),
    labels: labels(title: [Without Derrick, Germany Falls from 5th to 7th], x: none, y: "Filming places"),
    guides: guides(default: none),
    theme: panel-theme + theme(panel-grid-major-y: element-blank()),
  ),
  defer(
    plot,
    data: banded,
    mapping: aes(x: "band", fill: "source"),
    layers: (
      geom-bar(width: 0.9),
      annotate("vline", xintercept: median-km, colour: ink, linetype: "dashed"),
      note(x: median-km + 2, y: 50, label: [Half lie within #calc.round(median-km, digits: 1) km], anchor: "west"),
      geom-text(
        data: ((band: last-band + band-width / 2, n: far.len(), label: [#far.len() beyond #last-band km]),),
        mapping: aes(x: "band", y: "n", label: "label", nudge-x: -14, nudge-y: 16),
        inherit-aes: false,
        font: sans,
        size: 6.5pt,
        colour: ink,
        segment: true,
        segment-colour: ink,
        arrow: arrow(length: 3pt),
      ),
    ),
    scales: scales(
      x: scale-continuous(
        limits: (0, last-band + band-width),
        expand: (0%, 0%),
        breaks: (0, 25, 50, 75, last-band + band-width / 2),
        labels: ("Munich", "25 km", "50 km", "75 km", [#last-band km+]),
      ),
      y: scale-continuous(limits: (0, 80), expand: (0%, 0%)),
      fill: fill-scale,
    ),
    labels: labels(title: [Most of Its Places Sit around Munich], x: "Distance from Munich, 5 km bands", y: "Filming places"),
    guides: guides(default: none),
    theme: panel-theme + theme(
      panel-grid-major-x: element-blank(),
      axis-ticks-x: element-tick(colour: ink.transparentize(25%), stroke: 0.5pt, length: 0.1cm),
    ),
  ),
  widths: (1.15, 1),
  gutter: 0.8cm,
  align-panels: true,
  labels: labels(
    title: "Don't Read the Map, Read the Editors",
    subtitle: [
      Wikidata lists #derrick-places.len() filming places for the TV series _Derrick_ (#derrick.year to #derrick.end_year), and #text(fill: gold, weight: "bold")[#only-count are found in no other title]. \
      The next title, #emph(runner-up.title), has #single-by-title.at(1).n. \
      Grey marks every other place.
    ],
    caption: [
      Places are Wikidata filming locations (P915). Distance is measured from the Munich point in the data; the last band holds every place beyond #last-band km, up to #farthest km. \
      Source: Movie Scene Map (TidyTuesday 2026-11-24). Author: #link("https://mickael.canouil.fr")[Mickaël CANOUIL].
    ],
  ),
  theme: theme-minimal(
    plot-title: element-text(font: display, size: 16pt, weight: "bold", colour: ink),
    plot-subtitle: element-text(font: sans, size: 7.5pt, colour: ink),
    plot-caption: element-text(font: sans, size: 5.5pt, colour: ink.transparentize(30%)),
  ),
)
