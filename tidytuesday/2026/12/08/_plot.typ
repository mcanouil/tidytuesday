// Gribouille and Keisen come from the typst-render preamble
// (assets/typst/_preamble.typ), so this file does not import them.

// One row per state and the District of Columbia. `gap` is the number of extra
// dogs and cats its shelters would need to save in 2025 for every shelter to
// reach a 90% save rate; a flagged gap of 50 means "fewer than 50".
// Source: data/shelter_lifesaving.csv (TidyTuesday 2026-12-08).
#let raw = csv("data/shelter_lifesaving.csv", row-type: dictionary)
#assert(raw.all(r => r.gap not in ("NA", "")), message: "a state has no gap")
#let states = raw.map(r => (state: r.state, gap: int(r.gap))).sorted(key: r => -r.gap)
#let total = states.map(r => r.gap).sum()
#assert((states.len(), total) == (51, 395200), message: "the national gap changed")

#let no-gap = states.filter(r => r.gap == 0).map(r => r.state).sorted()
#assert(
  no-gap == ("Delaware", "New Hampshire", "Rhode Island", "Vermont"),
  message: "the states with no gap changed",
)
#let bounded = raw.filter(r => r.gap_is_upper_bound == "True").map(r => (r.state, r.gap))
#assert(
  bounded == (("Idaho", "50"), ("Montana", "50"), ("North Dakota", "50"), ("Wyoming", "50")),
  message: "the states reported as fewer than 50 changed",
)

#let ranked = states.enumerate().map(((i, r)) => (..r, rank: i + 1))
#let share-to(rank) = ranked.slice(0, rank).map(r => r.gap).sum() / total
#let top = ranked.slice(0, 5).map(r => (..r, share: share-to(r.rank)))
#assert(
  top.map(r => r.state) == ("Texas", "California", "North Carolina", "Alabama", "Florida"),
  message: "the five largest gaps changed",
)
#assert(
  share-to(4) < 0.5 and share-to(5) > 0.5 and ranked.slice(0, 5).map(r => r.gap).sum() == 211400,
  message: "it no longer takes five states to pass half the gap",
)

// The smallest non-zero gaps, added up until one more would pass Texas.
#let texas = states.first()
#let tail = {
  let picked = ()
  let acc = 0
  for r in states.filter(r => r.gap > 0).rev() {
    if acc + r.gap > texas.gap { break }
    acc += r.gap
    picked.push(r)
  }
  picked
}
#let tail-sum = tail.map(r => r.gap).sum()
#assert(texas.gap * 5 < total and texas.gap * 5 > total * 0.995, message: "Texas is no longer just under a fifth of the gap")
#assert(states.at(1) == (state: "California", gap: 54400), message: "California's gap changed")
#assert(
  (texas.state, texas.gap, tail.len(), tail-sum) == ("Texas", 78800, 32, 70500),
  message: "Texas or the smallest gaps that it outweighs changed",
)
#assert(tail.any(r => r.state == "District of Columbia"), message: "the District of Columbia is no longer among the smallest gaps")

#let comma = format-comma()
#let versus = ((who: "Texas", gap: texas.gap),) + tail.map(r => (who: "tail", gap: r.gap))
#let totals = (
  (who: "Texas", gap: texas.gap, label: comma(texas.gap)),
  (who: "tail", gap: tail-sum, label: comma(tail-sum)),
)

// validate_palette.js (dataviz): #c0573a and #5a7fc0 pass every check on
// #fbfaf7 (light) and #0d1626 (dark).
#let accent = rgb("#c0573a")
#let quiet = rgb("#5a7fc0")
#let ink = theme-minimal().at("ink", default: black)
#let paper = theme-minimal().at("paper", default: white)
#let title-font = "Bitter" // a sturdy slab serif for a public-service report
#let body-font = "Karla"

