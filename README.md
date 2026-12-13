# <img src="docs/icon.svg" alt="Blossom Calendar icon" width="40" align="right"> Blossom Calendar

A sweet calendar for [TRMNL](https://trmnl.com) e-paper displays: today's date in a wreath of seasonal flowers, the weekday in a round script, and your next appointments with a heart in front of each one.

![Full layout](docs/full.png)

| Portrait | TRMNL X | Half (vertical) |
|---|---|---|
| ![Portrait](docs/portrait.png) | ![TRMNL X](docs/trmnl-x.png) | ![Half vertical](docs/half_vertical.png) |

| Half (horizontal) | Quadrant |
|---|---|
| ![Half horizontal](docs/half_horizontal.png) | ![Quadrant](docs/quadrant.png) |

## Seasons and holidays

![The four motifs: spring, summer, autumn, winter](docs/seasons.png)

The motif follows the season (turned around south of the equator), or you pick one. On holidays it changes: Advent and Christmas, New Year, Valentine's Day, Easter, Mother's Day, Halloween, and your birthday if you set it.

![Advent, New Year, Valentine's Day, Easter, Mother's Day, Halloween, birthday](docs/holidays.png)

## Features

- Agenda for the next 3, 7 or 14 days, with all-day and multi-day events
- The month at a glance, busy days underlined
- Up to three calendars from TRMNL's calendar plugins (Google, Outlook, Apple, CalDAV or any iCal link)
- German or English, 24-hour or 12-hour times
- All four layouts, portrait, TRMNL X and dark mode

## Setup

1. In TRMNL, add a calendar plugin (Google Calendar, Outlook, Apple Calendar or CalDAV) and connect your calendar.
2. In that plugin, choose a week layout: it only shares the days its layout shows.
3. Keep it in your playlist so it stays up to date. Hide it there if it shouldn't show on its own.
4. Install Blossom Calendar and pick that plugin under *Calendar*.

Without a calendar it shows example events.

## Development

Uses [trmnlp](https://github.com/usetrmnl/trmnlp) through Docker:

```sh
bin/trmnlp serve   # live preview at http://localhost:4567
bin/trmnlp test
```

The recipe uses TRMNL's [Plugin Merge](https://help.trmnl.com/en/articles/12306729-using-data-mode-to-redesign-a-native-plugin): TRMNL fetches the calendar, and [`src/shared.liquid`](src/shared.liquid) lays out the events and draws the wreath, vine and hearts as inline SVG.

## License

[MIT](LICENSE)
