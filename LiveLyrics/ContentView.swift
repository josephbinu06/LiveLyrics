import SwiftUI
import MediaPlayer

struct ContentView: View {
    @State private var coordinator = LiveLyricsCoordinator()

    private var monitor: NowPlayingMonitor { coordinator.monitor }

    var body: some View {
        ZStack {
            background

            VStack(spacing: 0) {
                if monitor.authorizationStatus == .denied || monitor.authorizationStatus == .restricted {
                    deniedState
                } else if monitor.currentTitle.isEmpty {
                    emptyState
                } else {
                    nowPlayingHeader
                        .padding(.top, 12)

                    if coordinator.lyrics.isEmpty {
                        Spacer()
                        statusView
                        Spacer()
                    } else {
                        karaokeView
                    }

                    togglePill
                        .padding(.horizontal, 28)
                        .padding(.bottom, 20)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onChange(of: monitor.authorizationStatus) { _, _ in
            coordinator.handleAuthorizationChange()
        }
    }

    // MARK: - Background

    private var background: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            RadialGradient(
                colors: [
                    Color.purple.opacity(0.25),
                    Color.purple.opacity(0.08),
                    Color.clear
                ],
                center: .top,
                startRadius: 20,
                endRadius: 500
            )
            .ignoresSafeArea()
        }
    }

    // MARK: - States

    private var deniedState: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "lock.shield")
                .font(.system(size: 48))
                .foregroundStyle(.purple.opacity(0.6))
            Text("Music Access Required")
                .font(.title3.bold())
                .foregroundStyle(.white)
            Text("Open Settings and allow\nLiveLyrics to access Apple Music.")
                .font(.callout)
                .foregroundStyle(.white.opacity(0.5))
                .multilineTextAlignment(.center)
            Spacer()
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            ZStack {
                Circle()
                    .fill(.purple.opacity(0.15))
                    .frame(width: 100, height: 100)
                Image(systemName: "music.note")
                    .font(.system(size: 40))
                    .foregroundStyle(.purple.opacity(0.7))
            }
            Text("No Music Playing")
                .font(.title3.bold())
                .foregroundStyle(.white)
            Text("Play a song in Apple Music to see\nlive lyrics on your Lock Screen.")
                .font(.callout)
                .foregroundStyle(.white.opacity(0.45))
                .multilineTextAlignment(.center)
            Spacer()
        }
    }

    private var statusView: some View {
        VStack(spacing: 12) {
            if coordinator.statusMessage.contains("Loading") {
                ProgressView()
                    .tint(.purple)
                    .scaleEffect(1.2)
            }
            Text(coordinator.statusMessage)
                .font(.callout)
                .foregroundStyle(.white.opacity(0.45))
        }
    }

    // MARK: - Now Playing

    private var nowPlayingHeader: some View {
        VStack(spacing: 6) {
            Text(monitor.currentTitle)
                .font(.headline)
                .foregroundStyle(.white)
                .lineLimit(1)

            Text(monitor.currentArtist)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.5))
                .lineLimit(1)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 8)
    }

    // MARK: - Karaoke Lyrics

    private var karaokeView: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    Spacer(minLength: 120)

                    ForEach(Array(coordinator.lyrics.enumerated()), id: \.offset) { index, line in
                        lyricRow(line.text, index: index)
                            .id(index)
                    }

                    Spacer(minLength: 160)
                }
            }
            .mask(lyricsMask)
            .onChange(of: coordinator.currentLineIndex) { _, newIndex in
                guard newIndex >= 0 else { return }
                withAnimation(.easeInOut(duration: 0.6)) {
                    proxy.scrollTo(newIndex, anchor: .center)
                }
            }
        }
    }

    private func lyricRow(_ text: String, index: Int) -> some View {
        let currentIdx = coordinator.currentLineIndex
        let isActive = index == currentIdx
        let isPast = index < currentIdx
        let distance = currentIdx >= 0 ? abs(index - currentIdx) : index

        return Text(text)
            .font(.system(size: isActive ? 24 : 20, weight: isActive ? .bold : .medium, design: .rounded))
            .foregroundStyle(lineColor(isActive: isActive, isPast: isPast))
            .opacity(lineOpacity(distance: distance, isActive: isActive))
            .scaleEffect(isActive ? 1.0 : 0.92)
            .blur(radius: distance > 4 ? 1.5 : 0)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 32)
            .animation(.easeOut(duration: 0.45), value: currentIdx)
    }

    private func lineColor(isActive: Bool, isPast: Bool) -> Color {
        if isActive { return .white }
        if isPast { return .white.opacity(0.3) }
        return .white.opacity(0.45)
    }

    private func lineOpacity(distance: Int, isActive: Bool) -> Double {
        if isActive { return 1.0 }
        return max(0.15, 1.0 - Double(distance) * 0.18)
    }

    private var lyricsMask: some View {
        VStack(spacing: 0) {
            LinearGradient(colors: [.clear, .white], startPoint: .top, endPoint: .bottom)
                .frame(height: 60)
            Color.white
            LinearGradient(colors: [.white, .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: 80)
        }
    }

    // MARK: - Toggle

    private var togglePill: some View {
        Button {
            coordinator.isEnabled.toggle()
        } label: {
            HStack(spacing: 10) {
                Image(systemName: coordinator.isEnabled ? "waveform" : "dot.radiowaves.left.and.right")
                    .font(.subheadline.bold())
                    .contentTransition(.symbolEffect(.replace))

                Text(coordinator.isEnabled ? "Live on Lock Screen" : "Start Lock Screen Lyrics")
                    .font(.subheadline.bold())
            }
            .foregroundStyle(coordinator.isEnabled ? .white : .purple)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                coordinator.isEnabled
                    ? AnyShapeStyle(LinearGradient(colors: [.purple, .purple.opacity(0.7)], startPoint: .leading, endPoint: .trailing))
                    : AnyShapeStyle(.ultraThinMaterial)
            )
            .clipShape(.capsule)
            .overlay(
                Capsule()
                    .strokeBorder(.purple.opacity(coordinator.isEnabled ? 0 : 0.4), lineWidth: 1)
            )
        }
        .animation(.easeInOut(duration: 0.3), value: coordinator.isEnabled)
    }
}

#Preview {
    ContentView()
}
