import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

#if canImport(UIKit)
public final class CustomOTPTextField: UITextField {
    public var tagIndex: Int = 0

    public override init(frame: CGRect) {
        super.init(frame: frame)
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    public override func deleteBackward() {
        let wasEmpty = (text ?? "").isEmpty
        super.deleteBackward()
        if wasEmpty {
            OTPFieldManager.shared.clearNativePreviousAndFocus(from: tagIndex)
        }
    }
    
    public override func caretRect(for position: UITextPosition) -> CGRect {
        guard isFirstResponder else {
            return .zero
        }

        return super.caretRect(for: position)
    }
}

public struct OTPTextField: UIViewRepresentable {
    @Binding public var text: String
    @Binding public var isFocused: Bool
    @Binding public var isSecure: Bool

    public var isHidden: Bool
    public var placeholder: String
    public var tag: Int
    public var accessibilityId: String
    public var characterLimit: Int
    public var onCommit: () -> Void
    public var onPaste: (String) -> Void

    public init(
        text: Binding<String>,
        isFocused: Binding<Bool>,
        isSecure: Binding<Bool>,
        isHidden: Bool,
        placeholder: String,
        tag: Int,
        accessibilityId: String,
        characterLimit: Int = 1,
        onCommit: @escaping () -> Void = {},
        onPaste: @escaping (String) -> Void = { _ in }
    ) {
        self._text = text
        self._isFocused = isFocused
        self._isSecure = isSecure
        self.isHidden = isHidden
        self.placeholder = placeholder
        self.tag = tag
        self.accessibilityId = accessibilityId
        self.characterLimit = characterLimit
        self.onCommit = onCommit
        self.onPaste = onPaste
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    public func makeUIView(context: Context) -> CustomOTPTextField {
        let textfield = CustomOTPTextField(frame: .zero)
        textfield.keyboardType = .numberPad
        textfield.textContentType = .oneTimeCode
        textfield.textAlignment = .center
        textfield.autocorrectionType = .no
        textfield.delegate = context.coordinator
        textfield.placeholder = placeholder
        textfield.tag = tag
        textfield.tagIndex = tag
        textfield.accessibilityIdentifier = accessibilityId
        textfield.font = UIFont.systemFont(ofSize: 22, weight: .semibold)
        textfield.isSecureTextEntry = (isSecure || isHidden)
        textfield.addTarget(context.coordinator, action: #selector(Coordinator.editingChanged(_:)), for: .editingChanged)
        context.coordinator.textField = textfield
        OTPFieldManager.shared.register(tag: tag, textField: textfield) { [weak coordinator = context.coordinator] newText in
            Task { @MainActor in
                coordinator?.applyText(newText)
            }
        }
        return textfield
    }

    public func updateUIView(_ uiView: CustomOTPTextField, context: Context) {
        context.coordinator.parent = self

        if uiView.text != text {
            uiView.text = text
        }

        let shouldSecure = isSecure || isHidden

        if uiView.isSecureTextEntry != shouldSecure {
            let wasFirstResponder = uiView.isFirstResponder
            let currentText = uiView.text

            uiView.isSecureTextEntry = shouldSecure
            uiView.text = nil
            uiView.text = currentText

            if wasFirstResponder {
                uiView.becomeFirstResponder()
            }
        }

        if isFocused {
            if !uiView.isFirstResponder {
                uiView.becomeFirstResponder()
            }

            DispatchQueue.main.async {
                guard uiView.isFirstResponder else {
                    return
                }

                let start = uiView.beginningOfDocument
                uiView.selectedTextRange = uiView.textRange(from: start, to: start)
            }
        } else if uiView.isFirstResponder {
            uiView.resignFirstResponder()
        }

        uiView.isHidden = false
        uiView.backgroundColor = .clear
    }

    @MainActor
    public class Coordinator: NSObject, UITextFieldDelegate {
        public var parent: OTPTextField
        public weak var textField: UITextField?

        public init(_ parent: OTPTextField) {
            self.parent = parent
            super.init()
        }

        deinit {
            let tagToUnregister = parent.tag
            Task { @MainActor in
                OTPFieldManager.shared.unregister(tag: tagToUnregister)
            }
        }
        
        private func handlePaste(_ value: String) {
            let digits = value.filter { $0.isNumber }
            guard !digits.isEmpty else { return }
            OTPFieldManager.shared.fillFromPastedString(digits)
            parent.onPaste(digits)
        }

        public func applyText(_ newText: String) {
            parent.text = newText
            textField?.text = newText
            DispatchQueue.main.async { [weak self] in
                guard let tf = self?.textField else { return }
                if tf.isFirstResponder {
                    let start = tf.beginningOfDocument
                    tf.selectedTextRange = tf.textRange(from: start, to: start)
                }
            }
        }

        @objc public func editingChanged(_ sender: UITextField) {
            let current = sender.text ?? ""
            if current.count > parent.characterLimit {
                sender.text = parent.text
                handlePaste(current)
                return
            }
            parent.text = current
            if current.count >= parent.characterLimit {
                Task { @MainActor in
                    parent.onCommit()
                    OTPFieldManager.shared.focusNext(from: parent.tag)
                }
            }
        }

        public func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
            if string.count > 1 {
                handlePaste(string)
                return false
            }
            let current = textField.text ?? ""
            if string.isEmpty {
                if current.isEmpty {
                    OTPFieldManager.shared.clearNativePreviousAndFocus(from: parent.tag)
                    return false
                } else {
                    return true
                }
            }
            guard let stringRange = Range(range, in: current) else { return false }
            let updated = current.replacingCharacters(in: stringRange, with: string)
            if updated.count > parent.characterLimit {
                let allowed = String(updated.prefix(parent.characterLimit))
                parent.text = allowed
                textField.text = allowed
                Task { @MainActor in
                    parent.onCommit()
                    OTPFieldManager.shared.focusNext(from: parent.tag)
                }
                return false
            }
            return true
        }

        public func textFieldDidBeginEditing(_ textField: UITextField) {
            DispatchQueue.main.async {
                guard textField.isFirstResponder else {
                    return
                }

                self.parent.isFocused = true

                let start = textField.beginningOfDocument
                textField.selectedTextRange = textField.textRange(from: start, to: start)
            }
        }

        public func textFieldDidEndEditing(_ textField: UITextField) {
            DispatchQueue.main.async {
                guard !textField.isFirstResponder else {
                    return
                }

                self.parent.isFocused = false
                textField.selectedTextRange = nil
            }
        }
    }
}
#else
public struct OTPTextField: View {
    @Binding public var text: String
    @Binding public var isFocused: Bool
    @Binding public var isSecure: Bool
    public var isHidden: Bool

