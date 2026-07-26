import ScreenSaver
import WebKit
import os.log

private let log = OSLog(subsystem: "com.bensquire.SlidersVortex", category: "screensaver")

@objc(VortexView)
public final class VortexView: ScreenSaverView, WKNavigationDelegate {
    private var webView: WKWebView!
    private var didLoad = false

    public override init?(frame: NSRect, isPreview: Bool) {
        super.init(frame: frame, isPreview: isPreview)
        commonInit()
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    private func commonInit() {
        os_log("commonInit bounds=%{public}@", log: log, type: .default, NSStringFromRect(bounds))
        animationTimeInterval = 1.0 / 30.0
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.cgColor

        let config = WKWebViewConfiguration()
        webView = WKWebView(frame: bounds, configuration: config)
        webView.autoresizingMask = [.width, .height]
        webView.navigationDelegate = self
        webView.setValue(false, forKey: "drawsBackground")
        // Private-but-stable: stop WebKit from pausing rAF when the
        // screensaver window reports as occluded (which it does, by design).
        webView.setValue(false, forKey: "windowOcclusionDetectionEnabled")
        webView.wantsLayer = true
        webView.layer?.backgroundColor = NSColor.black.cgColor
        addSubview(webView)
    }

    public override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        os_log(
            "viewDidMoveToWindow window=%{public}@", log: log, type: .default,
            window == nil ? "nil" : "yes")
        guard window != nil, !didLoad else { return }
        didLoad = true
        loadContent()
    }

    private func loadContent() {
        let bundle = Bundle(for: VortexView.self)
        guard let url = bundle.url(forResource: "vortex", withExtension: "html") else {
            os_log("ERROR: vortex.html not in bundle %{public}@", log: log, type: .error, bundle.bundlePath)
            return
        }
        do {
            let html = try String(contentsOf: url, encoding: .utf8)
            os_log("loading html bytes=%d", log: log, type: .default, html.count)
            webView.loadHTMLString(html, baseURL: url.deletingLastPathComponent())
        } catch {
            os_log("ERROR reading html: %{public}@", log: log, type: .error, "\(error)")
        }
    }

    public override func draw(_ rect: NSRect) {
        NSColor.black.setFill()
        rect.fill()
    }

    public override func animateOneFrame() {}

    public override var hasConfigureSheet: Bool { false }
    public override var configureSheet: NSWindow? { nil }

    public func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        os_log("nav finished", log: log, type: .default)
    }
    public func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        os_log("nav fail: %{public}@", log: log, type: .error, "\(error)")
    }
    public func webView(
        _ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error
    ) {
        os_log("provisional fail: %{public}@", log: log, type: .error, "\(error)")
    }
}
