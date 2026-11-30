import Foundation
import ServiceManagement

/// 로그인 시 실행. 값은 저장하지 않고 시스템 상태를 그대로 읽고 쓴다.
enum LoginItem {
  /// SMAppService.mainApp은 .app 묶음으로 실행할 때만 뜻이 있다.
  static var isAvailable: Bool {
    Bundle.main.bundleURL.pathExtension == "app"
  }

  static var status: SMAppService.Status {
    SMAppService.mainApp.status
  }

  static func setEnabled(_ enabled: Bool) throws {
    if enabled {
      try SMAppService.mainApp.register()
    } else {
      try SMAppService.mainApp.unregister()
    }
  }
}
