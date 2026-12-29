import Flutter
import MachO
import UIKit

/// Finds tools that are changing the running app. The jailbreak plugin reports
/// them together with ordinary signs of a jailbreak, which the app treats less strictly.
final class DeviceSecurityChannel {
  private static let suspiciousLibraries = [
    "frida", "cynject", "libcycript", "sslkillswitch", "substrateloader",
  ]
  private static let fridaPorts: [UInt16] = [27042, 27043]

  static func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "app/device_security", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      DispatchQueue.global(qos: .userInitiated).async {
        let answer: Any
        switch call.method {
        case "checkInjectedLibraries": answer = hasInjectedLibrary()
        case "checkFridaPort": answer = fridaPorts.contains(where: isOpen)
        default: answer = FlutterMethodNotImplemented
        }
        DispatchQueue.main.async { result(answer) }
      }
    }
  }

  private static func hasInjectedLibrary() -> Bool {
    (0..<_dyld_image_count()).contains { index in
      guard let path = _dyld_get_image_name(index) else { return false }
      let name = (String(cString: path) as NSString).lastPathComponent.lowercased()
      return suspiciousLibraries.contains(where: name.contains)
    }
  }

  private static func isOpen(_ port: UInt16) -> Bool {
    let descriptor = socket(AF_INET, SOCK_STREAM, 0)
    guard descriptor >= 0 else { return false }
    defer { close(descriptor) }
    var address = sockaddr_in()
    address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
    address.sin_family = sa_family_t(AF_INET)
    address.sin_port = port.bigEndian
    address.sin_addr.s_addr = inet_addr("127.0.0.1")
    return withUnsafePointer(to: &address) { pointer in
      pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) {
        connect(descriptor, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) == 0
      }
    }
  }
}
