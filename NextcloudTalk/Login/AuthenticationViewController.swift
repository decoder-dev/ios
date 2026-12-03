//
// SPDX-FileCopyrightText: 2020 Nextcloud GmbH and Nextcloud contributors
// SPDX-License-Identifier: GPL-3.0-or-later
//

import UIKit
import WebKit

protocol AuthenticationViewControllerDelegate: AnyObject {
    func authenticationViewControllerDidFinish(_ viewController: AuthenticationViewController)
}

class AuthenticationViewController: UIViewController, WKNavigationDelegate {

    weak var delegate: AuthenticationViewControllerDelegate?
    var serverUrl: String
    var user: String?

    private var webView: WKWebView?
    private var activityIndicatorView: UIActivityIndicatorView?
    private var didFinishAuthentication = false

    init(serverUrl: String) {
        self.serverUrl = serverUrl
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()

        guard let url = NCAuthorizationLink.loginFlowURL(server: serverUrl, user: user) else {
            showAuthenticationError(NSLocalizedString("Invalid server address", comment: ""))
            return
        }

        var request = URLRequest(url: url)
        request.setValue("true", forHTTPHeaderField: "OCS-APIRequest")

        // This flow owns an isolated cookie store; other accounts keep their cookies.
        let webView = DebounceWebView(frame: view.bounds, configuration: configuration)
        webView.customUserAgent = NCAppBranding.userAgentForLogin()
        webView.navigationDelegate = self
        webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(webView)
        self.webView = webView

        let activityIndicatorView = UIActivityIndicatorView()
        activityIndicatorView.center = view.center
        activityIndicatorView.color = NCAppBranding.elementColor()
        view.addSubview(activityIndicatorView)
        self.activityIndicatorView = activityIndicatorView
        activityIndicatorView.startAnimating()
        webView.load(request)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)

        self.view.backgroundColor = NCAppBranding.themeColor()

        NCAppBranding.styleViewController(self)

        let cancelButton = UIBarButtonItem(barButtonSystemItem: .cancel, target: self, action: #selector(cancelButtonPressed))
        cancelButton.accessibilityHint = NSLocalizedString("Double tap to dismiss authentication dialog", comment: "")
        self.navigationController?.navigationBar.topItem?.leftBarButtonItem = cancelButton
    }

    @objc func cancelButtonPressed() {
        self.dismiss(animated: true)
    }

    override var preferredStatusBarStyle: UIStatusBarStyle {
        return NCAppBranding.statusBarStyleForBrandColor()
    }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        return .portrait
    }

    // MARK: - WKWebView Navigation Delegate

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.allow)
            return
        }

        if url.scheme == "nc" || url.scheme == NCAuthorizationLink.scheme {
            decisionHandler(.cancel)

            guard !didFinishAuthentication, navigationAction.targetFrame?.isMainFrame == true,
                  let credentials = NCAuthorizationLink.loginCredentials(from: url),
                  credentials.server == NCAuthorizationLink.normalizedServerURL(serverUrl) else {
                return
            }

            guard NCSettingsController.sharedInstance().addNewAccount(forUser: credentials.user, withToken: credentials.token, inServer: credentials.server) else {
                presentAccountStorageError()
                return
            }
            didFinishAuthentication = true
            delegate?.authenticationViewControllerDidFinish(self)
            return
        }

        if navigationAction.targetFrame == nil {
            NCUtils.openLinkInBrowser(link: url.absoluteString)
            decisionHandler(.cancel)
            return
        }

        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        if NCCertificate.shared.checkTrustedChallenge(challenge), let serverTrust = challenge.protectionSpace.serverTrust {
            completionHandler(.useCredential, URLCredential(trust: serverTrust))
        } else {
            completionHandler(.performDefaultHandling, nil)
        }
    }

    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        // Set a different accessibility identifier, to correctly determine if the webview is interactive or not
        webView.accessibilityIdentifier = "nonInteractiveWebLoginView"

        // Keep the page usable if a redirect or a resource load fails.
        webView.isUserInteractionEnabled = true

        activityIndicatorView?.stopAnimating()
        activityIndicatorView?.isHidden = true
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        webView.isUserInteractionEnabled = true
        webView.accessibilityIdentifier = "interactiveWebLoginView"
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        handleNavigationError(error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        handleNavigationError(error)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.reload()
    }

    private func handleNavigationError(_ error: Error) {
        webView?.isUserInteractionEnabled = true
        activityIndicatorView?.stopAnimating()
        guard !didFinishAuthentication, (error as NSError).code != NSURLErrorCancelled else { return }
        showAuthenticationError(error.localizedDescription)
    }

    private func showAuthenticationError(_ message: String) {
        guard presentedViewController == nil else { return }
        let alert = UIAlertController(
            title: NSLocalizedString("Could not log in", comment: ""),
            message: message,
            preferredStyle: .alert)
        if webView != nil {
            alert.addAction(UIAlertAction(title: NSLocalizedString("Retry", comment: ""), style: .default) { [weak self] _ in
                guard let self, let url = NCAuthorizationLink.loginFlowURL(server: self.serverUrl, user: self.user) else { return }
                var request = URLRequest(url: url)
                request.setValue("true", forHTTPHeaderField: "OCS-APIRequest")
                self.activityIndicatorView?.isHidden = false
                self.activityIndicatorView?.startAnimating()
                self.webView?.load(request)
            })
        }
        alert.addAction(UIAlertAction(title: NSLocalizedString("Cancel", comment: ""), style: .cancel) { [weak self] _ in
            self?.dismiss(animated: true)
        })
        present(alert, animated: true)
    }
}
