//
// SPDX-FileCopyrightText: 2025 Nextcloud GmbH and Nextcloud contributors
// SPDX-License-Identifier: GPL-3.0-or-later
//

import Foundation
import NextcloudKit

@objc protocol LoginViewControllerDelegate: AnyObject {
    func loginViewControllerDidFinish()
}

@objcMembers
class LoginViewController: UIViewController, UITextFieldDelegate, UIGestureRecognizerDelegate, NCCertificateDelegate, DetailedOptionsSelectorTableViewControllerDelegate, AuthenticationViewControllerDelegate, QRScannerViewControllerDelegate {

    weak var delegate: LoginViewControllerDelegate?

    var authenticationViewController: AuthenticationViewController?
    var importedNextcloudFilesAccounts: [NKShareAccounts.DataAccounts] = []
    private var isCheckingServer = false
    private var capabilitiesRequest: URLSessionDataTask?

    @IBOutlet weak var appLogoImageView: UIImageView!
    @IBOutlet weak var appNameLabel: UILabel!
    @IBOutlet weak var serverTextField: UITextField!
    @IBOutlet weak var activityIndicatorView: UIActivityIndicatorView!
    @IBOutlet weak var serverLabel: UILabel!
    @IBOutlet weak var loginButton: UIButton!
    @IBOutlet weak var importAccountButton: UIButton!
    @IBOutlet weak var qrCodeButton: UIButton!
    @IBOutlet weak var cancelButton: UIButton!

