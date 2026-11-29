import SwiftUI

struct PopoverView: View {
    @EnvironmentObject private var player: Player

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            nowPlaying
            controls
            volumeRow
            Divider()
            trackList
            footer
        }
        .padding(14)
        .frame(width: 320)
    }

    // MARK: - Sections

    private var header: some View {
        HStack {
            Text("Hush")
                .font(.headline)
            Spacer()
            Button {
                player.toggleShuffle()
            } label: {
                Image(systemName: player.shuffle ? "shuffle.circle.fill" : "shuffle.circle")
                    .foregroundStyle(player.shuffle ? Color.accentColor : Color.secondary)
            }
            .buttonStyle(.plain)
            .help("Shuffle")
        }
    }

    private var nowPlaying: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(player.currentTrack?.title ?? "No tracks yet")
                .font(.title3)
                .fontWeight(.semibold)
                .lineLimit(1)
            Text(player.currentTrack?.vibe ?? "AI-generated instrumental music")
                .font(.caption)
                .foregroundStyle(.secondary)
            ProgressView(value: progress)
                .tint(Color.accentColor)
            HStack {
                Text(timeString(player.currentTime))
                Spacer()
                Text(timeString(player.duration))
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
            .monospacedDigit()
        }
    }

    private var controls: some View {
        HStack(spacing: 24) {
            Spacer()
            Button { player.playPrevious() } label: {
                Image(systemName: "backward.fill")
                    .font(.title2)
            }
            .buttonStyle(.plain)
            .disabled(player.tracks.isEmpty)

            Button { player.togglePlayPause() } label: {
                Image(systemName: player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                    .font(.system(size: 44))
            }
            .buttonStyle(.plain)
            .disabled(player.tracks.isEmpty)

            Button { player.playNext() } label: {
                Image(systemName: "forward.fill")
                    .font(.title2)
            }
            .buttonStyle(.plain)
            .disabled(player.tracks.isEmpty)
            Spacer()
        }
    }

    private var volumeRow: some View {
        HStack(spacing: 8) {
            Image(systemName: "speaker.fill")
                .foregroundStyle(.secondary)
            Slider(value: Binding(
                get: { Double(player.volume) },
                set: { player.volume = Float($0) }
            ), in: 0...1)
            Image(systemName: "speaker.wave.3.fill")
                .foregroundStyle(.secondary)
        }
        .font(.caption)
    }

    private var trackList: some View {
        Group {
            if player.tracks.isEmpty {
                Text("Tracks will appear here once they are generated.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 8)
            } else {
                ScrollView {
                    VStack(spacing: 2) {
                        ForEach(player.tracks) { track in
                            trackRow(track)
                        }
                    }
                }
                .frame(maxHeight: 180)
            }
        }
    }

    private func trackRow(_ track: Track) -> some View {
        let isCurrent = player.currentTrack?.id == track.id
        return Button {
            player.play(track: track)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: isCurrent && player.isPlaying
                      ? "waveform" : "music.note")
                    .foregroundStyle(isCurrent ? Color.accentColor : Color.secondary)
                    .frame(width: 18)
                VStack(alignment: .leading, spacing: 1) {
                    Text(track.title)
                        .lineLimit(1)
                    Text(track.vibe)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
            }
            .padding(.vertical, 4)
            .padding(.horizontal, 6)
            .background(isCurrent ? Color.accentColor.opacity(0.12) : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.plain)
    }

    private var footer: some View {
        Text("Free & open source · Music generated with Meta's MusicGen")
            .font(.caption2)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .center)
    }

    // MARK: - Helpers

    private var progress: Double {
        guard player.duration > 0 else { return 0 }
        return min(1, max(0, player.currentTime / player.duration))
    }

    private func timeString(_ seconds: TimeInterval) -> String {
        guard seconds.isFinite, seconds >= 0 else { return "0:00" }
        let total = Int(seconds)
        return "\(total / 60):\(String(format: "%02d", total % 60))"
    }
}
