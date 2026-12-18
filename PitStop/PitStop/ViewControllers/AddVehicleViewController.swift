//
//  AddVehicleViewController.swift
//  PitStop
//
//  Created by Гостевой on 18.12.2026.
//

import UIKit

// протокол делегата для передачи новой машины обратно в GarageViewController
protocol AddVehicleDelegate: AnyObject {
    func didAddVehicle(_ vehicle: Vehicle)
}

final class AddVehicleViewController: UIViewController {

    // weak чтобы не было утечки памяти
    weak var delegate: AddVehicleDelegate?

    // MARK: - IBOutlets

    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var formCardView: UIView!
    @IBOutlet private weak var yearTextField: UITextField!
    @IBOutlet private weak var makeTextField: UITextField!
    @IBOutlet private weak var modelTextField: UITextField!
    @IBOutlet private weak var mileageTextField: UITextField!
    @IBOutlet private weak var cancelButton: UIButton!
    @IBOutlet private weak var saveButton: UIButton!

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupKeyboardDismiss()
    }

    // MARK: - Setup

    private func setupUI() {
        view.backgroundColor = Theme.background
        titleLabel.textColor = Theme.textPrimary

        Theme.styleCard(formCardView, radius: 16)

        styleTextField(yearTextField, placeholder: "Year (e.g. 2020)", keyboard: .numberPad)
        styleTextField(makeTextField, placeholder: "Make (e.g. Toyota)", keyboard: .default)
        styleTextField(modelTextField, placeholder: "Model (e.g. Camry)", keyboard: .default)
        styleTextField(mileageTextField, placeholder: "Mileage in km (e.g. 60000)", keyboard: .numberPad)

        makeTextField.autocapitalizationType = .words
        modelTextField.autocapitalizationType = .words

        cancelButton.setTitle("Cancel", for: .normal)
        cancelButton.backgroundColor = Theme.cardLight
        cancelButton.setTitleColor(Theme.textPrimary, for: .normal)
        cancelButton.layer.cornerRadius = 12
        cancelButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .semibold)

        saveButton.setTitle("Save Vehicle", for: .normal)
        saveButton.backgroundColor = Theme.accent
        saveButton.setTitleColor(.white, for: .normal)
        saveButton.layer.cornerRadius = 12
        saveButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .semibold)
    }

    private func styleTextField(_ field: UITextField, placeholder: String, keyboard: UIKeyboardType) {
        field.backgroundColor = Theme.cardLight
        field.textColor = Theme.textPrimary
        field.borderStyle = .none
        field.layer.cornerRadius = 10
        field.keyboardType = keyboard
        field.attributedPlaceholder = NSAttributedString(
            string: placeholder,
            attributes: [.foregroundColor: Theme.textSecondary]
        )

        // небольшой отступ слева чтобы текст не прилипал к краю поля
        let paddingView = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 1))
        field.leftView = paddingView
        field.leftViewMode = .always
    }

    private func setupKeyboardDismiss() {
        let tap = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        view.addGestureRecognizer(tap)
    }

    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }

    private func showValidationAlert(_ message: String) {
        let alert = UIAlertController(title: "Check fields", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    // MARK: - Actions

    @IBAction private func cancelTapped(_ sender: UIButton) {
        dismiss(animated: true)
    }

    @IBAction private func saveTapped(_ sender: UIButton) {
        let make = makeTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let model = modelTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let yearText = yearTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let mileageText = mileageTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        guard !make.isEmpty, !model.isEmpty else {
            showValidationAlert("Please enter make and model of your car.")
            return
        }

        guard let year = Int(yearText), (1950...2027).contains(year) else {
            showValidationAlert("Please enter a valid year (e.g. 2018).")
            return
        }

        let mileage = Int(mileageText) ?? 0

        let newCar = Vehicle(
            id: UUID().uuidString,
            year: year,
            make: make,
            model: model,
            mileageKm: mileage,
            nextOilKm: 5000
        )

        // передаю созданную машину делегату и закрываю модалку
        delegate?.didAddVehicle(newCar)
        dismiss(animated: true)
    }
}