    @IBAction func loginButtonPressed(_ sender: Any) {
        startLoginProcess()
    }
    @IBAction func importAccountButtonPressed(_ sender: Any) {
        presentImportedAccountsSelector()
    }
    @IBAction func qrCodeButtonPressed(_ sender: Any) {
        let qrScannerViewController = QRScannerViewController()
        qrScannerViewController.delegate = self
        present(qrScannerViewController, animated: true)
    }
    @IBAction func cancelButtonPressed(_ sender: Any) {
        capabilitiesRequest?.cancel()
        dismiss(animated: true)
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = NCAppBranding.backgroundColor()
        appLogoImageView.image = UIImage(named: "launchscreen")
        appLogoImageView.layer.cornerRadius = 20
        appLogoImageView.clipsToBounds = true
        appNameLabel.text = talkAppName
        appNameLabel.font = UIFontMetrics(forTextStyle: .largeTitle).scaledFont(for: .systemFont(ofSize: 30, weight: .bold))
        appNameLabel.adjustsFontForContentSizeCategory = true
        appNameLabel.textColor = .label

        // Server TextField
        serverTextField.delegate = self
        var locksServerAddress = forceDomain.boolValue || isBrandedApp.boolValue
#if DEBUG
        if TestEnvironment.isEnabled {
            locksServerAddress = false
        }
#endif
        if locksServerAddress {
            serverTextField.text = domain
            serverTextField.isUserInteractionEnabled = false
        }
        serverTextField.textColor = .label
        serverTextField.borderStyle = .none
        serverTextField.tintColor = NCAppBranding.elementColor()
        serverTextField.backgroundColor = NCAppBranding.surfaceColor()
        serverTextField.layer.borderWidth = 0
        serverTextField.layer.cornerRadius = 14
        serverTextField.layer.cornerCurve = .continuous
        serverTextField.layer.masksToBounds = true
        serverTextField.keyboardType = .URL
        serverTextField.textContentType = .URL
        serverTextField.autocorrectionType = .no
        serverTextField.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 40))
        serverTextField.leftViewMode = .always
        serverTextField.rightView = UIView(frame: CGRect(x: 0, y: 0, width: 42, height: 40))
        serverTextField.rightViewMode = .always
        serverTextField.attributedPlaceholder = NSAttributedString(
            string: NSLocalizedString("Server address https://…", comment: ""),
            attributes: [.foregroundColor: UIColor.secondaryLabel])
        serverLabel.textColor = .secondaryLabel
        serverLabel.font = .preferredFont(forTextStyle: .footnote)
        serverLabel.adjustsFontForContentSizeCategory = true
        serverLabel.text = NSLocalizedString("Server", comment: "")
        serverTextField.accessibilityLabel = serverLabel.text

        // Login button
        loginButton.setTitle(NSLocalizedString("Log in", comment: ""), for: .normal)

        // QR code button
        qrCodeButton.setTitle(NSLocalizedString("Scan QR code", comment: ""), for: .normal)
        qrCodeButton.isHidden = !QRScannerViewController.isDataScannerSupported()

        // Import account button
        importAccountButton.setTitle(NSLocalizedString("Import account", comment: ""), for: .normal)

        // Buttons style
        for button in [loginButton, qrCodeButton, importAccountButton].compactMap({ $0 }) {
            let isPrimary = button === loginButton
            var configuration = UIButton.Configuration.filled()
            configuration.title = button.title(for: .normal)
            configuration.image = button.image(for: .normal)
            configuration.imagePadding = 10
            configuration.titleLineBreakMode = .byWordWrapping
            configuration.cornerStyle = .fixed
            configuration.background.cornerRadius = 12
            configuration.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 18, bottom: 12, trailing: 18)
            configuration.baseBackgroundColor = isPrimary ? NCAppBranding.brandColor() : NCAppBranding.surfaceColor()
            configuration.baseForegroundColor = isPrimary ? NCAppBranding.brandTextColor() : NCAppBranding.elementColor()
            button.configuration = configuration
        }

        // Activity indicator
        activityIndicatorView.color = NCAppBranding.elementColor()
        activityIndicatorView.isHidden = true

        // Cancel button
        cancelButton.setTitle(NSLocalizedString("Cancel", comment: ""), for: .normal)
        cancelButton.setTitleColor(NCAppBranding.elementColor(), for: .normal)
        cancelButton.isHidden = !(multiAccountEnabled.boolValue && NCDatabaseManager.sharedInstance().numberOfAccounts() > 0)

        // Check for Nextcloud Files app accounts
        checkFilesAppAccounts()

        // Add tap gesture recognizer to dismiss keyboard
        let dismissKeyboardTap = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        dismissKeyboardTap.delegate = self
        dismissKeyboardTap.cancelsTouchesInView = false
        view.addGestureRecognizer(dismissKeyboardTap)
    }

    override var preferredStatusBarStyle: UIStatusBarStyle {
        return NCAppBranding.statusBarStyleForBrandColor()
    }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        return .portrait
    }

    // MARK: - Certificate delegate

    func trustedCertificateAccepted() {
        loginButtonPressed(self)
    }

    // MARK: - UITextField delegate

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        startLoginProcess()
        return true
    }

    func dismissKeyboard() {
        view.endEditing(true)
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        return touch.view?.isDescendant(of: serverTextField) != true
    }

    // MARK: - Login

    func startLoginProcess() {
        guard let serverTextFieldText = serverTextField.text?.trimmingCharacters(in: .whitespaces),
              !serverTextFieldText.isEmpty else {
            serverTextField.becomeFirstResponder()
            return
        }

        startLoginProcess(serverURL: serverTextFieldText, user: nil)
    }

    func startLoginProcess(serverURL: String, user: String?) {
        loadViewIfNeeded()
        guard !isCheckingServer, presentedViewController == nil else { return }
        guard let normalizedServerURL = NCAuthorizationLink.normalizedServerURL(serverURL) else {
            showAlert(
                title: NSLocalizedString("Invalid server address", comment: ""),
                message: NSLocalizedString("Please check that you entered a valid server address.", comment: ""))
            return
        }

        // Set normalized server URL string in text field
        serverTextField.text = normalizedServerURL

        isCheckingServer = true
        [loginButton, qrCodeButton, importAccountButton].forEach { $0.isEnabled = false }

        // Start animating activity indicator
        activityIndicatorView.startAnimating()
        activityIndicatorView.isHidden = false

        // Check if valid Nextcloud server
        capabilitiesRequest = NCAPIController.sharedInstance().getServerCapabilities(forServer: normalizedServerURL) { [weak self] serverCapabilities, error in
            DispatchQueue.main.async {
                guard let self else { return }
                self.isCheckingServer = false
                self.capabilitiesRequest = nil
                [self.loginButton, self.qrCodeButton, self.importAccountButton].forEach { $0.isEnabled = true }
                self.activityIndicatorView.stopAnimating()
                self.activityIndicatorView.isHidden = true

                guard self.viewIfLoaded?.window != nil else { return }

                if let error {
                    if error.underlyingError.code == NSURLErrorServerCertificateUntrusted {
                        DispatchQueue.main.async {
                            NCCertificate.shared
                                .presentViewControllerCertificate(
                                    withError: error.underlyingError,
                                    viewController: self,
                                    delegate: self)
                        }
                    } else {
                        self.showServerNotFoundAlert(withError: error.underlyingError.localizedDescription)
                    }
                } else {
                    if let serverCapabilities = serverCapabilities as? [String: Any], let capabilities = serverCapabilities["capabilities"] as? [String: Any] {
                        if let talk = capabilities["spreed"] as? [String: Any], let features = talk["features"] as? [String], !features.isEmpty {
                            if features.contains(TalkCapability.minimumRequired.rawValue) {
                                self.presentAuthenticationViewController(serverURL: normalizedServerURL, user: user)
                            } else {
                                self.showAlert(
                                    title: String(format: NSLocalizedString("%@ version not supported", comment: "{app name} version not supported"), talkAppName),
                                    message: String(format: NSLocalizedString("Please update your server with the latest %@ version available.", comment: "Please update your server with the latest {app name} version available."), talkAppName))
                            }
                        } else {
                            self.showAlert(
                                title: String(format: NSLocalizedString("%@ not installed", comment: "{app name} is not installed"), talkAppName),
                                message: String(format: NSLocalizedString("It seems that %@ is not installed in your server.", comment: "It seems that {app name} is not installed in your server."), talkAppName))
                        }
                    } else {
                        self.showServerNotFoundAlert(withError: nil)
                    }
                }
            }
        }
    }

    func presentAuthenticationViewController(serverURL: String, user: String?) {
        guard presentedViewController == nil else { return }
        let authenticationVC = AuthenticationViewController(serverUrl: serverURL)
        authenticationVC.delegate = self
        authenticationVC.user = user
        authenticationViewController = authenticationVC

        let authenticationNC = UINavigationController(rootViewController: authenticationVC)
        present(authenticationNC, animated: true)
    }

    // MARK: - Files app accounts

    func checkFilesAppAccounts() {
        guard useAppsGroup.boolValue, NCUtils.isNextcloudAppInstalled(),
              let appsGroupFolderURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appsGroupIdentifier),
              let filesAccounts = NKShareAccounts().getShareAccount(at: appsGroupFolderURL, application: UIApplication.shared)
        else {
            importAccountButton.isHidden = true
            return
        }

        let talkAccounts = NCDatabaseManager.sharedInstance().allAccounts()
        for fileAccount in filesAccounts {
            var accountAlreadyIncluded = false
            for talkAccount in talkAccounts {
                if talkAccount.server.caseInsensitiveCompare(fileAccount.url) == .orderedSame,
                   talkAccount.user.caseInsensitiveCompare(fileAccount.user) == .orderedSame {
                    accountAlreadyIncluded = true
                }
            }
            if !accountAlreadyIncluded {
                importedNextcloudFilesAccounts.append(fileAccount)
            }
        }

        importAccountButton.isHidden = importedNextcloudFilesAccounts.isEmpty
    }

    func presentImportedAccountsSelector() {
        var importedAccounts = [DetailedOption]()
        for filesAccount in importedNextcloudFilesAccounts {
            let option = DetailedOption()
            option.identifier = filesAccount.user
            if let name = filesAccount.name, !name.isEmpty {
                option.title = name
            } else {
                option.title = filesAccount.user
            }
            option.subtitle = filesAccount.url
            option.image = filesAccount.image

            importedAccounts.append(option)
        }

        let accountSelectorVC = DetailedOptionsSelectorTableViewController(accounts: importedAccounts, andStyle: .insetGrouped)
        accountSelectorVC.title = NSLocalizedString("Import account", comment: "")
        accountSelectorVC.delegate = self
        let accountSelectorNC = NCNavigationController(rootViewController: accountSelectorVC)
        self.present(accountSelectorNC, animated: true)
    }

    // MARK: - DetailedOptionSelector delegate

    func detailedOptionsSelector(_ viewController: DetailedOptionsSelectorTableViewController, didSelectOptionWithIdentifier option: DetailedOption) {
        dismiss(animated: true) {
            self.presentAuthenticationViewController(serverURL: option.subtitle, user: option.identifier)
        }
    }

    func detailedOptionsSelectorWasCancelled(_ viewController: DetailedOptionsSelectorTableViewController) {
        dismiss(animated: true)
    }

    // MARK: - Alerts

    func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: NSLocalizedString("OK", comment: ""), style: .default, handler: {[weak self] _ in
            self?.serverTextField.becomeFirstResponder()
        }))
        self.present(alert, animated: true)
    }

    func showServerNotFoundAlert(withError error: String?) {
        if isBrandedApp.boolValue {
            if let error {
                self.showAlert(
                    title: NSLocalizedString("Server not found", comment: ""),
                    message: String(format: "%@\n%@", error, NSLocalizedString("Please check that you entered the correct server address.", comment: "")))

            } else {
                self.showAlert(
                    title: NSLocalizedString("Server not found", comment: ""),
                    message: NSLocalizedString("Please check that you entered the correct server address.", comment: ""))
            }
        } else {
            if let error {
                self.showAlert(
                    title: NSLocalizedString("Nextcloud server not found", comment: ""),
                    message: String(format: "%@\n%@", error, NSLocalizedString("Please check that you entered the correct Nextcloud server address.", comment: "")))

            } else {
                self.showAlert(
                    title: NSLocalizedString("Nextcloud server not found", comment: ""),
                    message: NSLocalizedString("Please check that you entered the correct Nextcloud server address.", comment: ""))
            }
        }
    }

    // MARK: - AuthenticationViewController delegate

    func authenticationViewControllerDidFinish(_ viewController: AuthenticationViewController) {
        if viewController == authenticationViewController {
            delegate?.loginViewControllerDidFinish()
        }
    }

    // MARK: - QRScannerViewControllerDelegate

    func qrScanner(_ scanner: QRScannerViewController, didScanNextcloudLogin serverURL: String, user: String, password: String) {
        guard NCSettingsController.sharedInstance().addNewAccount(forUser: user, withToken: password, inServer: serverURL) else {
            presentAccountStorageError()
            return
        }
        delegate?.loginViewControllerDidFinish()
    }

    func qrScanner(_ scanner: QRScannerViewController, didScanNextcloudOnetimeLogin serverURL: String, user: String, onetimeToken: String) {
        NotificationPresenter.shared().present(text: NSLocalizedString("Trying to login…", comment: "Waiting message when trying to login with QR code"))
        NotificationPresenter.shared().displayActivityIndicator(true)

        // We received a onetime login token and need to convert it to a permanent one. The token only allows to retrieve a permanent one, no other routes allowed
        NCAPIController.sharedInstance().getAppPassword(forServer: serverURL, withUsername: user, andPassword: onetimeToken, isOnetimeToken: true) { [weak self] permanentAppToken in
            NotificationPresenter.shared().dismiss()

            guard let permanentAppToken else {
                self?.showAlert(
                    title: NSLocalizedString("Could not login with QR code", comment: ""),
                    message: NSLocalizedString("The token might be used already or is expired. Please generate a new QR code and retry.", comment: ""))

                return
            }

            guard let self else { return }
            guard NCSettingsController.sharedInstance().addNewAccount(forUser: user, withToken: permanentAppToken, inServer: serverURL) else {
                self.presentAccountStorageError()
                return
            }
            self.delegate?.loginViewControllerDidFinish()
        }
    }
}

extension UIViewController {
    func presentAccountStorageError() {
        let alert = UIAlertController(title: NSLocalizedString("Could not save the account", comment: ""), message: nil, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: NSLocalizedString("OK", comment: ""), style: .default))
        present(alert, animated: true)
    }
}
