import SwiftUI

/// "Say hello" on the page of a request that was sent: the ready lines as chips, and a field with a send control
/// beside it. A chip sends its line and then stands as sent, with a tick, and takes no more taps; the control sends
/// what the field holds, and the field clears when it went. Nothing spins. While a message is on its way the lines
/// still to send and the send control stand dimmed and take no tap, which is also what says why Done and the swipe
/// wait; a failure shows in the sheet's popup. After a message the backend refused as one too many they stay so for
/// the pause it asked, and a caption counts it down as a chat's composer does.
struct SayHelloSection: View {
    @Bindable var model: RequestSentModel
    @Environment(\.dynamicTypeSize) private var typeSize
    /// Advanced while the backend's pause runs, so the caption and the controls follow the clock.
    @State private var tick = 0

    private typealias Copy = AppBranding.Coaches.RequestSent

    var body: some View {
        DetailSection(title: Copy.sayHello) {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                lines
                field
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.sayHello)
        .task(id: model.cooldownUntil) { await countDown() }
    }

    /// The chips' hit areas keep the lines apart until the type outgrows them.
    private var lines: some View {
        FlowLayout(spacing: DesignTokens.Spacing.sm,
                   rowSpacing: typeSize.isAccessibilitySize ? DesignTokens.Spacing.sm : 0) {
            ForEach(HelloLine.allCases) { line in
                chip(line)
            }
        }
    }

    private func chip(_ line: HelloLine) -> some View {
        let isSent = model.isSent(line)
        let isOff = !isSent && !model.canSendNow
        return ChoiceChip(title: line.text, systemImage: isSent ? DesignTokens.Symbols.chosen : nil, isSelected: isSent) {
            Task { await model.send(line) }
        }
        // A line that went keeps its look and takes no more taps; the model would drop one anyway.
        .allowsHitTesting(!isSent)
        .disabled(isOff)
        .opacity(isOff ? DesignTokens.Opacity.helloLineOff : 1)
        .accessibilityValue(isSent ? Copy.sent : "")
        .accessibilityIdentifier(AccessibilityIdentifiers.sayHelloLine(line))
    }

    /// The field says whom it writes to in its placeholder; at the accessibility type sizes a placeholder is
    /// cut, so the words stand over the field instead.
    private var field: some View {
        let placeholder = Copy.writeTo(model.coachCalledName)
        return VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            if typeSize.isAccessibilitySize {
                Text(placeholder)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, DesignTokens.Spacing.xs)
                    .accessibilityHidden(true)
            }
            HStack(alignment: .bottom, spacing: DesignTokens.Spacing.sm) {
                TextField(typeSize.isAccessibilitySize ? "" : placeholder, text: $model.text, axis: .vertical)
                    .textInputAutocapitalization(.sentences)
                    .lineLimit(DesignTokens.Layout.helloFieldLines)
                    .lilyMultilineField()
                    .accessibilityLabel(placeholder)
                    .accessibilityIdentifier(AccessibilityIdentifiers.sayHelloField)
                send
            }
            if model.isTextTooLong {
                ValidationHint(AppBranding.Forms.tooLong(limit: AppConfig.Chat.messageMaxLength))
                    .font(.footnote)
                    .padding(.horizontal, DesignTokens.Spacing.xs)
            }
            if let pause = pauseCaption(tick: tick) {
                Text(pause)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, DesignTokens.Spacing.xs)
            }
        }
    }

    /// The chat composer's send control; off while the field holds nothing a message could carry, and with the
    /// ready lines while a message is on its way or the backend's pause runs.
    private var send: some View {
        AsyncButton(action: sendAction) {
            Image(systemName: DesignTokens.Symbols.send)
        }
        .lilyIconButton()
        .accessibilityLabel(AppBranding.Chat.send)
        .accessibilityIdentifier(AccessibilityIdentifiers.sayHelloSend)
    }

    private var sendAction: (() async -> Void)? {
        guard model.hasTextToSend, model.canSendNow else { return nil }
        return { await model.sendText() }
    }

    /// The chat's words for the pause, with the seconds left of it; `tick` is read so the body is drawn again
    /// as the clock moves, the controls with the caption.
    private func pauseCaption(tick: Int) -> String? {
        model.cooldownSeconds.map { AppBranding.Chat.slowDown(seconds: $0) }
    }

    private func countDown() async {
        while model.isCoolingDown, !Task.isCancelled {
            try? await Task.sleep(for: AppConfig.Chat.cooldownTick)
            tick += 1
        }
    }
}
