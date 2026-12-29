import Flutter
import UIKit

/// Blocks screenshots and recording on protected screens, and blurs the app-switcher snapshot.
///
/// The Flutter view itself moves into a secure text field's canvas, so drawing, touches and
/// VoiceOver all follow one view tree; the field passes touches and accessibility to it.
enum ScreenSecurityChannel {

  // Must match ScreenProtection in screen_protection.dart.
  private static let channelName = "app/screen_security"

  private static var isProtected = false
  private static var container: SecureContainerField?
  private static var blurView: UIVisualEffectView?
  private static var observers: [NSObjectProtocol] = []

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: channelName, binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      guard call.method == "setProtected", let on = call.arguments as? Bool else {
        result(FlutterMethodNotImplemented)
        return
      }
      DispatchQueue.main.async {
        setProtected(on)
        result(nil)
      }
    }

    let center = NotificationCenter.default
    observers.forEach(center.removeObserver)
    observers = [
      center.addObserver(forName: UIScene.willDeactivateNotification, object: nil, queue: .main) { _ in
        if isProtected { showBlur() }
      },
      center.addObserver(forName: UIScene.didActivateNotification, object: nil, queue: .main) { _ in
        hideBlur()
        if isProtected { applyIfNeeded() }
      },
    ]
  }

  private static func setProtected(_ on: Bool) {
    isProtected = on
    if on {
      applyIfNeeded()
    } else {
      removeSecureContainer()
      hideBlur()
    }
  }

  // The key window can be the keyboard's or a system prompt's, so look for Flutter's own.
  private static func flutterWindow() -> UIWindow? {
    let windows = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
      .filter { $0.rootViewController is FlutterViewController }
    return windows.first { $0.isKeyWindow } ?? windows.first
  }

  private static func applyIfNeeded() {
    guard let window = flutterWindow(), let flutterView = window.rootViewController?.view else {
      return
    }
    if let field = container, field.window === window, field.isHosting(flutterView) {
      return
    }
    removeSecureContainer()
    // iOS 26+ wraps the root view in system views (UITransitionView/UIDropShadowView), so use its real parent.
    guard let parent = flutterView.superview else {
      NSLog("[ScreenSecurity] Flutter view has no parent; screenshot blocking unavailable")
      return
    }

    let field = SecureContainerField(frame: flutterView.frame)
    field.autoresizingMask = flutterView.autoresizingMask
    parent.insertSubview(field, aboveSubview: flutterView)
    field.layoutIfNeeded()

    // Private class name differs by iOS version (_UITextLayoutCanvasView on 17+, _UITextFieldCanvasView before).
    guard
      let canvas = field.subviews.first(where: {
        String(describing: type(of: $0)).contains("CanvasView")
      })
    else {
      // Fails open: screenshots stay possible rather than risking a broken screen.
      NSLog("[ScreenSecurity] secure canvas not found; screenshot blocking unavailable")
      field.removeFromSuperview()
      return
    }

    field.host(flutterView, in: canvas)
    container = field
  }

  private static func removeSecureContainer() {
    container?.restoreHostedView()
    container = nil
  }

  private static func showBlur() {
    guard blurView == nil, let window = flutterWindow() else { return }
    let blur = UIVisualEffectView(effect: UIBlurEffect(style: .regular))
    blur.frame = window.bounds
    blur.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    blur.isAccessibilityElement = false
    blur.accessibilityElementsHidden = true
    window.addSubview(blur)
    blurView = blur
  }

  private static func hideBlur() {
    blurView?.removeFromSuperview()
    blurView = nil
  }
}

/// A secure text field that never edits; it only hosts the Flutter view inside its canvas.
private final class SecureContainerField: UITextField {
  private weak var canvas: UIView?
  private weak var hostedView: UIView?
  private weak var originalParent: UIView?
  private var originalMask: UIView.AutoresizingMask = []

  override init(frame: CGRect) {
    super.init(frame: frame)
    isSecureTextEntry = true
    borderStyle = .none
    backgroundColor = .clear
    textColor = .clear
    tintColor = .clear
  }

  required init?(coder: NSCoder) { nil }

  func isHosting(_ view: UIView) -> Bool {
    hostedView === view && view.superview === canvas
  }

  func host(_ view: UIView, in canvas: UIView) {
    self.canvas = canvas
    hostedView = view
    originalParent = superview
    originalMask = view.autoresizingMask
    canvas.clipsToBounds = false
    view.autoresizingMask = []
    canvas.addSubview(view)
    setNeedsLayout()
    layoutIfNeeded()
  }

  func restoreHostedView() {
    if let view = hostedView, let parent = originalParent, view.superview === canvas {
      if superview === parent {
        parent.insertSubview(view, belowSubview: self)
        view.frame = frame
      } else {
        parent.insertSubview(view, at: 0)
        view.frame = parent.bounds
      }
      view.autoresizingMask = originalMask
    }
    hostedView = nil
    canvas = nil
    removeFromSuperview()
  }

  // The canvas is not screen-sized on every iOS version, so it must not decide where touches land.
  override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
    guard let view = hostedView, !isHidden else { return nil }
    return view.hitTest(convert(point, to: view), with: event)
  }

  override var canBecomeFirstResponder: Bool { false }

  // Without these VoiceOver reads the whole app as one secure text field (the screen_protector bug).
  override var isAccessibilityElement: Bool {
    get { false }
    set {}
  }

  override var accessibilityElements: [Any]? {
    get { hostedView.map { [$0] } }
    set {}
  }

  override func layoutSubviews() {
    super.layoutSubviews()
    guard let canvas, let view = hostedView, view.superview === canvas else { return }
    canvas.clipsToBounds = false
    view.frame = canvas.convert(bounds, from: self)
  }
}
