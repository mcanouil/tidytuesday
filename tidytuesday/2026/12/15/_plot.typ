// Gribouille and Keisen come from the typst-render preamble
// (assets/typst/_preamble.typ), so this file does not import them.

// One row per choice of Time magazine, so a shared year has two rows.
// `runners_up` is one string of names with no separator, and it starts with
// "Time did not release" when there is no list.
// Source: data/clean_table.csv (TidyTuesday 2026-12-15).
#let choices = csv("data/clean_table.csv", row-type: dictionary).map(r => (
  year: int(r.year),
  name: r.name,
  notes: r.notes,
  runners: if r.runners_up.starts-with("Time did not release") {
    none
  } else {
    r.runners_up
  },
))

// Everyone who is in the runners-up of two years or more. The names have no
// separator, so this list was made by hand from the word sequences that come
// back in several years. The value is the text to look for in `runners_up`.
#let people = (
  "Alan Greenspan": "Alan Greenspan",
  "Boris Yeltsin": "Boris Yeltsin",
  "Catherine, Princess of Wales": "Catherine, ",
  "Diana, Princess of Wales": "Diana, ",
  "Donald Trump": "Donald Trump",
  "Elon Musk": "Elon Musk",
  "Gerald Ford": "Gerald Ford",
  "Henry Kissinger": "Henry Kissinger",
  "Hillary Clinton": "Hillary ",
  "Hu Jintao": "Hu Jintao",
  "J. K. Rowling": "Rowling",
  "Jerome Powell": "Jerome Powell",
  "John Paul II": "John Paul II",
  "Margaret Thatcher": "Margaret Thatcher",
  "Mikhail Gorbachev": "Mikhail Gorbachev",
  "Nancy Pelosi": "Nancy Pelosi",
  "Nelson Mandela": "Mandela",
  "Oliver North": "Oliver North",
  "Paul Volcker": "Paul Volcker",
  "Robert Mueller": "Robert Mueller",
  "Ronald Reagan": "Ronald Reagan",
  "Vladimir Putin": "Vladimir Putin",
  "Xi Jinping": "Xi Jinping",
)

// Years in which Time chose a small group that it named one by one.
#let in-group(person, choice) = (
  (person == "Nelson Mandela" and choice.name == "The Peacemakers")
    or (person == "Elon Musk" and choice.name == "The Architects of AI")
)
#let events = (
  people
    .pairs()
    .map(((person, pattern)) => {
      let chosen = choices
        .filter(c => c.name == person or in-group(person, c))
        .map(c => c.year)
        .dedup()
      let runner = choices
        .filter(c => c.runners != none and c.runners.contains(pattern))
        .map(c => c.year)
        .dedup()
      (
        chosen.map(y => (person: person, year: y, kind: "chosen"))
          + runner.map(y => (person: person, year: y, kind: "runner-up"))
      )
    })
    .flatten()
)
#let years-of(person, kind) = (
  events
    .filter(e => e.person == person and e.kind == kind)
    .map(e => e.year)
    .sorted()
)
#let first-runner(person) = years-of(person, "runner-up").first()
#let by-first(persons) = persons.sorted(key: p => (first-runner(p), p))
#let never = by-first(people
  .keys()
  .filter(p => years-of(p, "chosen").len() == 0))
#let also = by-first(people.keys().filter(p => years-of(p, "chosen").len() > 0))

#let list-years = (
  choices.filter(c => c.runners != none).map(c => c.year).dedup()
)
#let last-year = calc.max(..choices.map(c => c.year))
#let no-list = range(list-years.first(), last-year + 1).filter(y => (
  y not in list-years
))

