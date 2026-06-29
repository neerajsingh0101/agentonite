import SwiftUI

/// Central font sizes (~10% above macOS defaults). Tweak here to rescale the UI.
enum AppFont {
    static let time      = Font.system(size: 12, design: .monospaced)  // timestamps
    static let link      = Font.system(size: 12, design: .monospaced)  // clickable session id (Prompts)
    static let prompt    = Font.system(size: 14)                       // prompt body text
    static let sessionID = Font.system(size: 13, design: .monospaced)  // session id (Sessions)
    static let cwd       = Font.system(size: 12)                       // project path
    static let meta      = Font.system(size: 11)                       // "N prompts"
}
