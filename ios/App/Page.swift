import SwiftUI
import WebKit

/// La vue web prévient quand elle est en place, avec les vraies marges de l'écran.
final class Toile: WKWebView {
    var enPlace: (() -> Void)?
    private func pret() { let f = enPlace; enPlace = nil; f?() }
    override func safeAreaInsetsDidChange() {
        super.safeAreaInsetsDidChange()
        if window != nil, safeAreaInsets.top > 0 { DispatchQueue.main.async { [weak self] in self?.pret() } }
    }
    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil { DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in self?.pret() } }
    }
}

/// Affiche le site embarqué dans l'app et fait le lien avec l'iPhone :
/// Apple Santé, partage, presse-papiers et copie de secours.
final class Page: NSObject, ObservableObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    static let origine = URL(string: "suivi://app/index.html")!
    let fichiers = Fichiers()
    let sante = Sante()
    private(set) var vue: WKWebView!
    private var prete = false
    private var enCours = false
    private var dernier = Date.distantPast
    private var attente: DispatchWorkItem?
    private var recu: (String, String)?
    private let garde = DispatchQueue(label: "garde")

    private var lie: Bool {
        get { UserDefaults.standard.bool(forKey: "santeLiee") }
        set { UserDefaults.standard.set(newValue, forKey: "santeLiee") }
    }
    private static var copie: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("suivi-forme-secours.json")
    }

    override init() {
        super.init()
        let c = WKWebViewConfiguration()
        c.setURLSchemeHandler(fichiers, forURLScheme: "suivi")
        c.userContentController.add(self, name: "suivi")
        c.userContentController.addUserScript(WKUserScript(source: Self.depart(lie: lie), injectionTime: .atDocumentStart, forMainFrameOnly: true))
        let toile = Toile(frame: UIScreen.main.bounds, configuration: c)
        vue = toile
        vue.navigationDelegate = self
        vue.uiDelegate = self
        vue.isOpaque = false
        vue.backgroundColor = UIColor(named: "Fond")
        vue.scrollView.backgroundColor = UIColor(named: "Fond")
        vue.scrollView.contentInsetAdjustmentBehavior = .never
        vue.allowsBackForwardNavigationGestures = true
        #if DEBUG
        if #available(iOS 16.4, *) { vue.isInspectable = true }
        #endif
        // la page ne se charge qu'une fois les marges connues, sinon le titre passe sous l'heure
        toile.enPlace = { [weak self] in self?.ouvrir() }
    }

    private func ouvrir() {
        var u = Self.origine
        #if DEBUG
        if let p = ProcessInfo.processInfo.environment["SUIVI_PAGE"] { u = URL(string: u.absoluteString + "#" + p)! }
        #endif
        vue.load(URLRequest(url: u))
    }

    /// Avant la page : remet la copie de secours si l'iPhone a vidé la mémoire de l'app.
    private static func depart(lie: Bool) -> String {
        var js = "window.suiviLie=\(lie);"
        if let d = try? Data(contentsOf: copie), let t = String(data: d, encoding: .utf8),
           let q = try? JSONEncoder().encode([t]), let s = String(data: q, encoding: .utf8) {
            js += "try{if(localStorage.getItem('suivi-forme:v1')===null)localStorage.setItem('suivi-forme:v1',\(s)[0])}catch(e){}"
        }
        #if DEBUG
        if ProcessInfo.processInfo.environment["SUIVI_DEMO"] != nil { js += "window.suiviDemo=1;" }
        #endif
        return js
    }

    func auPremierPlan() {
        guard lie, prete else { return }
        // Santé prévient l'app dès qu'une nouvelle donnée arrive, tant qu'elle est ouverte
        sante.surveiller { [weak self] in self?.nouvelles() }
        nouvelles()
    }
    private func nouvelles() {
        guard lie, prete, UIApplication.shared.applicationState != .background else { return }
        attente?.cancel()
        let d = max(1, 60 - Date().timeIntervalSince(dernier))
        let w = DispatchWorkItem { [weak self] in
            guard UIApplication.shared.applicationState != .background else { return }
            self?.synchroniser(jours: 10, muet: true)
        }
        attente = w
        DispatchQueue.main.asyncAfter(deadline: .now() + d, execute: w)
    }

    /// Fichier reçu par « Partager » ou « Ouvrir dans » (Basic-Fit, sauvegarde).
    func recevoir(_ u: URL) {
        let ok = u.startAccessingSecurityScopedResource()
        defer { if ok { u.stopAccessingSecurityScopedResource() } }
        guard let d = try? Data(contentsOf: u), d.count < 60_000_000, let t = String(data: d, encoding: .utf8) else {
            return message("Ce fichier n’a pas pu être lu.")
        }
        recu = (u.lastPathComponent, t)
        livrer()
    }
    private func livrer() {
        guard prete, let r = recu else { return }
        recu = nil
        vue.callAsyncJavaScript("window.suiviFichier(nom,texte)", arguments: ["nom": r.0, "texte": r.1], in: nil, in: .page) { _ in }
    }

    private func synchroniser(jours: Int, muet: Bool, auto: Bool = false) {
        guard !enCours else { return }
        enCours = true
        sante.lire(jours: jours) { [weak self] resultat in
            guard let self else { return }
            self.enCours = false
            switch resultat {
            case .success(let r):
                self.fichiers.sante = r.xml
                self.lie = true
                self.dernier = Date()
                self.vue.callAsyncJavaScript("window.suiviEtat(true);return await window.suiviSante(depuis,muet)",
                                             arguments: ["depuis": r.depuis, "muet": muet], in: nil, in: .page) { [weak self] fin in
                    trace("page \(fin)")
                    self?.fichiers.sante = nil
                    self?.sante.surveiller { self?.nouvelles() }
                }
            case .failure(let e):
                // demande automatique sans réponse : elle reviendra à la prochaine ouverture
                if auto { UserDefaults.standard.set(false, forKey: "santeDemandee") }
                else if !muet { self.message(e.localizedDescription) }
            }
        }
    }

    private func message(_ t: String) {
        let a = UIAlertController(title: "Apple Santé", message: t, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "OK", style: .default))
        presenter(a)
    }
    private func presenter(_ c: UIViewController) {
        var h = vue.window?.rootViewController
        while let p = h?.presentedViewController { h = p }
        c.popoverPresentationController?.sourceView = vue
        h?.present(c, animated: true)
    }

    // MARK: messages de la page
    func userContentController(_ u: WKUserContentController, didReceive m: WKScriptMessage) {
        trace("message \((m.body as? [String: Any])?["t"] ?? "?") \(m.frameInfo.isMainFrame) \(m.frameInfo.securityOrigin.protocol)")
        guard m.frameInfo.isMainFrame, m.frameInfo.securityOrigin.protocol == "suivi",
              let o = m.body as? [String: Any], let t = o["t"] as? String else { return }
        switch t {
        case "garde":
            guard let d = o["d"] as? String else { return }
            garde.async { try? Data(d.utf8).write(to: Self.copie, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication]) }
        case "sante":
            let auto = o["auto"] as? Bool == true
            // la demande automatique ne se présente qu'une fois
            if auto && UserDefaults.standard.bool(forKey: "santeDemandee") { return }
            UserDefaults.standard.set(true, forKey: "santeDemandee")
            synchroniser(jours: min(max(o["jours"] as? Int ?? 30, 1), 3650), muet: false, auto: auto)
        case "copie":
            UIPasteboard.general.string = o["texte"] as? String
        case "partage":
            if let x = o["texte"] as? String { presenter(UIActivityViewController(activityItems: [x], applicationActivities: nil)) }
        case "fichier":
            guard let n = o["nom"] as? String, let d = o["d"] as? String else { return }
            let u = FileManager.default.temporaryDirectory.appendingPathComponent((n as NSString).lastPathComponent)
            do { try Data(d.utf8).write(to: u, options: .atomic); presenter(UIActivityViewController(activityItems: [u], applicationActivities: nil)) }
            catch { message("L’export n’a pas pu être préparé.") }
        default: break
        }
    }

    // MARK: navigation
    func webView(_ w: WKWebView, didFinish n: WKNavigation!) {
        prete = true
        auPremierPlan()
        livrer()
    }
    func webViewWebContentProcessDidTerminate(_ w: WKWebView) { prete = false; ouvrir() }
    func webView(_ w: WKWebView, decidePolicyFor a: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let u = a.request.url else { return decisionHandler(.cancel) }
        if u.scheme == "suivi" || u.scheme == "about" || u.scheme == "blob" { return decisionHandler(.allow) }
        if a.navigationType == .linkActivated, u.scheme == "https" { UIApplication.shared.open(u) }
        decisionHandler(.cancel)
    }
    func webView(_ w: WKWebView, createWebViewWith c: WKWebViewConfiguration, for a: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let u = a.request.url, u.scheme == "https" { UIApplication.shared.open(u) }
        return nil
    }
}

struct VuePage: UIViewControllerRepresentable {
    let page: Page
    func makeUIViewController(context: Context) -> UIViewController { Controleur(page.vue) }
    func updateUIViewController(_ c: UIViewController, context: Context) {}
}

final class Controleur: UIViewController {
    private let web: WKWebView
    init(_ w: WKWebView) { web = w; super.init(nibName: nil, bundle: nil) }
    required init?(coder: NSCoder) { nil }
    override func loadView() { view = web }
    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }
}
