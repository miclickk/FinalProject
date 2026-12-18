# PitStop

**PitStop** is a native UIKit iOS app for car owners in Almaty to manage their garage, browse compatible consumables, find nearby car washes and service stations, and consult an AI Mechanic.

- **Author:** Askar Kulakhmetov (`@miclickk`)
- **Platform:** iOS (Swift, UIKit, Storyboard)

---

## Features

- **Garage:** Switch between vehicles, view mileage and oil-change reminders, toggle between compatible consumables and nearby STO / car washes, and open locations directly in 2GIS via swipe action or detail view.
- **Add Vehicle (Modal + Delegate):** Add a new car with field validation and pass it back to the Garage screen using a custom `AddVehicleDelegate` protocol.
- **Consumables Catalog:** Search by name, brand, or OEM number, filter by category pills (`All`, `Motor Oil`, `Filters`, `Batteries`, `Brakes`), and filter by compatibility with the active vehicle.
- **Detail Screen:** Unified detail view for both consumables (specs, compatibility badge, Kaspi.kz search link) and 2GIS places (static map preview, live open/closed status, distance, 2GIS & Apple Maps routing).
- **AI Mechanic:** Context-aware chat powered by Google Gemini that automatically receives the active vehicle's make, model, year, and mileage, plus quick-prompt presets.
- **Local Persistence:** Active car and garage list are saved in `UserDefaults` using `Codable`.

---

## APIs Used

1. **2GIS Places API** - fetches nearby service stations (`автосервис`) and car washes (`автомойка`) sorted by distance from the user's current `CoreLocation` coordinates, including ratings, rubrics, and daily schedules.
   - Documentation: [2GIS Places API Overview](https://docs.2gis.com/en/api/search/places/overview)
2. **2GIS Static Maps API** - generates static map previews with location pins on the Place Detail screen.
   - Documentation: [2GIS Static Maps API Overview](https://docs.2gis.com/en/api/map/static/overview)
3. **Google Gemini API (`gemini-flash-lite-latest`)** - powers the AI Mechanic assistant for vehicle-specific maintenance answers.
   - Documentation: [Google Gemini API Docs](https://ai.google.dev/gemini-api/docs)
4. **PitStop Consumables JSON** - static REST JSON catalog hosted on GitHub with specs, pricing, stock status, images, and vehicle compatibility lists.
   - Endpoint: [`api/consumables.json`](https://raw.githubusercontent.com/miclickk/FinalProject/main/api/consumables.json)

---

## Swift Package Manager Dependencies

- **[Kingfisher](https://github.com/onevcat/Kingfisher)** - chosen for asynchronous remote image loading (product photos and 2GIS static maps), built-in memory/disk caching, placeholder fallbacks, and clean download cancellation in `UITableViewCell.prepareForReuse()` to prevent wrong images from flashing during fast scrolling.

---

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

---

## Architecture & Project Structure

- `Models/` - `Codable` structs (`Vehicle`, `Consumable`, `Place`) with `CodingKeys` and shared `PitStopItem` protocol.
- `Services/` - Isolated networking, geolocation, and storage layer (`ConsumableService`, `TwoGISService`, `GeminiService`, `LocationService`, `GarageStorage`, `SecretsManager`).
- `ViewControllers/` - Thin UIKit view controllers (`GarageViewController`, `CatalogViewController`, `DetailViewController`, `AIMechanicViewController`, `AddVehicleViewController`) with Storyboard-only Auto Layout.
- `Views/` - Custom reusable cells (`PitStopCardCell`, `UserMessageCell`, `AIMessageCell`) and centralized `Theme.swift`.

---

## How to Run

1. Clone the repository and open `PitStop/PitStop.xcodeproj` in Xcode.
2. Wait for Swift Package Manager to resolve **Kingfisher** (pinned in `Package.resolved`).
3. Create a `Secrets.plist` file inside `PitStop/PitStop/` (ignored by Git) with two `String` keys:
   - `TWOGIS_API_KEY` - your 2GIS API key
   - `GEMINI_API_KEY` - your Google AI Studio Gemini API key
4. Build and run (`Cmd + R`) on an iPhone simulator or physical device.