    public var placeholder: String
    public var tag: Int
    public var accessibilityId: String
    public var characterLimit: Int
    public var onCommit: () -> Void
    public var onPaste: (String) -> Void

    public init(
        text: Binding<String>,
        isFocused: Binding<Bool>,
        isSecure: Binding<Bool>,
        isHidden: Bool,
        placeholder: String,
        tag: Int,
        accessibilityId: String,
        characterLimit: Int = 1,
        onCommit: @escaping () -> Void = {},
        onPaste: @escaping (String) -> Void = { _ in }
    ) {
        self._text = text
        self._isFocused = isFocused
        self._isSecure = isSecure
        self.isHidden = isHidden
        self.placeholder = placeholder
        self.tag = tag
        self.accessibilityId = accessibilityId
        self.characterLimit = characterLimit
        self.onCommit = onCommit
        self.onPaste = onPaste
    }

    public var body: some View {
        AnyView(content())
    }

    @ViewBuilder
    private func content() -> some View {
        ZStack {
            if isSecure {
                SecureField(placeholder, text: $text, onCommit: {
                    onCommit()
                })
                .multilineTextAlignment(.center)
                .font(.system(size: 22, weight: .semibold))
                .onChange(of: text) { newValue in
                    if newValue.count > characterLimit {
                        text = String(newValue.prefix(characterLimit))
                    }
                    if text.count >= characterLimit {
                        onCommit()
                    }
                }
                .frame(maxWidth: .infinity)
            } else {
                TextField(placeholder, text: $text, onCommit: {
                    onCommit()
                })
                .multilineTextAlignment(.center)
                .font(.system(size: 22, weight: .semibold))
                .foregroundColor(isHidden ? .clear : .primary)
                .accentColor(.primary)
                .onChange(of: text) { newValue in
                    if newValue.count > characterLimit {
                        text = String(newValue.prefix(characterLimit))
                    }
                    if text.count >= characterLimit {
                        onCommit()
                    }
                }
                .frame(maxWidth: .infinity)

                if isHidden {
                    HStack {
                        Spacer()
                        Text(String(repeating: "•", count: text.count))
                            .font(.system(size: 22, weight: .semibold))
                            .allowsHitTesting(false)
                        Spacer()
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }
}
#endif

