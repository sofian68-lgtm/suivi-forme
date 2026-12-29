import WebKit

/// Sert les fichiers embarqués (et, le temps d'une synchro, les données Santé) sous l'adresse suivi://app/
final class Fichiers: NSObject, WKURLSchemeHandler {
    var sante: Data?
    private let types = ["html": "text/html; charset=utf-8", "css": "text/css", "woff2": "font/woff2", "png": "image/png", "xml": "text/xml", "js": "text/javascript"]

    func webView(_ w: WKWebView, start t: WKURLSchemeTask) {
        guard let u = t.request.url else { return t.didFailWithError(URLError(.badURL)) }
        let nom = u.path == "/" ? "index.html" : String(u.path.dropFirst())
        var d: Data?
        if nom == "sante.xml" { d = sante }
        else if !nom.contains(".."), let r = Bundle.main.resourceURL {
            d = try? Data(contentsOf: r.appendingPathComponent("web").appendingPathComponent(nom))
        }
        let type = types[(nom as NSString).pathExtension] ?? "application/octet-stream"
        guard let d, let r = HTTPURLResponse(url: u, statusCode: 200, httpVersion: "HTTP/1.1",
              headerFields: ["Content-Type": type, "Content-Length": "\(d.count)", "Cache-Control": "no-store"]) else {
            return t.didFailWithError(URLError(.fileDoesNotExist))
        }
        t.didReceive(r); t.didReceive(d); t.didFinish()
    }
    func webView(_ w: WKWebView, stop t: WKURLSchemeTask) {}
}
