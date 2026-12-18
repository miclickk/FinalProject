//
//  GarageStorage.swift
//  PitStop
//
//  Created by Гостевой on 17.12.2026.
//

import Foundation

final class GarageStorage {

    static let shared = GarageStorage()
    private init() {}

    private let defaults = UserDefaults.standard
    private let vehiclesKey = "pitstop_vehicles"
    private let activeIDKey = "pitstop_active_vehicle_id"

    // дефолтные машины чтобы при первом запуске гараж не был пустым
    private let defaultVehicles: [Vehicle] = [
        Vehicle(id: "nx300_2018", year: 2018, make: "Lexus", model: "NX 300", mileageKm: 84200, nextOilKm: 2800),
        Vehicle(id: "camry_2021", year: 2021, make: "Toyota", model: "Camry", mileageKm: 52000, nextOilKm: 4100)
    ]

    // userdefaults не хранит структуры напрямую, поэтому кодирую массив в data через json
    var vehicles: [Vehicle] {
        get {
            guard
                let data = defaults.data(forKey: vehiclesKey),
                let list = try? JSONDecoder().decode([Vehicle].self, from: data),
                !list.isEmpty
            else { return defaultVehicles }
            return list
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) {
                defaults.set(data, forKey: vehiclesKey)
            }
        }
    }

    var activeVehicle: Vehicle {
        let id = defaults.string(forKey: activeIDKey)
        return vehicles.first { $0.id == id } ?? vehicles[0]
    }

    func setActiveVehicle(_ vehicle: Vehicle) {
        defaults.set(vehicle.id, forKey: activeIDKey)
    }

    func addVehicle(_ vehicle: Vehicle) {
        var list = vehicles
        list.append(vehicle)
        vehicles = list
        setActiveVehicle(vehicle)
    }
}