#let panel-theme = theme-minimal(
  plot-title: element-text(font: title-font, size: 10pt, weight: "bold"),
  axis-text: element-text(font: body-font, size: 7.5pt),
  axis-title: element-text(font: body-font, size: 7.5pt),
  panel-grid-major-x: element-blank(),
  panel-grid-minor-x: element-blank(),
  panel-grid-minor-y: element-blank(),
  panel-grid-major-y: element-line(colour: ink.transparentize(75%), stroke: 0.3pt),
)

#compose(
  defer(
    plot,
    data: ranked,
    mapping: aes(x: "rank"),
    layers: (
      geom-hline(yintercept: 0.5, linetype: "dashed", colour: quiet),
      // Gribouille `stat-ecdf` has no `pad` (ggplot2 `stat_ecdf(pad = TRUE)`),
      // so a zero-weight row at rank 0 starts the curve at the origin.
      geom-step(
        data: ((state: none, gap: 0, rank: 0),) + ranked,
        mapping: aes(weight: "gap"),
        stat: stat-ecdf(),
        colour: accent,
        stroke: 1pt,
      ),
      geom-point(data: top, mapping: aes(y: "share"), shape: "circle", size: 2.2pt, fill: accent, colour: accent),
      geom-text(
        data: top,
        mapping: aes(y: "share", label: "state"),
        anchor: "west",
        nudge-x: 1.2,
        nudge-y: -0.02,
        size: 7pt,
        font: body-font,
      ),
    ),
    scales: scales(
      x: scale-continuous(breaks: (1, 5, 15, 25, 35, 45, 51), limits: (0, 51), expand: (0%, 2%)),
      y: scale-continuous(limits: (0, 1), labels: format-percent(), expand: (0%, 2%)),
    ),
    labels: labels(
      title: "Five States Hold More Than Half the Gap",
      x: "States, Ranked from Largest to Smallest Gap",
      y: "Cumulative Share of the National Gap",
    ),
    theme: panel-theme,
  ),
  defer(
    plot,
    data: versus,
    mapping: aes(x: "who", y: "gap", fill: "who"),
    layers: (
      geom-col(width: 0.6, position: "stack", colour: paper, stroke: 0.4pt),
      geom-text(
        data: totals,
        mapping: aes(x: "who", y: "gap", label: "label"),
        inherit-aes: false,
        anchor: "south",
        nudge-y: 1500,
        size: 8pt,
        font: body-font,
      ),
    ),
    scales: scales(
      x: scale-discrete(limits: ("Texas", "tail"), labels: ("Texas", [#tail.len() smallest gaps])),
      y: scale-continuous(labels: comma, expand: (0%, 10%)),
      fill: scale-manual(values: (accent, quiet), limits: ("Texas", "tail")),
    ),
    labels: labels(
      title: [Texas Against the #tail.len() Smallest Gaps],
      x: none,
      y: "Dogs and Cats to Save",
    ),
    guides: guides(default: none),
    theme: panel-theme,
  ),
  widths: (1.6, 1),
  gutter: 0.8cm,
  labels: labels(
    title: [Texas Outweighs the #tail.len() Smallest Gaps Combined],
    subtitle: [Dogs and cats that US shelters would need to save in 2025 for every shelter to reach a 90% save rate: #comma(total) in all],
    caption: [
      #no-gap.len() states have no gap: #no-gap.join(", ", last: " and "). Gaps reported as fewer than 50 count as 50. \
      Source: Best Friends Animal Society via Wagopedia (TidyTuesday 2026-12-08). Author: #link("https://mickael.canouil.fr")[Mickaël CANOUIL].
    ],
  ),
  theme: theme-minimal(
    plot-title: element-text(font: title-font, size: 16pt, weight: "bold"),
    plot-subtitle: element-text(font: body-font, size: 8.5pt),
    plot-caption: element-text(font: body-font, size: 6pt, colour: ink.transparentize(30%)),
  ),
  width: auto,
  height: auto,
)
