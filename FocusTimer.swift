import AppKit
import Combine
import SwiftUI

/// Native Focus / Pomodoro timer integrated directly into the Dynamic Island.
final class FocusTimer: ObservableObject {
    static let shared = FocusTimer()

    struct Preset: Identifiable, Equatable {
        let id: String
        let label: String
        let seconds: Int
    }

    static let presets: [Preset] = [
        Preset(id: "5m", label: "5m", seconds: 5 * 60),
        Preset(id: "15m", label: "15m", seconds: 15 * 60),
        Preset(id: "25m", label: "25m", seconds: 25 * 60),
        Preset(id: "50m", label: "50m", seconds: 50 * 60),
    ]

    @Published var totalSeconds: Int = 25 * 60
    @Published var remainingSeconds: Int = 25 * 60
    @Published var running: Bool = false
    @Published var completedFlash: Bool = false
    @Published var selectedPresetId: String = "25m"

    private var timer: Timer?

    var progress: Double {
        guard totalSeconds > 0 else { return 0 }
        return max(0, min(1, Double(totalSeconds - remainingSeconds) / Double(totalSeconds)))
    }

    var formattedRemaining: String {
        let m = remainingSeconds / 60
        let s = remainingSeconds % 60
        return String(format: "%02d:%02d", m, s)
    }

    var isActive: Bool {
        running || completedFlash
    }

    func selectPreset(_ preset: Preset) {
        stopTimer()
        selectedPresetId = preset.id
        totalSeconds = preset.seconds
        remainingSeconds = preset.seconds
        completedFlash = false
    }

    func toggle() {
        if running {
            pause()
        } else {
            if remainingSeconds <= 0 {
                remainingSeconds = totalSeconds
            }
            start()
        }
    }

    func start() {
        guard !running else { return }
        completedFlash = false
        running = true
        timer?.invalidate()
        let t = Timer(timeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    func pause() {
        stopTimer()
    }

    func reset() {
        stopTimer()
        remainingSeconds = totalSeconds
        completedFlash = false
    }

    func adjustMinutes(_ delta: Int) {
        let nextTotal = max(60, min(180 * 60, totalSeconds + delta * 60))
        let nextRem = max(60, min(180 * 60, remainingSeconds + delta * 60))
        totalSeconds = nextTotal
        remainingSeconds = running ? nextRem : nextTotal
        selectedPresetId = ""
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
        running = false
    }

    private func tick() {
        guard remainingSeconds > 1 else {
            remainingSeconds = 0
            stopTimer()
            completedFlash = true
            NSSound(named: NSSound.Name("Glass"))?.play()
            DispatchQueue.main.asyncAfter(deadline: .now() + 4.5) { [weak self] in
                self?.completedFlash = false
            }
            return
        }
        remainingSeconds -= 1
    }
}

struct FocusTimerView: View {
    @ObservedObject var timer: FocusTimer
    var accent: Color

    private var tint: Color {
        timer.completedFlash ? Color(red: 0.2, green: 0.84, blue: 0.29) : accent
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack(alignment: .center, spacing: 14) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(timer.completedFlash ? "Session terminée" : (timer.running ? "Mode Focus" : "Minuteur Focus"))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.white.opacity(0.55))
                    Text(timer.formattedRemaining)
                        .font(.system(size: 28, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundColor(.white)
                        .contentTransition(.numericText())
                }

                Spacer(minLength: 8)

                HStack(spacing: 6) {
                    ForEach(FocusTimer.presets) { preset in
                        let selected = timer.selectedPresetId == preset.id
                        Button {
                            timer.selectPreset(preset)
                        } label: {
                            Text(preset.label)
                                .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                .foregroundColor(selected ? .black : .white.opacity(0.75))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(selected ? tint : Color.white.opacity(0.12)))
                        }
                        .buttonStyle(.plain)
                    }
                }

                HStack(spacing: 6) {
                    Button {
                        timer.toggle()
                    } label: {
                        Image(systemName: timer.running ? "pause.fill" : "play.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.black)
                            .frame(width: 30, height: 30)
                            .background(Circle().fill(tint))
                    }
                    .buttonStyle(.plain)

                    Button {
                        timer.reset()
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.white.opacity(0.8))
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(Color.white.opacity(0.14)))
                    }
                    .buttonStyle(.plain)
                }
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.14))
                    Capsule()
                        .fill(tint)
                        .frame(width: max(timer.progress > 0 ? 6 : 0, geo.size.width * CGFloat(timer.progress)))
                        .animation(.easeInOut(duration: 0.35), value: timer.progress)
                }
            }
            .frame(height: 5)
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 14)
        .frame(maxHeight: .infinity, alignment: .center)
    }
}
