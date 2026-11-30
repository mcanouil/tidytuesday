// Gribouille and Keisen come from the typst-render preamble
// (assets/typst/_preamble.typ), so this file does not import them.

// One row per adult in NHANES 1999 to 2018 who gave a blood sample and could be
// linked to the death records. `age` is the age at the exam, `total_chol` the
// total cholesterol in mg/dL, `died` is 1 if the adult had died by the end of
// 2019, and `cause_of_death` the underlying cause for those who died.
// The file keeps only the columns that the figure uses.
// Source: data/cholesterol_mortality.csv (TidyTuesday 2026-11-17).

// NHANES top-codes ages: 85 up to 2006 and 80 from 2007, so ages 81 to 85 only
// exist in the early cycles. The last band is "80 and over" to keep the two
// codes together. Each band is drawn at its middle.
#let band-of(age) = if age >= 80 { 82.5 } else if age < 20 { 19 } else { calc.floor(age / 5) * 5 + 2.5 }

#let adults = {
  let rows = ()
  for r in csv("data/cholesterol_mortality.csv", row-type: dictionary) {
    if r.total_chol in ("NA", "") or r.age in ("NA", "") or r.died in ("NA", "") { continue }
    let age = float(r.age)
    rows.push((
      age: age,
      band: band-of(age),
      chol: float(r.total_chol),
      died: int(r.died),
      cause: r.cause_of_death,
    ))
  }
  rows
}

// The numbers that the figure and the page print.
#let share-died(rows) = mean(rows.map(r => r.died)).y
#let by-band = summarise(
  adults,
  chol: rows => mean(rows.map(r => r.chol)).y,
  died: share-died,
  by: "band",
).map(r => (str(r.band), r)).to-dict()
#let at-band(b) = {
  let r = by-band.at(str(b), default: none)
  assert(r != none, message: "age band " + str(b) + " is missing")
  r
}
// Adults aged 60 and over, below 160 mg/dL or at 240 mg/dL and above.
#let over-60 = adults.filter(r => r.age >= 60)
#let low = over-60.filter(r => r.chol < 160)
#let high = over-60.filter(r => r.chol >= 240)
#let low-beats-high = (62.5, 67.5, 72.5, 77.5, 82.5).filter(b => {
  share-died(low.filter(r => r.band == b)) > share-died(high.filter(r => r.band == b))
})
#let deaths = adults.filter(r => r.died == 1).len()
#let top-cause = count(adults.filter(r => r.cause not in ("NA", "", "All other causes")), "cause", sort: true).first()
#let pct(share) = calc.round(share * 100)
#let comma = format-number()

#assert(adults.len() == 52677, message: "the count of adults with a total cholesterol changed")
#assert(deaths == 7643, message: "the count of deaths changed")
#assert(top-cause.cause == "Heart disease", message: "heart disease is no longer the most common named cause")
#assert(top-cause.n == 1969, message: "the count of heart disease deaths changed")
#assert(by-band.len() == 14, message: "the count of age bands changed")
#assert(
  calc.max(..adults.map(r => r.age)) == 85 and adults.any(r => r.age == 80),
  message: "the top codes of 80 and 85 changed",
)
#assert(
  calc.round(at-band(52.5).chol) == 206 and calc.round(at-band(57.5).chol) == 206,
  message: "the midlife peak of 206 mg/dL moved",
)
#assert(by-band.values().all(r => r.chol <= at-band(57.5).chol), message: "the peak is no longer at 55 to 59")
#assert(calc.round(at-band(82.5).chol) == 191, message: "the mean at 80 and over is no longer 191 mg/dL")
#assert(
  pct(at-band(47.5).died) == 6 and pct(at-band(57.5).died) == 12,
  message: "the 6% to 12% death share at 45 to 59 changed",
)
#assert(
  pct(share-died(low)) == 39 and pct(share-died(high)) == 37,
  message: "the 39% against 37% death share after 60 changed",
)
#assert(
  calc.round(mean(low.map(r => r.age)).y) == 72 and calc.round(mean(high.map(r => r.age)).y) == 70,
  message: "the mean ages of 72 and 70 after 60 changed",
)
#assert(low-beats-high == (62.5,), message: "low cholesterol no longer dies more often in 60 to 64 only")
#assert(
  (27.5, 32.5, 37.5, 42.5, 47.5, 52.5, 57.5, 62.5, 67.5, 72.5, 77.5, 82.5)
    .windows(2)
    .all(((a, b)) => at-band(a).died <= at-band(b).died),
  message: "the death share no longer climbs with every band after 30",
)
#assert(calc.round(at-band(19).chol) == 166, message: "the mean at 18 to 19 is no longer 166 mg/dL")
#assert(
  (19, 22.5, 27.5).all(b => pct(at-band(b).died) == 1),
  message: "the death share under 30 is no longer about 1%",
)
#assert(
  pct(at-band(77.5).died) == 50 and pct(at-band(82.5).died) == 68,
  message: "the 50% to 68% death share at 75 and over changed",
)

