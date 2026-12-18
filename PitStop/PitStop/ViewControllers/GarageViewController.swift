//
//  GarageViewController.swift
//  PitStop
//
//  Created by Гостевой on 17.12.2026.
//

import UIKit
import CoreLocation

final class GarageViewController: UIViewController {

    // MARK: - IBOutlets

    @IBOutlet private weak var vehicleCardView: UIView!
    @IBOutlet private weak var vehicleTitleLabel: UILabel!
    @IBOutlet private weak var vehicleSubtitleLabel: UILabel!
    @IBOutlet private weak var changeVehicleButton: UIButton!
    @IBOutlet private weak var modeSegmentedControl: UISegmentedControl!
    @IBOutlet private weak var sectionTitleLabel: UILabel!
    @IBOutlet private weak var countLabel: UILabel!
    @IBOutlet private weak var tableView: UITableView!

    // спиннер и плашка ошибки
    @IBOutlet private weak var activityIndicator: UIActivityIndicatorView!
    @IBOutlet private weak var errorView: UIView!
    @IBOutlet private weak var errorMessageLabel: UILabel!
    @IBOutlet private weak var retryButton: UIButton!

    private var compatibleParts: [Consumable] = []
    private var nearbyPlaces: [Place] = []
    private let refreshControl = UIRefreshControl()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupTableView()
        updateVehicleHeader()
        loadCurrentModeData()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateVehicleHeader()
    }

    // MARK: - Setup

    private func setupUI() {
        title = "PitStop"
        view.backgroundColor = Theme.background
        navigationController?.navigationBar.prefersLargeTitles = true

        // кнопка плюсик в шапке для добавления новой машины в гараж
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .add,
            target: self,
            action: #selector(addVehicleTapped)
        )

        Theme.styleCard(vehicleCardView, radius: 16)
        vehicleTitleLabel.textColor = Theme.textPrimary
        vehicleSubtitleLabel.textColor = Theme.textSecondary

        changeVehicleButton.backgroundColor = Theme.accent.withAlphaComponent(0.18)
        changeVehicleButton.setTitleColor(Theme.accent, for: .normal)
        changeVehicleButton.layer.cornerRadius = 8

        modeSegmentedControl.backgroundColor = Theme.card
        modeSegmentedControl.selectedSegmentTintColor = Theme.cardLight
        modeSegmentedControl.setTitleTextAttributes([.foregroundColor: Theme.textSecondary], for: .normal)
        modeSegmentedControl.setTitleTextAttributes([.foregroundColor: Theme.textPrimary], for: .selected)

        sectionTitleLabel.textColor = Theme.textPrimary
        countLabel.textColor = Theme.textSecondary

        // настраиваю стиль плашки ошибки и сразу прячу ее до первой проблемы с сетью
        Theme.styleCard(errorView, radius: 16)
        errorView.isHidden = true
        errorMessageLabel.textColor = Theme.textSecondary
        retryButton.backgroundColor = Theme.accent
        retryButton.tintColor = .white
        retryButton.setTitleColor(.white, for: .normal)
        retryButton.layer.cornerRadius = 10

        activityIndicator.color = .white
        activityIndicator.hidesWhenStopped = true
    }

    private func setupTableView() {
        tableView.backgroundColor = Theme.background
        tableView.separatorStyle = .none
        tableView.rowHeight = 82
        tableView.dataSource = self
        tableView.delegate = self

        // свайп вниз перезагружает список с сервера
        refreshControl.tintColor = .white
        refreshControl.addTarget(self, action: #selector(pullToRefresh), for: .valueChanged)
        tableView.refreshControl = refreshControl
    }

    private func updateVehicleHeader() {
        let car = GarageStorage.shared.activeVehicle
        vehicleTitleLabel.text = car.fullTitle
        vehicleSubtitleLabel.text = car.mileageSubtitle
    }

    // MARK: - Data Loading

    // переключалка состояний экрана: загрузка, ошибка или нормальный список
    private func showLoading() {
        errorView.isHidden = true
        if !refreshControl.isRefreshing {
            tableView.isHidden = true
            activityIndicator.startAnimating()
        }
    }

    private func showContent() {
        activityIndicator.stopAnimating()
        refreshControl.endRefreshing()
        errorView.isHidden = true
        tableView.isHidden = false
        tableView.reloadData()
    }

    private func showError(_ message: String) {
        activityIndicator.stopAnimating()
        refreshControl.endRefreshing()
        tableView.isHidden = true
        errorMessageLabel.text = message
        errorView.isHidden = false
    }

    private func loadCurrentModeData(forceRefresh: Bool = false) {
        if modeSegmentedControl.selectedSegmentIndex == 0 {
            loadParts()
        } else {
            loadPlaces(forceRefresh: forceRefresh)
        }
    }

    private func loadParts() {
        sectionTitleLabel.text = "Compatible Parts"
        countLabel.text = ""
        showLoading()

        ConsumableService.shared.fetchConsumables { [weak self] result in
            guard let self = self else { return }

            switch result {
            case .success(let items):
                let carName = GarageStorage.shared.activeVehicle.shortName
                // оставляю только те расходники которые подходят к текущей машине
                self.compatibleParts = items.filter { $0.fits(vehicleShortName: carName) }
                self.countLabel.text = "\(self.compatibleParts.count) items"
                self.showContent()

            case .failure(let error):
                self.showError(error.localizedDescription)
            }
        }
    }

    private func loadPlaces(forceRefresh: Bool = false) {
        sectionTitleLabel.text = "Service & Car Wash"
        countLabel.text = ""
        showLoading()

        // при первом открытии в сессии всегда запрашиваю свежую геолокацию и список 2гис
        let shouldRefresh = forceRefresh || nearbyPlaces.isEmpty

        TwoGISService.shared.searchPlaces(query: "автомойка СТО", forceRefresh: shouldRefresh) { [weak self] result in
            guard let self = self else { return }

            switch result {
            case .success(let places):
                self.nearbyPlaces = places
                self.countLabel.text = "\(places.count) places"
                self.showContent()

            case .failure(let error):
                self.showError(error.localizedDescription)
            }
        }
    }

    // открываю общий экран деталей
    private func openDetail(with item: DetailItem) {
        guard let detailVC = storyboard?.instantiateViewController(
            withIdentifier: "DetailViewController"
        ) as? DetailViewController else { return }

        detailVC.item = item
        navigationController?.pushViewController(detailVC, animated: true)
    }

    // MARK: - Actions

    @IBAction private func modeChanged(_ sender: UISegmentedControl) {
        loadCurrentModeData()
    }

    @IBAction private func retryTapped(_ sender: UIButton) {
        loadCurrentModeData(forceRefresh: true)
    }

    @IBAction private func changeVehicleTapped(_ sender: UIButton) {
        let sheet = UIAlertController(title: "Your vehicles", message: "Choose active car", preferredStyle: .actionSheet)
        let active = GarageStorage.shared.activeVehicle

        for vehicle in GarageStorage.shared.vehicles {
            let mark = vehicle == active ? "✓ " : ""
            sheet.addAction(UIAlertAction(title: "\(mark)\(vehicle.fullTitle)", style: .default) { [weak self] _ in
                GarageStorage.shared.setActiveVehicle(vehicle)
                self?.updateVehicleHeader()
                self?.loadCurrentModeData()
            })
        }

        sheet.addAction(UIAlertAction(title: "+ Add a vehicle", style: .default) { [weak self] _ in
            self?.addVehicleTapped()
        })
        sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(sheet, animated: true)
    }

    @objc private func addVehicleTapped() {
        guard let addVC = storyboard?.instantiateViewController(
            withIdentifier: "AddVehicleViewController"
        ) as? AddVehicleViewController else { return }

        addVC.delegate = self
        present(addVC, animated: true)
    }

    @objc private func pullToRefresh() {
        loadCurrentModeData(forceRefresh: true)
    }
}

