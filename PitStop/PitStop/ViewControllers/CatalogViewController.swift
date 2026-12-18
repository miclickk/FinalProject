//
//  CatalogViewController.swift
//  PitStop
//
//  Created by Гостевой on 18.12.2026.
//

import UIKit

final class CatalogViewController: UIViewController {

    // MARK: - IBOutlets

    @IBOutlet private weak var searchBar: UISearchBar!
    @IBOutlet private weak var allButton: UIButton!
    @IBOutlet private weak var oilButton: UIButton!
    @IBOutlet private weak var filtersButton: UIButton!
    @IBOutlet private weak var batteriesButton: UIButton!
    @IBOutlet private weak var brakesButton: UIButton!
    @IBOutlet private weak var countLabel: UILabel!
    @IBOutlet private weak var tableView: UITableView!

    // спиннер и плашка ошибки как в гараже
    @IBOutlet private weak var activityIndicator: UIActivityIndicatorView!
    @IBOutlet private weak var errorView: UIView!
    @IBOutlet private weak var errorMessageLabel: UILabel!
    @IBOutlet private weak var retryButton: UIButton!

    private var allItems: [Consumable] = []
    private var filteredItems: [Consumable] = []
    private var selectedCategory = "All"
    private var onlyFitsMyCar = false
    private let refreshControl = UIRefreshControl()

    // связываю каждую кнопку с ее категорией чтобы не зависеть от опечаток в сториборде
    private var pillItems: [(button: UIButton, category: String)] {
        [
            (allButton, "All"),
            (oilButton, "Motor Oil"),
            (filtersButton, "Filters"),
            (batteriesButton, "Batteries"),
            (brakesButton, "Brakes")
        ]
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupTableView()
        updateCategoryPills()
        loadCatalog()
    }

