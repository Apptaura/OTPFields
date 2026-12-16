import Foundation
#if canImport( UIKit )
import UIKit

public typealias OTPBaseTextField = UITextField
#else
import SwiftUI

public class OTPBaseTextField {
}
#endif

@MainActor public final class OTPFieldManager {
    public static let shared = OTPFieldManager()

    private init() {
    }

    public struct Entry {
        public weak var textField: OTPBaseTextField?
        public var setText: (String) -> Void

        public init(textField: OTPBaseTextField?, setText: @escaping (String) -> Void) {
            self.textField = textField
            self.setText = setText
        }
    }

    private var entries = [Int: Entry]()

    public func register(tag: Int, textField: OTPBaseTextField, setText: @escaping (String) -> Void) {
        entries[tag] = Entry(
            textField: textField,
            setText: setText
        )
    }

    public func unregister(tag: Int) {
        entries.removeValue(forKey: tag)
    }

    public func getEntry(tag: Int) -> Entry? {
        return entries[tag]
    }

    public func focusField(tag: Int) {
        #if canImport( UIKit )
        guard let textfield = entries[tag] ?.textField as ?UITextField else {
            return
        }
        
        DispatchQueue.main.async {
            textfield.becomeFirstResponder()
        }
        #endif
    }

    public func focusFieldWithRetry(tag: Int, attempt: Int = 0) {
        #if canImport( UIKit )
        guard attempt < 6 else {
            return
        }

        if let textfield = entries[tag] ?.textField as ?UITextField {
            DispatchQueue.main.async {
                textfield.becomeFirstResponder()
            }
        } else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.03) {
                [weak self] in
                self ?.focusFieldWithRetry(tag: tag, attempt: attempt + 1)
            }
        }
        #endif
    }

    public func focusNext(from tag: Int) {
        focusField(tag: tag + 1)
    }

    public func setText(tag: Int, text: String) {
        if let entry = entries[tag] {
            DispatchQueue.main.async {
                entry.setText(text)
                
                #if canImport( UIKit )
                (entry.textField as ?UITextField) ?.text = text
                #endif
            }
        }
    }

    public func clearNativePreviousAndFocus(from tag: Int) {
        #if canImport( UIKit )
        var previous = tag - 1
        guard previous >= 1 else {
            return
        }

        var foundTag: Int? = nil

        while previous >= 1 {
            if let _ = entries[previous] {
                foundTag = previous
                break
            }
            previous -= 1
        }

        guard let actualPrev = foundTag, let entry = entries[actualPrev] else {
            return
        }

        DispatchQueue.main.async {
            entry.setText("")
            (entry.textField as ?UITextField) ?.text = ""
            (entry.textField as ?UITextField) ?.becomeFirstResponder()

            self.focusFieldWithRetry(tag: actualPrev)

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.03) {
                NotificationCenter.default.post(name: Notification.Name("OTPDidMoveBack"), object: nil, userInfo: ["tag": actualPrev])
            }
        }
        #endif
    }

    public func fillFromPastedString(_ pasted: String) {
        let digitsOnly = pasted.filter {
            $0.isNumber
        }
        guard digitsOnly.count > 0 else {
            return
        }

        let characters = Array(digitsOnly)
        var index = 1
        while index <= 999 {
            guard let _ = entries[index] else {
                break
            }
            
            let value = index - 1 < characters.count ? String(characters[index - 1]): ""
            
            setText(tag: index, text: value)
            index += 1
        }

        let registeredCount = entries.keys.sorted().last ?? 0

        if digitsOnly.count >= registeredCount, registeredCount >= 1 {
            focusFieldWithRetry(tag: registeredCount)
        } else {
            if characters.count < registeredCount {
                let next = characters.count + 1
                focusFieldWithRetry(tag: next)
            }
        }
    }

    public func checkClipboardAndFill() {
        #if canImport( UIKit )
        if let clipboard = UIPasteboard.general.string {
            let digitsOnly = clipboard.filter {
                $0.isNumber
            }
            
            if digitsOnly.count > 0 {
                fillFromPastedString(digitsOnly)
            }
        }
        #endif
    }
}
