import SwiftUI

public struct FirstRunView: View {
    static let width = 420.0
    static let title = "Let's set up Vocal"
    static let readyTitle = "You're ready."
    static let readyHint = "Click the tape deck at the bottom of your screen, or press ⌥ Space."
    static let readyHintTwoEvenLinesWidth = 300.0
    static let typingRecovery = "Still not working? In the list, select every Vocal, click −, then click Allow typing again."

    @ObservedObject var model: FirstRunModel

    public init(model: FirstRunModel) {
        self.model = model
    }

    public var body: some View {
        VStack(spacing: 0) {
            CardHeader(note: "SETUP")
            Rule.LeaderHatch(height: 5)
            if model.isReady {
                ready
            } else {
                setup
            }
        }
        .frame(width: Self.width)
        .tapeCard()
    }

    private var setup: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(Self.title)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(Brand.ink)
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 14)
            SetupStep(done: model.download == .finished) { downloadStep }
            Rule.SpliceRule().padding(.horizontal, 20)
            SetupStep(done: model.micGranted) {
                PermissionStep(isGranted: model.micGranted, askTitle: "Allow microphone", grantedTitle: "Microphone allowed",
                               why: "So Vocal can hear you. What you say stays on this Mac.", action: model.actions.onAllowMic)
            }
            Rule.SpliceRule().padding(.horizontal, 20)
            SetupStep(done: model.typingGranted) {
                PermissionStep(isGranted: model.typingGranted, askTitle: "Allow typing", grantedTitle: "Typing allowed",
                               why: "So Vocal can type your words for you. In the window that opens, turn on Vocal.",
                               stillBlockedHelp: model.typingStillBlocked ? Self.typingRecovery : nil,
                               action: model.actions.onAllowTyping)
            }
            .padding(.bottom, 8)
        }
    }

    @ViewBuilder private var downloadStep: some View {
        switch model.download {
        case .downloading(let fraction):
            VStack(alignment: .leading, spacing: 8) {
                Text(SetupCopy.gettingReady(fraction)).font(Self.stepFont).foregroundStyle(Brand.ink)
                ProgressTape(fraction: fraction)
            }
        case .finished:
            Text("Download finished").font(Self.stepFont).foregroundStyle(Brand.ink)
        case .stopped:
            VStack(alignment: .leading, spacing: 10) {
                Text("Couldn't download — check your internet").font(Self.stepFont).foregroundStyle(Brand.ink)
                Button("Try again", action: model.actions.onRetryDownload).buttonStyle(BigKeyButtonStyle())
            }
        }
    }

    static let stepFont = TapeType.body(14).weight(.semibold)

    private var ready: some View {
        VStack(spacing: 14) {
            DeckCanvas(look: PillFaceBuilder.idleDeck)
            VStack(spacing: 6) {
                Text(Self.readyTitle).font(.system(size: 22, weight: .bold)).foregroundStyle(Brand.ink)
                Text(Self.readyHint)
                    .font(TapeType.body(14))
                    .foregroundStyle(Brand.ink)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: Self.readyHintTwoEvenLinesWidth)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
    }
}

private struct SetupStep<Content: View>: View {
    let done: Bool
    @ViewBuilder let content: () -> Content

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            StepMark(done: done).frame(width: 22, height: 22).padding(.top, done ? 0 : 1)
            content().frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
    }
}

private struct StepMark: View {
    let done: Bool

    var body: some View {
        ZStack {
            if done {
                Circle().fill(Brand.ink)
                Tick().stroke(Brand.paper, style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
                    .padding(6)
            } else {
                Circle().stroke(Brand.ink.opacity(0.45), style: StrokeStyle(lineWidth: 1.5, dash: [2.5, 2]))
            }
        }
    }
}

private struct Tick: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.55))
        p.addLine(to: CGPoint(x: rect.minX + rect.width * 0.38, y: rect.maxY - rect.height * 0.08))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.1))
        return p
    }
}

private struct PermissionStep: View {
    let isGranted: Bool
    let askTitle: String
    let grantedTitle: String
    let why: String
    let stillBlockedHelp: String?
    let action: () -> Void

    init(isGranted: Bool, askTitle: String, grantedTitle: String, why: String, stillBlockedHelp: String? = nil,
         action: @escaping () -> Void) {
        self.isGranted = isGranted
        self.askTitle = askTitle
        self.grantedTitle = grantedTitle
        self.why = why
        self.stillBlockedHelp = stillBlockedHelp
        self.action = action
    }

    var body: some View {
        if isGranted {
            Text(grantedTitle).font(FirstRunView.stepFont).foregroundStyle(Brand.ink)
        } else {
            VStack(alignment: .leading, spacing: 8) {
                Button(askTitle, action: action).buttonStyle(BigKeyButtonStyle())
                Text(why)
                    .font(TapeType.body(12))
                    .foregroundStyle(Brand.ink.opacity(0.75))
                    .fixedSize(horizontal: false, vertical: true)
                if let stillBlockedHelp {
                    Text(stillBlockedHelp)
                        .font(TapeType.body(12).weight(.semibold))
                        .foregroundStyle(Brand.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

private struct ProgressTape: View {
    let fraction: Double

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Rectangle().fill(Brand.hub)
                Rectangle().fill(Brand.oxide).frame(width: geometry.size.width * fraction)
                Rectangle().stroke(Brand.ink, lineWidth: 1)
            }
        }
        .frame(height: 8)
    }
}

private struct BigKeyButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(TapeType.body(15).weight(.semibold))
            .foregroundStyle(Brand.paper)
            .frame(maxWidth: .infinity)
            .frame(height: 40)
            .background {
                ZStack(alignment: .bottom) {
                    RoundedRectangle(cornerRadius: 4).fill(Brand.shell)
                    RoundedRectangle(cornerRadius: 4).fill(Brand.ink).padding(.bottom, configuration.isPressed ? 0 : 3)
                }
            }
            .contentShape(Rectangle())
    }
}