// MARK: - AddVehicleDelegate

extension GarageViewController: AddVehicleDelegate {

    func didAddVehicle(_ vehicle: Vehicle) {
        GarageStorage.shared.addVehicle(vehicle)
        updateVehicleHeader()
        loadCurrentModeData()
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate

extension GarageViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        modeSegmentedControl.selectedSegmentIndex == 0 ? compatibleParts.count : nearbyPlaces.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: PitStopCardCell.reuseID,
            for: indexPath
        ) as? PitStopCardCell else {
            return UITableViewCell()
        }

        if modeSegmentedControl.selectedSegmentIndex == 0 {
            let item = compatibleParts[indexPath.row]
            cell.configure(with: item, activeVehicleShortName: GarageStorage.shared.activeVehicle.shortName)
        } else {
            let place = nearbyPlaces[indexPath.row]
            cell.configure(with: place, userLocation: TwoGISService.shared.lastUserLocation)
        }
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)

        if modeSegmentedControl.selectedSegmentIndex == 0 {
            let item = compatibleParts[indexPath.row]
            openDetail(with: .part(item))
        } else {
            let place = nearbyPlaces[indexPath.row]
            openDetail(with: .place(place, userLocation: TwoGISService.shared.lastUserLocation))
        }
    }

    func tableView(
        _ tableView: UITableView,
        trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath
    ) -> UISwipeActionsConfiguration? {
        guard modeSegmentedControl.selectedSegmentIndex == 1 else { return nil }
        let place = nearbyPlaces[indexPath.row]

        let openAction = UIContextualAction(style: .normal, title: "2GIS") { _, _, done in
            if let url = place.twoGISURL {
                UIApplication.shared.open(url)
            }
            done(true)
        }
        openAction.backgroundColor = .systemGreen
        openAction.image = UIImage(systemName: "map.fill")

        return UISwipeActionsConfiguration(actions: [openAction])
    }
}
