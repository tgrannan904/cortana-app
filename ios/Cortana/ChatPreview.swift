import SwiftUI

// Static sample presentation for visual review, not agent output or a live chat renderer.
struct ChatPreview: View {
    let conversation: Conversation?

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 20) {
                    Text(verbatim: conversation?.title ?? "Chat")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(PreviewTheme.secondary)
                        .padding(.top, 8)
                    if conversation?.id == "sample-afternoon" {
                        afternoonSample
                    } else if conversation?.id == "sample-friday" {
                        Text("Help me prepare for Friday.")
                            .padding(14).background(PreviewTheme.user, in: RoundedRectangle(cornerRadius: 18))
                            .foregroundStyle(.white).frame(maxWidth: .infinity, alignment: .trailing)
                        Text("Let’s review your calendar, identify conflicts and prepare a short checklist.")
                            .padding(16).background(PreviewTheme.panel, in: RoundedRectangle(cornerRadius: 18))
                        Text("Sample conversation").font(.caption).foregroundStyle(PreviewTheme.secondary)
                    } else {
                        ContentUnavailableView("How can I help you today?", systemImage: "sparkle",
                                               description: Text("This local conversation is empty. Message sending is not enabled in this shell."))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
            composer
        }
        .background(PreviewTheme.background)
    }

    private var afternoonSample: some View {
        VStack(spacing: 16) {
            Text("What does my afternoon look like?")
                .font(.body)
                .padding(14)
                .foregroundStyle(.white)
                .background(PreviewTheme.user, in: RoundedRectangle(cornerRadius: 18))
                .frame(maxWidth: .infinity, alignment: .trailing)
            VStack(alignment: .leading, spacing: 12) {
                Label("CORTANA · SAMPLE", systemImage: "sparkle")
                    .font(.caption2.weight(.semibold)).foregroundStyle(PreviewTheme.accent)
                Text("A fairly open afternoon.").font(.title3.weight(.semibold))
                Text("Here’s what’s on your sample calendar:").font(.body)
                event("2:00 PM", "Project check-in", "Work · 30 min")
                Divider().overlay(PreviewTheme.line)
                event("4:30 PM", "Family appointment", "Family · 1 hour")
                HStack(alignment: .top, spacing: 10) {
                    RoundedRectangle(cornerRadius: 1).fill(.orange.opacity(0.7)).frame(width: 2)
                    Text("Allow travel time before your family appointment. Your work calendar snapshot may not reflect recent changes.")
                        .font(.caption).foregroundStyle(PreviewTheme.secondary)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(PreviewTheme.panel, in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(PreviewTheme.line, lineWidth: 1))
            Text("Sample conversation").font(.caption).foregroundStyle(PreviewTheme.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func event(_ time: String, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Text(time).font(.caption.weight(.semibold)).monospacedDigit().foregroundStyle(PreviewTheme.accent)
                .frame(minWidth: 62, alignment: .leading)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(detail).font(.caption).foregroundStyle(PreviewTheme.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 4)
    }

    private var composer: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {} label: {
                Label("Good Morning", systemImage: "sun.max")
                    .font(.caption.weight(.medium)).padding(.horizontal, 12).padding(.vertical, 10)
                    .background(PreviewTheme.soft, in: Capsule())
            }
            .disabled(true)
            .accessibilityIdentifier("good-morning")
            HStack {
                TextField("Message Cortana", text: .constant(""))
                    .disabled(true).padding(.leading, 12)
                Button {} label: {
                    Image(systemName: "arrow.up").font(.body.weight(.semibold))
                        .frame(width: 44, height: 44).background(PreviewTheme.soft, in: RoundedRectangle(cornerRadius: 14))
                }
                .disabled(true).accessibilityLabel("Send message").accessibilityIdentifier("send-message")
            }
            .padding(6).background(PreviewTheme.panel, in: RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(PreviewTheme.line, lineWidth: 1))
            Text("Local preview · sample data only · sending unavailable")
                .font(.caption2).foregroundStyle(PreviewTheme.secondary).frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 16).padding(.bottom, 8)
    }
}