// Palette, checked with the dataviz validate_palette.js script (categorical,
// two slots): all checks pass on #fbfaf7 (light) and #0d1626 (dark).
// WCAG text contrast: light 4.6:1 and 4.7:1, dark 5.6:1 and 5.4:1.
#let ink = theme-minimal().at("ink", default: black)
#let dark = ink.oklab().components().first() > 50%
#let midlife = if dark { rgb("#1fa08c") } else { rgb("#00825f") }
#let oldest = if dark { rgb("#d6704a") } else { rgb("#b9502f") }
#let muted = ink.transparentize(30%)

// Public Sans is the typeface of US government websites, and NHANES is a US
// government survey.
#let body-font = "Public Sans"

// The two shaded age bands are the link between the panels.
#let tint = if dark { 0.22 } else { 0.12 }
#let bands(top) = (
  annotate("rect", xmin: 45, xmax: 60, ymin: 0, ymax: top, fill: midlife, alpha: tint),
  annotate("rect", xmin: 75, xmax: 86, ymin: 0, ymax: top, fill: oldest, alpha: tint),
)
#let note(x, y, body, colour, anchor: "center") = annotate(
  "text", x: x, y: y, label: body, colour: colour, size: 7pt, font: body-font, anchor: anchor,
)
#let age-scale = scale-continuous(limits: (17, 86), breaks: (20, 30, 40, 50, 60, 70, 80), expand: (0%, 0%))
#let panel-theme = theme-minimal(
  plot-title: element-text(font: body-font, size: 9pt, weight: "bold", colour: ink),
  axis-title: element-text(font: body-font, size: 7pt, colour: ink),
  axis-text: element-text(font: body-font, size: 6.5pt, colour: muted),
  panel-grid-minor: element-blank(),
  panel-grid-major-x: element-blank(),
  axis-ticks-x: element-tick(colour: muted, stroke: 0.5pt, length: 0.1cm),
)
#let mean-point = geom-pointrange(stat: stat-summary(fun: "mean-cl-normal"), colour: ink, size: 1.6pt)

#compose(
  defer(
    plot,
    data: adults,
    mapping: aes(x: "band", y: "chol"),
    layers: (
      ..bands(215),
      mean-point,
      note(52.5, 213.5, align(center)[Peak in \ midlife], midlife, anchor: "north"),
      note(80.5, 213.5, align(center)[75 and \ over], oldest, anchor: "north"),
    ),
    scales: scales(
      x: age-scale,
      y: scale-continuous(limits: (160, 215), breaks: (160, 170, 180, 190, 200, 210), expand: (0%, 0%)),
    ),
    labels: labels(
      title: "Cholesterol Peaks at 50 to 59, Then Falls",
      x: "Age at the exam (years)",
      y: "Mean total cholesterol (mg/dL)",
    ),
    theme: panel-theme,
  ),
  defer(
    plot,
    data: adults,
    mapping: aes(x: "band", y: "died"),
    layers: (
      ..bands(1),
      mean-point,
      note(52.5, 0.975, align(center)[6% to 12% \ died], midlife, anchor: "north"),
      note(80.5, 0.975, align(center)[50% to \ 68% \ died], oldest, anchor: "north"),
    ),
    scales: scales(
      x: age-scale,
      y: scale-continuous(limits: (0, 1), breaks: (0, 0.25, 0.5, 0.75, 1), labels: format-percent(), expand: (0%, 0%)),
    ),
    labels: labels(
      title: "After 30, the Share Who Died Climbs with Every Band",
      x: "Age at the exam (years)",
      y: "Died by the end of 2019",
    ),
    theme: panel-theme,
  ),
  align-panels: true,
  gutter: 0.8cm,
  labels: labels(
    title: "Don't Fall Into the Age Trap",
    subtitle: [
      Age confounds the raw link: the #text(fill: oldest)[oldest adults] carry less cholesterol than those in #text(fill: midlife)[midlife] and die the most, so low cholesterol looks deadly in old age.
      Heart disease caused #comma(top-cause.n) of the #comma(deaths) deaths, the most common named cause.
    ],
    caption: [
      Mean and 95% interval for each age band of #comma(adults.len()) adults, unweighted: 18 to 19, then five-year bands up to 80 and over, where NHANES top-codes ages. \
      Source: NHANES 1999 to 2018 linked to deaths up to 2019 (TidyTuesday 2026-11-17). Author: #link("https://mickael.canouil.fr")[Mickaël CANOUIL].
    ],
  ),
  theme: theme-minimal(
    plot-title: element-text(font: body-font, size: 16pt, weight: "bold", colour: ink),
    plot-subtitle: element-text(font: body-font, size: 7.5pt, colour: ink),
    plot-caption: element-text(font: body-font, size: 5.5pt, colour: muted),
  ),
)