    // при возврате из гаража пересчитываю бейджи совместимости под выбранную машину
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        guard !allItems.isEmpty else { return }
        applyFilters()
    }

    // MARK: - Setup

    private func setupUI() {
        navigationItem.title = "Catalog"
        view.backgroundColor = Theme.background
        navigationController?.navigationBar.prefersLargeTitles = true

        // синяя иконка фильтров справа сверху как на макете
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "slider.horizontal.3"),
            style: .plain,
            target: self,
            action: #selector(filterButtonTapped)
        )

        searchBar.delegate = self
        searchBar.searchBarStyle = .minimal
        searchBar.barStyle = .black
        searchBar.searchTextField.textColor = Theme.textPrimary
        searchBar.searchTextField.backgroundColor = Theme.card
        searchBar.searchTextField.attributedPlaceholder = NSAttributedString(
            string: "Search consumables",
            attributes: [.foregroundColor: Theme.textSecondary]
        )

        // задаю круглую форму и шрифт всем 5 чипсам категорий
        for item in pillItems {
            item.button.setTitle(item.category, for: .normal)
            item.button.titleLabel?.font = .systemFont(ofSize: 12, weight: .medium)
            item.button.layer.cornerRadius = 17
            item.button.layer.borderWidth = 1
            item.button.clipsToBounds = true
        }

        countLabel.textColor = Theme.textSecondary

        Theme.styleCard(errorView, radius: 16)
        errorView.isHidden = true
        errorMessageLabel.textColor = Theme.textSecondary
        retryButton.backgroundColor = Theme.accent
        retryButton.setTitleColor(.white, for: .normal)
        retryButton.layer.cornerRadius = 10

        activityIndicator.color = .white
        activityIndicator.hidesWhenStopped = true
    }

    private func setupTableView() {
        tableView.backgroundColor = Theme.background
        tableView.separatorStyle = .none
        tableView.rowHeight = 82
        tableView.keyboardDismissMode = .onDrag
        tableView.dataSource = self
        tableView.delegate = self

        refreshControl.tintColor = .white
        refreshControl.addTarget(self, action: #selector(pullToRefresh), for: .valueChanged)
        tableView.refreshControl = refreshControl
    }

    // MARK: - Data Loading & Filtering

    // подсвечиваю выбранный чипс синим, остальные оставляю темными
    private func updateCategoryPills() {
        for item in pillItems {
            let isSelected = item.category == selectedCategory
            if isSelected {
                item.button.backgroundColor = Theme.accent.withAlphaComponent(0.25)
                item.button.layer.borderColor = Theme.accent.cgColor
                item.button.setTitleColor(.white, for: .normal)
            } else {
                item.button.backgroundColor = Theme.card
                item.button.layer.borderColor = Theme.border.cgColor
                item.button.setTitleColor(Theme.textSecondary, for: .normal)
            }
        }
    }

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

    private func loadCatalog() {
        showLoading()

        ConsumableService.shared.fetchConsumables { [weak self] result in
            guard let self = self else { return }

            switch result {
            case .success(let items):
                self.allItems = items
                self.applyFilters()
                self.showContent()

            case .failure(let error):
                self.showError(error.localizedDescription)
            }
        }
    }

    private func applyFilters() {
        let query = searchBar.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let carName = GarageStorage.shared.activeVehicle.shortName

        filteredItems = allItems.filter { item in
            let matchesCategory = selectedCategory == "All" || item.category == selectedCategory
            let matchesCar = !onlyFitsMyCar || item.fits(vehicleShortName: carName)
            let matchesSearch = query.isEmpty
                || item.name.localizedCaseInsensitiveContains(query)
                || item.brand.localizedCaseInsensitiveContains(query)
                || item.oemNumber.localizedCaseInsensitiveContains(query)

            return matchesCategory && matchesCar && matchesSearch
        }

        countLabel.text = "\(filteredItems.count) items"
        tableView.reloadData()
    }

    // MARK: - Actions

    // один общий экшен для всех 5 чипсов категорий
    @IBAction private func categoryPillTapped(_ sender: UIButton) {
        guard let matched = pillItems.first(where: { $0.button === sender }) else { return }
        selectedCategory = matched.category
        updateCategoryPills()
        applyFilters()
    }

    // кнопка фильтра в шапке переключает показ только совместимых с моей машиной деталей
    @objc private func filterButtonTapped() {
        searchBar.resignFirstResponder()
        let carName = GarageStorage.shared.activeVehicle.shortName
        let sheet = UIAlertController(title: "Filter", message: nil, preferredStyle: .actionSheet)

        let allPrefix = onlyFitsMyCar ? "" : "✓ "
        let carPrefix = onlyFitsMyCar ? "✓ " : ""

        sheet.addAction(UIAlertAction(title: "\(allPrefix)Show All Consumables", style: .default) { [weak self] _ in
            self?.onlyFitsMyCar = false
            self?.applyFilters()
        })
        sheet.addAction(UIAlertAction(title: "\(carPrefix)Only Fits \(carName)", style: .default) { [weak self] _ in
            self?.onlyFitsMyCar = true
            self?.applyFilters()
        })
        sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(sheet, animated: true)
    }

    @IBAction private func retryTapped(_ sender: UIButton) {
        loadCatalog()
    }

    @objc private func pullToRefresh() {
        loadCatalog()
    }
}

// MARK: - UISearchBarDelegate

extension CatalogViewController: UISearchBarDelegate {

    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        applyFilters()
    }

    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate

extension CatalogViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        filteredItems.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: PitStopCardCell.reuseID,
            for: indexPath
        ) as? PitStopCardCell else {
            return UITableViewCell()
        }

        let item = filteredItems[indexPath.row]
        cell.configure(with: item, activeVehicleShortName: GarageStorage.shared.activeVehicle.shortName)
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        searchBar.resignFirstResponder()

        let item = filteredItems[indexPath.row]
        guard let detailVC = storyboard?.instantiateViewController(
            withIdentifier: "DetailViewController"
        ) as? DetailViewController else { return }

        detailVC.item = .part(item)
        navigationController?.pushViewController(detailVC, animated: true)
    }
}
