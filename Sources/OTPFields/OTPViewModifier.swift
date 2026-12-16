import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

public struct OTPViewModifier: ViewModifier {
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
		placeholder: String = "",
		tag: Int,
		accessibilityId: String = "",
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

	public func body(content: Content) -> some View {
		ZStack {
			content.hidden()

			#if canImport(UIKit)
			OTPTextField(
				text: $text,
				isFocused: $isFocused,
				isSecure: $isSecure,
				isHidden: isHidden,
				placeholder: placeholder,
				tag: tag,
				accessibilityId: accessibilityId,
				characterLimit: characterLimit,
				onCommit: onCommit,
				onPaste: onPaste
			)
			#else
			OTPTextField(
				text: $text,
				isFocused: $isFocused,
				isSecure: $isSecure,
				isHidden: isHidden,
				placeholder: placeholder,
				tag: tag,
				accessibilityId: accessibilityId,
				characterLimit: characterLimit,
				onCommit: onCommit,
				onPaste: onPaste
			)
			#endif
		}
	}
}

public extension View {
	func otpField(
		_ text: Binding<String>,
		isFocused: Binding<Bool>,
		isSecure: Binding<Bool>,
		isHidden: Bool,
		placeholder: String = "",
		tag: Int,
		accessibilityId: String = "",
		characterLimit: Int = 1,
		onCommit: @escaping () -> Void = {},
		onPaste: @escaping (String) -> Void = { _ in }
	) -> some View {
		modifier(
			OTPViewModifier(
				text: text,
				isFocused: isFocused,
				isSecure: isSecure,
				isHidden: isHidden,
				placeholder: placeholder,
				tag: tag,
				accessibilityId: accessibilityId,
				characterLimit: characterLimit,
				onCommit: onCommit,
				onPaste: onPaste
			)
		)
	}
}
