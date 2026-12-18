//
//  AIMechanicViewController.swift
//  PitStop
//
//  Created by Гостевой on 18.12.2026.
//

import UIKit

private struct ChatMessage {
    var text: String
    let isUser: Bool
}

final class AIMechanicViewController: UIViewController {

    // MARK: - IBOutlets

    @IBOutlet private weak var vehicleCardView: UIView!
    @IBOutlet private weak var vehicleLabel: UILabel!
    @IBOutlet private weak var statusDotView: UIView!
    @IBOutlet private weak var tableView: UITableView!
    @IBOutlet private weak var inputStackView: UIStackView!
    @IBOutlet private weak var inputTextField: UITextField!
    @IBOutlet private weak var sendButton: UIButton!
    @IBOutlet private weak var inputBottomConstraint: NSLayoutConstraint!

    private var messages: [ChatMessage] = []
    private var isSending = false
    private var defaultBottomOffset: CGFloat = 12

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        defaultBottomOffset = inputBottomConstraint.constant
        setupUI()
        setupTableView()
        setupKeyboardObservers()
        addWelcomeMessage()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // при возврате из гаража обновляю название активной машины
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        vehicleLabel.text = GarageStorage.shared.activeVehicle.fullTitle
    }

    // MARK: - Setup

    private func setupUI() {
        navigationItem.title = "AI Mechanic"
        navigationItem.largeTitleDisplayMode = .never
        view.backgroundColor = Theme.background

        // фиолетовые искры справа сверху для быстрых вопросов и очистки чата
        let quickMenu = UIBarButtonItem(
            image: UIImage(systemName: "sparkles"),
            style: .plain,
            target: self,
            action: #selector(sparklesTapped)
        )
        quickMenu.tintColor = .systemPurple
        navigationItem.rightBarButtonItem = quickMenu

        Theme.styleCard(vehicleCardView, radius: 14)
        vehicleLabel.textColor = Theme.textPrimary
        statusDotView.backgroundColor = .systemGreen
        statusDotView.layer.cornerRadius = 4

        inputTextField.delegate = self
        inputTextField.borderStyle = .none
        inputTextField.backgroundColor = Theme.card
        inputTextField.textColor = Theme.textPrimary
        inputTextField.tintColor = Theme.accent
        inputTextField.layer.cornerRadius = 14
        inputTextField.layer.borderWidth = 1
        inputTextField.layer.borderColor = Theme.border.cgColor
        inputTextField.returnKeyType = .send
        inputTextField.attributedPlaceholder = NSAttributedString(
            string: "Ask about oil, parts, TO...",
            attributes: [.foregroundColor: Theme.textSecondary]
        )
        let leftPad = UIView(frame: CGRect(x: 0, y: 0, width: 14, height: 1))
        inputTextField.leftView = leftPad
        inputTextField.leftViewMode = .always

        sendButton.backgroundColor = Theme.accent
        sendButton.tintColor = .white
        sendButton.layer.cornerRadius = 14

        // поднимаю панель ввода поверх таблицы на случай наложений
        view.bringSubviewToFront(inputStackView)
    }

    private func setupTableView() {
        tableView.backgroundColor = Theme.background
        tableView.separatorStyle = .none
        tableView.clipsToBounds = true
        tableView.keyboardDismissMode = .interactive
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 80
        tableView.dataSource = self
        tableView.delegate = self
    }

    // MARK: - Keyboard

    // двигаю нижний констрейнт из сториборда когда открывается клавиатура
    private func setupKeyboardObservers() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillShow(_:)),
            name: UIResponder.keyboardWillShowNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillHide(_:)),
            name: UIResponder.keyboardWillHideNotification,
            object: nil
        )
    }

    @objc private func keyboardWillShow(_ notification: Notification) {
        guard let frame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        let duration = (notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double) ?? 0.25

        let keyboardRect = view.convert(frame, from: nil)
        let overlap = max(0, view.safeAreaLayoutGuide.layoutFrame.maxY - keyboardRect.minY)
        inputBottomConstraint.constant = overlap + defaultBottomOffset

        UIView.animate(withDuration: duration) {
            self.view.layoutIfNeeded()
        }
        scrollToBottom()
    }

    @objc private func keyboardWillHide(_ notification: Notification) {
        let duration = (notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double) ?? 0.25
        inputBottomConstraint.constant = defaultBottomOffset

        UIView.animate(withDuration: duration) {
            self.view.layoutIfNeeded()
        }
    }

    // MARK: - Chat

    private func addWelcomeMessage() {
        let car = GarageStorage.shared.activeVehicle.fullTitle
        messages = [
            ChatMessage(
                text: "Hi! I'm your PitStop AI Mechanic for \(car). Ask me about oil, filters, battery, or maintenance intervals.",
                isUser: false
            )
        ]
        tableView.reloadData()
    }

    private func sendQuestion(_ rawText: String) {
        let text = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isSending else { return }

        isSending = true
        sendButton.isEnabled = false
        inputTextField.text = ""

        messages.append(ChatMessage(text: text, isUser: true))
        messages.append(ChatMessage(text: "Thinking...", isUser: false))
        let replyIndex = messages.count - 1

        tableView.reloadData()
        scrollToBottom()

        let vehicle = GarageStorage.shared.activeVehicle
        GeminiService.shared.askMechanic(question: text, vehicle: vehicle) { [weak self] result in
            guard let self = self else { return }
            self.isSending = false
            self.sendButton.isEnabled = true

            switch result {
            case .success(let answer):
                self.messages[replyIndex].text = answer
            case .failure(let error):
                self.messages[replyIndex].text = "Error: \(error.localizedDescription)"
            }

            self.tableView.reloadData()
            self.scrollToBottom()
        }
    }

    private func scrollToBottom() {
        guard !messages.isEmpty else { return }
        let lastIndex = IndexPath(row: messages.count - 1, section: 0)
        tableView.scrollToRow(at: lastIndex, at: .bottom, animated: true)
    }

    // MARK: - Actions

    @IBAction private func sendTapped(_ sender: UIButton) {
        sendQuestion(inputTextField.text ?? "")
    }

    @objc private func sparklesTapped() {
        view.endEditing(true)
        let sheet = UIAlertController(title: "Quick Questions", message: nil, preferredStyle: .actionSheet)

        let prompts = [
            "What motor oil should I buy and how many liters?",
            "When should I replace brake pads and filters?",
            "Recommended 12V battery spec for my car?"
        ]

        for prompt in prompts {
            sheet.addAction(UIAlertAction(title: prompt, style: .default) { [weak self] _ in
                self?.sendQuestion(prompt)
            })
        }

        sheet.addAction(UIAlertAction(title: "Clear Chat", style: .destructive) { [weak self] _ in
            self?.addWelcomeMessage()
        })
        sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(sheet, animated: true)
    }
}

// MARK: - UITextFieldDelegate

extension AIMechanicViewController: UITextFieldDelegate {

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        sendQuestion(textField.text ?? "")
        return true
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate

extension AIMechanicViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        messages.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let message = messages[indexPath.row]

        if message.isUser {
            guard let cell = tableView.dequeueReusableCell(
                withIdentifier: UserMessageCell.reuseID,
                for: indexPath
            ) as? UserMessageCell else { return UITableViewCell() }
            cell.configure(text: message.text)
            return cell
        } else {
            guard let cell = tableView.dequeueReusableCell(
                withIdentifier: AIMessageCell.reuseID,
                for: indexPath
            ) as? AIMessageCell else { return UITableViewCell() }
            cell.configure(text: message.text)
            return cell
        }
    }
}
