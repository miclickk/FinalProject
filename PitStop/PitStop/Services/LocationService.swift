//
//  LocationService.swift
//  PitStop
//
//  Created by Гостевой on 18.12.2026.
//

import Foundation
import CoreLocation

final class LocationService: NSObject, CLLocationManagerDelegate {

    static let shared = LocationService()

    // запасные координаты (центр алматы) если нет доступа или gps не ответил
    static let fallbackCoordinate = CLLocationCoordinate2D(latitude: 43.2389, longitude: 76.9286)

    private let manager = CLLocationManager()
    private var completions: [(CLLocationCoordinate2D) -> Void] = []
    private var timeoutWorkItem: DispatchWorkItem?

    override private init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    func getCurrentCoordinate(completion: @escaping (CLLocationCoordinate2D) -> Void) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }

            self.completions.append(completion)
            // если запрос уже идет, просто жду его результат
            guard self.completions.count == 1 else { return }

            let hasUsageDescription =
                Bundle.main.object(forInfoDictionaryKey: "NSLocationWhenInUseUsageDescription") != nil ||
                Bundle.main.object(forInfoDictionaryKey: "NSLocationAlwaysAndWhenInUseUsageDescription") != nil

            guard hasUsageDescription else {
                print("Location: missing usage description in Info.plist, using fallback")
                self.finish(with: Self.fallbackCoordinate)
                return
            }

            let status = self.manager.authorizationStatus
            print("Location: authorizationStatus =", status.rawValue)

            switch status {
            case .notDetermined:
                self.startTimeout(seconds: 12)
                self.manager.requestWhenInUseAuthorization()

            case .authorizedWhenInUse, .authorizedAlways:
                self.requestSingleLocation()

            case .denied, .restricted:
                print("Location: access denied, using fallback")
                self.finish(with: Self.fallbackCoordinate)

            @unknown default:
                self.finish(with: Self.fallbackCoordinate)
            }
        }
    }

    private func requestSingleLocation() {
        // если уже есть свежие координаты (младше 2 минут), отдаю сразу без ожидания gps
        if let last = manager.location, abs(last.timestamp.timeIntervalSinceNow) < 120 {
            print("Location: cached coordinate \(last.coordinate.latitude), \(last.coordinate.longitude)")
            finish(with: last.coordinate)
            return
        }

        startTimeout(seconds: 5)
        manager.requestLocation()
    }

    private func startTimeout(seconds: TimeInterval) {
        timeoutWorkItem?.cancel()
        let workItem = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            let coord = self.manager.location?.coordinate ?? Self.fallbackCoordinate
            print("Location: timeout, using \(coord.latitude), \(coord.longitude)")
            self.finish(with: coord)
        }
        timeoutWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: workItem)
    }

    private func finish(with coordinate: CLLocationCoordinate2D) {
        timeoutWorkItem?.cancel()
        timeoutWorkItem = nil

        let callbacks = completions
        completions.removeAll()
        callbacks.forEach { $0(coordinate) }
    }

    // MARK: - CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self, !self.completions.isEmpty else { return }

            switch manager.authorizationStatus {
            case .authorizedWhenInUse, .authorizedAlways:
                self.requestSingleLocation()
            case .denied, .restricted:
                print("Location: user denied access, using fallback")
                self.finish(with: Self.fallbackCoordinate)
            case .notDetermined:
                break
            @unknown default:
                self.finish(with: Self.fallbackCoordinate)
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let coordinate = locations.last?.coordinate else { return }
        DispatchQueue.main.async { [weak self] in
            print("Location: got coordinate \(coordinate.latitude), \(coordinate.longitude)")
            self?.finish(with: coordinate)
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            print("Location error:", error.localizedDescription)
            let coord = self.manager.location?.coordinate ?? Self.fallbackCoordinate
            self.finish(with: coord)
        }
    }
}
