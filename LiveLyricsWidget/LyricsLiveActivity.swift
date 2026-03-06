import ActivityKit
import SwiftUI
import WidgetKit

struct LyricsLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: LyricsActivityAttributes.self) { context in
            LyricsLockScreenView(context: context)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.center) {
                    VStack(spacing: 6) {
                        Text(context.state.currentLine)
                            .font(.system(.headline, design: .rounded, weight: .bold))
                            .lineLimit(2)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.white)

                        if !context.state.nextLine.isEmpty {
                            Text(context.state.nextLine)
                                .font(.system(.subheadline, design: .rounded))
                                .foregroundStyle(.white.opacity(0.5))
                                .lineLimit(1)
                        }
                    }
                    .padding(.horizontal, 8)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("\(context.state.songTitle) — \(context.state.artist)")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.3))
                        .lineLimit(1)
                        .padding(.bottom, 4)
                }
            } compactLeading: {
                Image(systemName: "music.note")
                    .font(.caption)
                    .foregroundStyle(.purple)
            } compactTrailing: {
                Text(context.state.currentLine)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.8))
                    .lineLimit(1)
                    .frame(maxWidth: 80)
            } minimal: {
                Image(systemName: "music.note")
                    .foregroundStyle(.purple)
            }
        }
    }
}

private struct LyricsLockScreenView: View {
    let context: ActivityViewContext<LyricsActivityAttributes>

    var body: some View {
        VStack(spacing: 8) {
            Text(context.state.currentLine)
                .font(.system(.title3, design: .rounded, weight: .bold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.7)

            if !context.state.nextLine.isEmpty {
                Text(context.state.nextLine)
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(.white.opacity(0.4))
                    .lineLimit(1)
            }

            Text(context.state.artist)
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.25))
                .padding(.top, 2)
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 20)
        .activityBackgroundTint(.black)
    }
}