#assert(
  people.keys().all(p => years-of(p, "runner-up").len() >= 2),
  message: "someone is no longer a runner-up in two years",
)
#assert(
  (people.len(), never.len(), also.len()) == (23, 15, 8),
  message: "the number of people in a group changed",
)
#assert(
  never
    == (
      "Gerald Ford",
      "Margaret Thatcher",
      "Paul Volcker",
      "Diana, Princess of Wales",
      "Oliver North",
      "Boris Yeltsin",
      "Alan Greenspan",
      "Hillary Clinton",
      "J. K. Rowling",
      "Hu Jintao",
      "Nancy Pelosi",
      "Catherine, Princess of Wales",
      "Robert Mueller",
      "Xi Jinping",
      "Jerome Powell",
    ),
  message: "the people who were never chosen changed",
)
#assert(
  also
    == (
      "Henry Kissinger",
      "John Paul II",
      "Ronald Reagan",
      "Mikhail Gorbachev",
      "Nelson Mandela",
      "Vladimir Putin",
      "Donald Trump",
      "Elon Musk",
    ),
  message: "the people who were also chosen changed",
)
#assert(
  (never + also).map(p => (p, years-of(p, "runner-up"))).to-dict()
    == (
      "Gerald Ford": (1974, 1975),
      "Margaret Thatcher": (1979, 1982, 1983),
      "Paul Volcker": (1979, 1982),
      "Diana, Princess of Wales": (1981, 1997),
      "Oliver North": (1986, 1987),
      "Boris Yeltsin": (1990, 1991),
      "Alan Greenspan": (1997, 1998),
      "Hillary Clinton": (1998, 2016),
      "J. K. Rowling": (2000, 2007),
      "Hu Jintao": (2006, 2007),
      "Nancy Pelosi": (2009, 2019),
      "Catherine, Princess of Wales": (2011, 2024),
      "Robert Mueller": (2017, 2018),
      "Xi Jinping": (2017, 2022, 2023),
      "Jerome Powell": (2023, 2024),
      "Henry Kissinger": (1974, 1975),
      "John Paul II": (1978, 1979, 1983),
      "Ronald Reagan": (1981, 1984, 1987),
      "Mikhail Gorbachev": (1985, 1986),
      "Nelson Mandela": (1985, 1986, 1990),
      "Vladimir Putin": (2014, 2023),
      "Donald Trump": (2015, 2017, 2018, 2019, 2020),
      "Elon Musk": (2022, 2024),
    ),
  message: "the runner-up years changed",
)
#assert(
  also.map(p => (p, years-of(p, "chosen"))).to-dict()
    == (
      "Henry Kissinger": (1972,),
      "John Paul II": (1994,),
      "Ronald Reagan": (1980, 1983),
      "Mikhail Gorbachev": (1987, 1989),
      "Nelson Mandela": (1993,),
      "Vladimir Putin": (2007,),
      "Donald Trump": (2016, 2024),
      "Elon Musk": (2021, 2025),
    ),
  message: "the years in which someone was chosen changed",
)
#assert(
  people
    .keys()
    .sorted(key: p => {
      let years = years-of(p, "runner-up")
      -calc.max(..years.windows(2).map(((a, b)) => b - a))
    })
    .first()
    == "Hillary Clinton",
  message: "the longest wait between two mentions changed",
)
#assert(
  ("The Peacemakers": "Nelson Mandela", "The Architects of AI": "Elon Musk")
    .pairs()
    .all(((group, person)) => {
      let choice = choices.find(c => c.name == group)
      choice != none and choice.notes.contains(person)
    }),
  message: "a group no longer names its member in the notes",
)
#assert(
  (list-years.first(), list-years.len(), no-list.len()) == (1974, 36, 17),
  message: "the years with a list of runners-up changed",
)

// Fonts: Libre Caslon Text, a serif like a news magazine, for the title; IBM Plex Sans for the rest.
#let serif = "Libre Caslon Text"
#let sans = "IBM Plex Sans"

// Palette: one red, after the border of the magazine cover.
// Contrast (WCAG): #c8102e is 5.6:1 on #fbfaf7 and #ef6a5e is 5.9:1 on #0d1626.
#let ink = theme-minimal().at("ink", default: black)
#let paper = theme-minimal().at("paper", default: white)
#let dark = ink.oklab().components().first() > 50%
#let muted = ink.transparentize(30%)
#let red = if dark { rgb("#ef6a5e") } else { rgb("#c8102e") }

// Raw Typst: the key sits in the subtitle, and a Gribouille guide cannot.
#let key(fill) = box(square(size: 5pt, stroke: 0.9pt + red, fill: fill))

// The two headings are empty rows of the discrete axis, which runs from the bottom up.
#let headings = (never: "heading never", also: "heading also")
#let rows = (headings.never, ..never, headings.also, ..also).rev()
#let row-label(row) = if row == headings.never {
  strong(text(fill: ink)[Never chosen])
} else if row == headings.also {
  strong(text(fill: red)[Also chosen])
} else {
  row
}
#let spans = (
  people
    .keys()
    .map(p => {
      let years = events.filter(e => e.person == p).map(e => e.year)
      (person: p, year: calc.min(..years), end: calc.max(..years))
    })
)

#plot(
  data: events,
  mapping: aes(x: "year", y: "person", fill: "kind"),
  layers: (
    geom-segment(
      data: spans,
      mapping: aes(x: "year", xend: "end", y: "person", yend: "person"),
      inherit-aes: false,
      colour: muted,
      stroke: 0.6pt,
    ),
    geom-point(shape: "square", colour: red, stroke: 0.9pt, size: 1.8pt),
  ),
  scales: scales(
    x: scale-continuous(
      limits: (1971, 2027),
      breaks: (1980, 1990, 2000, 2010, 2020),
    ),
    y: scale-discrete(limits: rows, labels: rows.map(row-label)),
    fill: scale-manual(values: (red, paper), limits: ("chosen", "runner-up")),
  ),
  labels: labels(
    title: "Who Keeps Missing Out on Time's Person of the Year?",
    subtitle: [
      Time magazine chooses the person who most influenced each year, for better or worse, and it often names the runners-up too.\
      These #people.len() people were runner-up in at least two years, and #never.len() of them were never chosen. #h(6pt) #key(none) runner-up #h(6pt) #key(red) chosen
    ],
    caption: [
      Time named no runners-up before #list-years.first(), nor in #no-list.len() of the years since. Nelson Mandela (1993) and Elon Musk (2025) were chosen as part of a group.\
      Source: Wikipedia, TidyTuesday 2026-12-15. Author: #link("https://mickael.canouil.fr")[Mickaël CANOUIL].
    ],
    x: none,
    y: none,
  ),
  guides: guides(default: none),
  theme: theme-minimal(
    plot-title: element-text(
      font: serif,
      size: 15pt,
      weight: "bold",
      colour: ink,
    ),
    plot-subtitle: element-text(font: sans, size: 7.5pt, colour: ink),
    plot-caption: element-text(font: sans, size: 5.5pt, colour: muted),
    axis-text: element-text(font: sans, size: 6.5pt, colour: muted),
    panel-grid-minor: element-blank(),
    panel-grid-major-y: element-blank(),
  ),
  width: auto,
  height: auto,
)
