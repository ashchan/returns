# Portfolio Returns <img src="Shared/Assets.xcassets/AppIcon.appiconset/icon_256x256.png" style="width: 40px;" align="left">

Portfolio Returns is a financial app for macOS that helps you track your multiple investment or portfolios in one place.

It's inspired by [return spreadsheet](https://www.bogleheads.org/forum/viewtopic.php?f=10&t=150025) built by [Bogleheads forum](https://www.bogleheads.org/forum/index.php) member longinvest.
To learn more about how it computes returns, see Bogleheads wiki page [Calculating personal returns](https://www.bogleheads.org/wiki/Calculating_personal_returns).

![screenshot](returns.png)

## Features

* Track your multiple investment or portfolios in one place.
* Compute **investor return** (money-weighted return, internal rate of return).
* Compute **portfolio return** (time-weighted return, comparable return).
* Show portfolio returns for 1 month, 3 months, 6 months, year-to-date (YTD) and 1 year.
* Show portfolio returns for 3 years and up to 50 years.
* Calculate and show **growth of $10,000** chart.
* Import and export portfolios as JSON.

## Download

[![download on the Mac App Store](badge-download-on-the-mac-app-store.svg)](https://apps.apple.com/app/id1593819081)

Requires macOS 13 Ventura or later.

## Usage

1. Create a portfolio.
1. Add one or more accounts.
1. At the close of the last day of each month, add **total contributions**, **total withdrawals** and **account balance** to each account.
1. Sleep well. Do not watch your portfolio. Let it perform.


### Cryptocurrencies

Open **Settings → Cryptocurrencies** to add a currency or edit its name, symbol, and display precision (0–30 decimal places). You can also use the **…** menu next to Currency when configuring a portfolio.

Each code is unique and stays fixed after saving. Changes apply to every portfolio using that code. Changing the display precision leaves stored amounts intact. JSON exports include the cryptocurrency definitions used by the exported portfolios.

## System Requirements

Portfolio Returns is developed and built with SwiftUI.
To use this app, be sure your Mac is running macOS 13 Ventura or later.

## License

Portfolio Returns is available under the MIT license. See the [LICENSE](LICENSE) file for more info.

