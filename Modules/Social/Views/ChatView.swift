import SwiftUI

struct ChatView: View {
    @State private var vm: ChatViewModel
    @FocusState private var inputFocused: Bool
    @Namespace private var bottomAnchor

    init(with user: SocialUser) {
        _vm = State(initialValue: ChatViewModel(with: user))
    }

    var body: some View {
        VStack(spacing: 0) {
            // Messages
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: ChronicleSpacing.xs) {
                        ForEach(vm.messages) { msg in
                            MessageBubble(message: msg)
                                .id(msg.id)
                        }

                        if vm.isTyping {
                            TypingIndicator(name: vm.conversation.displayName)
                        }

                        Color.clear.frame(height: 1).id("bottom")
                    }
                    .padding(.horizontal, ChronicleSpacing.pageHorizontal)
                    .padding(.vertical, ChronicleSpacing.m)
                    .padding(.bottom, 8)
                }
                .onChange(of: vm.messages.count) { _, _ in
                    withAnimation(ChronicleAnimations.spring) {
                        proxy.scrollTo("bottom", anchor: .bottom)
                    }
                }
                .onAppear {
                    proxy.scrollTo("bottom", anchor: .bottom)
                }
            }

            // Input bar
            inputBar
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        .navigationTitle(vm.conversation.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                AvatarView(name: vm.conversation.displayName, imageURL: vm.conversation.avatarURL, size: 32, isOnline: vm.conversation.isOnline)
            }
        }
        .onAppear {
            vm.startListening()
            vm.markMessagesRead()
        }
        .onDisappear { vm.stopListening() }
    }

    // MARK: - Input bar
    private var inputBar: some View {
        HStack(alignment: .bottom, spacing: ChronicleSpacing.s) {
            // Text field
            TextField("Message…", text: $vm.draftText, axis: .vertical)
                .font(.system(size: 16))
                .lineLimit(1...6)
                .padding(.horizontal, ChronicleSpacing.m)
                .padding(.vertical, 10)
                .background(Color(uiColor: .secondarySystemGroupedBackground),
                            in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .focused($inputFocused)
                .onSubmit { vm.sendMessage() }

            // Send button
            Button {
                vm.sendMessage()
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(vm.draftText.isBlank
                                     ? Color(uiColor: .systemGray4)
                                     : ChronicleColors.social)
            }
            .buttonStyle(.plain)
            .disabled(vm.draftText.isBlank)
            .animation(ChronicleAnimations.spring, value: vm.draftText.isBlank)
        }
        .padding(.horizontal, ChronicleSpacing.pageHorizontal)
        .padding(.vertical, ChronicleSpacing.s)
        .background(.regularMaterial)
        .overlay(alignment: .top) {
            Divider()
        }
    }
}

// MARK: - Message Bubble
private struct MessageBubble: View {
    let message: ChronicleMessage
    @State private var showTime = false

    private var isMe: Bool { message.isFromMe }
    private var bubbleColor: Color {
        isMe ? ChronicleColors.social : Color(uiColor: .secondarySystemGroupedBackground)
    }
    private var textColor: Color { isMe ? .white : .primary }

    var body: some View {
        VStack(alignment: isMe ? .trailing : .leading, spacing: 2) {
            HStack {
                if isMe { Spacer(minLength: 60) }

                Text(message.text)
                    .font(.system(size: 16))
                    .foregroundStyle(textColor)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(bubbleColor,
                                in: BubbleShape(isFromMe: isMe))
                    .shadow(color: .black.opacity(0.06), radius: 4, y: 2)

                if !isMe { Spacer(minLength: 60) }
            }

            if showTime {
                Text(message.sentAt.timeLabel)
                    .font(.system(size: 11))
                    .foregroundStyle(.quaternary)
                    .padding(.horizontal, 4)
                    .transition(.opacity.combined(with: .scale(scale: 0.8)))
            }
        }
        .frame(maxWidth: .infinity, alignment: isMe ? .trailing : .leading)
        .onTapGesture {
            withAnimation(ChronicleAnimations.spring) { showTime.toggle() }
        }
    }
}

// MARK: - Bubble Shape
private struct BubbleShape: Shape {
    let isFromMe: Bool
    var cornerRadius: CGFloat = 18
    var tailSize: CGFloat = 6

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let tl = CGSize(width: isFromMe ? cornerRadius : tailSize, height: cornerRadius)
        let tr = CGSize(width: isFromMe ? tailSize : cornerRadius, height: cornerRadius)
        let bl = CGSize(width: cornerRadius, height: cornerRadius)
        let br = CGSize(width: cornerRadius, height: cornerRadius)

        path.move(to: CGPoint(x: rect.minX + tl.width, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - tr.width, y: rect.minY))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY + tr.height),
                          control: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - br.height))
        path.addQuadCurve(to: CGPoint(x: rect.maxX - br.width, y: rect.maxY),
                          control: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + bl.width, y: rect.maxY))
        path.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.maxY - bl.height),
                          control: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + tl.height))
        path.addQuadCurve(to: CGPoint(x: rect.minX + tl.width, y: rect.minY),
                          control: CGPoint(x: rect.minX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}

// MARK: - Typing indicator
private struct TypingIndicator: View {
    let name: String
    @State private var phase = 0

    var body: some View {
        HStack(alignment: .bottom, spacing: 60) {
            HStack(spacing: 4) {
                ForEach(0..<3, id: \.self) { dot in
                    Circle()
                        .fill(Color(uiColor: .systemGray3))
                        .frame(width: 8, height: 8)
                        .scaleEffect(phase == dot ? 1.3 : 0.9)
                        .animation(
                            ChronicleAnimations.spring.repeatForever().delay(Double(dot) * 0.15),
                            value: phase
                        )
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Color(uiColor: .secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: 18, style: .continuous))

            Spacer()
        }
        .onAppear {
            withAnimation { phase = (phase + 1) % 3 }
        }
    }
}

// AvatarView lives in Components/Avatars/AvatarView.swift — use extension for SocialUser convenience
extension AvatarView {
    init(user: SocialUser, size: CGFloat = 44) {
        self.init(name: user.displayName, imageURL: user.avatarURL, size: size, isOnline: user.isOnline)
    }
}
