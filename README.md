# PitStop

PitStop is an iOS app (UIKit) for car owners in Almaty to keep track of their cars, browse compatible consumables, find nearby car washes and repair shops, and ask an AI mechanic for maintenance advice.

Author: Askar Kulakhmetov (`@miclickk`)

## Features

- **Garage:** switch between your cars, see mileage and oil change info, view compatible parts or nearby car washes and STOs, and open places in 2GIS via swipe or detail screen.
- **Add Vehicle:** modal screen with basic validation that passes the new car back to the Garage screen via `AddVehicleDelegate`.
- **Catalog:** search consumables by name, brand, or OEM number, filter by category (`All`, `Motor Oil`, `Filters`, `Batteries`, `Brakes`), or show only parts that fit the selected car.
- **Detail Screen:** shows either a part (specs, fit badge, link to search on Kaspi.kz) or a 2GIS place (static map preview, open/closed status, distance, links to 2GIS and Apple Maps).
- **AI Mechanic:** chat using Google Gemini that automatically includes your active car's year, make, model, and mileage in the prompt, plus a menu with quick questions.
- **Saved data:** cars and the active vehicle are stored locally in `UserDefaults` with `Codable`.

## APIs Used

1. **2GIS Places API** - loads nearby repair shops (`автосервис`) and car washes (`автомойка`) sorted by distance using `CoreLocation`, with ratings and working hours.
   - Docs: [2GIS Places API](https://docs.2gis.com/en/api/search/places/overview)
2. **2GIS Static Maps API** - loads static map images with a pin on the Place Detail screen.
   - Docs: [2GIS Static Maps API](https://docs.2gis.com/en/api/map/static/overview)
3. **Google Gemini API (`gemini-flash-lite-latest`)** - generates answers in the AI Mechanic chat.
   - Docs: [Google Gemini API](https://ai.google.dev/gemini-api/docs)
4. **Consumables JSON** - custom JSON catalog hosted in this repo with part specs, prices, images, and compatible models.
   - Endpoint: [`api/consumables.json`](https://raw.githubusercontent.com/miclickk/FinalProject/main/api/consumables.json)

## Swift Package Manager

- **[Kingfisher](https://github.com/onevcat/Kingfisher)** - used to load and cache remote images (part photos and 2GIS static maps) asynchronously, show fallback placeholders, and cancel requests in `prepareForReuse()` so old images don't appear in reused cells while scrolling.

## Screenshots

| Garage (Parts) | Garage (2GIS Places) | Catalog & Filters |
| :---: | :---: | :---: |
| ![Garage Parts](api/images/garage_parts.PNG) | ![Garage Places](api/images/garage_places.PNG) | ![Catalog](api/images/catalog.PNG) |

| Part Detail | Place Detail | Add Vehicle Modal |
| :---: | :---: | :---: |
| ![Part Detail](api/images/detail_part.PNG) | ![Place Detail](api/images/detail_place.PNG) | ![Add Vehicle](api/images/add_vehicle.PNG) |

| AI Mechanic | Loading State | Error State |
| :---: | :---: | :---: |
| ![AI Mechanic](api/images/ai_mechanic.PNG) | ![Loading State](api/images/loading_state.PNG) | ![Error State](api/images/error_state.PNG) |

## Project Structure

- `Models/` - `Codable` structs (`Vehicle`, `Consumable`, `Place`), `CodingKeys`, and `PitStopItem` protocol.
- `Services/` - networking, location, and storage (`ConsumableService`, `TwoGISService`, `GeminiService`, `LocationService`, `GarageStorage`, `SecretsManager`).
- `ViewControllers/` - UIKit screens (`GarageViewController`, `CatalogViewController`, `DetailViewController`, `AIMechanicViewController`, `AddVehicleViewController`) with Auto Layout in Storyboard.
- `Views/` - custom table cells (`PitStopCardCell`, `UserMessageCell`, `AIMessageCell`) and `Theme.swift`.

## How to Run

1. Clone the repo and open `PitStop/PitStop.xcodeproj` in Xcode.
2. Wait for SPM to resolve **Kingfisher** (from `Package.resolved`).
3. Create `Secrets.plist` inside `PitStop/PitStop/` (ignored by Git) and add two `String` keys:
   - `TWOGIS_API_KEY` - 2GIS API key
   - `GEMINI_API_KEY` - Gemini API key
4. Run (`Cmd + R`) on a simulator or iPhone.
