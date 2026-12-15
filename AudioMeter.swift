import Foundation
import CoreAudio
import AudioToolbox
import Accelerate
import Combine

/// Captures what the Mac is playing (Core Audio process tap, macOS 14.2+) and turns it into
/// 4 smoothed frequency-band levels (0…1) for the equalizer bars.
/// Needs the "audio capture" permission (NSAudioCaptureUsageDescription); without it the
/// samples are silent and `active` stays false, so the UI falls back to the animated bars.
final class AudioMeter: ObservableObject {
    static let shared = AudioMeter()

    @Published private(set) var levels: [CGFloat] = [0, 0, 0, 0]
    @Published private(set) var active = false
    @Published private(set) var status = "Arrêté"

    private var tapID = AudioObjectID(kAudioObjectUnknown)
    private var aggID = AudioObjectID(kAudioObjectUnknown)
    private var procID: AudioDeviceIOProcID?
    private let queue = DispatchQueue(label: "audio.meter", qos: .userInteractive)
    private(set) var running = false

    // DSP state (touched only on `queue`)
    private let n = 1024
    private lazy var fft = vDSP.FFT(log2n: 10, radix: .radix2, ofType: DSPSplitComplex.self)
    private lazy var window = vDSP.window(ofType: Float.self, usingSequence: .hanningDenormalized, count: n, isHalfWindow: false)
    private var ring = [Float]()
    private var sampleRate: Double = 48000
    private var smooth: [Float] = [0, 0, 0, 0]
    private var peak: [Float] = [-30, -30, -30, -30]
    private var lastLoud = Date.distantPast
    private var lastPublish = Date.distantPast
    // Display order like Apple's bars: low-mid, bass, treble, high-mid
    private let bands: [(Double, Double)] = [(150, 500), (40, 150), (2000, 8000), (500, 2000)]

    func start() {
        guard !running else { return }
        guard #available(macOS 14.2, *) else { status = "Nécessite macOS 14.2"; return }
        running = true
        queue.async { [weak self] in self?.setUp() }
    }

    func stop() {
        guard running else { return }
        running = false
        queue.async { [weak self] in self?.tearDown() }
        DispatchQueue.main.async { self.active = false; self.levels = [0, 0, 0, 0]; self.status = "En pause" }
    }

    @available(macOS 14.2, *)
    private func setUpTap() -> Bool {
        let desc = CATapDescription(stereoGlobalTapButExcludeProcesses: [])
        desc.uuid = UUID()
        desc.isPrivate = true
        desc.muteBehavior = .unmuted
        desc.name = "Dynamic Island"
        var tap = AudioObjectID(kAudioObjectUnknown)
        guard AudioHardwareCreateProcessTap(desc, &tap) == noErr else { return false }
        tapID = tap

        // Tap sample rate
        var addr = AudioObjectPropertyAddress(mSelector: kAudioTapPropertyFormat,
                                              mScope: kAudioObjectPropertyScopeGlobal,
                                              mElement: kAudioObjectPropertyElementMain)
        var asbd = AudioStreamBasicDescription()
        var size = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
        if AudioObjectGetPropertyData(tap, &addr, 0, nil, &size, &asbd) == noErr, asbd.mSampleRate > 0 {
            sampleRate = asbd.mSampleRate
        }

        guard let outUID = Self.defaultOutputUID() else { return false }
        let agg: [String: Any] = [
            kAudioAggregateDeviceNameKey: "Dynamic Island Meter",
            kAudioAggregateDeviceUIDKey: UUID().uuidString,
            kAudioAggregateDeviceMainSubDeviceKey: outUID,
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceIsStackedKey: false,
            kAudioAggregateDeviceTapAutoStartKey: true,
            kAudioAggregateDeviceSubDeviceListKey: [[kAudioSubDeviceUIDKey: outUID]],
            kAudioAggregateDeviceTapListKey: [[kAudioSubTapDriftCompensationKey: true,
                                                kAudioSubTapUIDKey: desc.uuid.uuidString]],
        ]
        var aggDev = AudioObjectID(kAudioObjectUnknown)
        guard AudioHardwareCreateAggregateDevice(agg as CFDictionary, &aggDev) == noErr else { return false }
        aggID = aggDev

        var proc: AudioDeviceIOProcID?
        let err = AudioDeviceCreateIOProcIDWithBlock(&proc, aggDev, queue) { [weak self] _, input, _, _, _ in
            self?.consume(input)
        }
        guard err == noErr, let p = proc else { return false }
        procID = p
        return AudioDeviceStart(aggDev, p) == noErr
    }

    private func setUp() {
        guard #available(macOS 14.2, *) else { return }
        ring.removeAll(keepingCapacity: true)
        let ok = setUpTap()
        if !ok { tearDown() }
        DispatchQueue.main.async {
            self.status = ok ? "Écoute du son…" : "Impossible de capturer le son"
            if !ok { self.running = false }
        }
    }

    private func tearDown() {
        if aggID != kAudioObjectUnknown, let p = procID {
            AudioDeviceStop(aggID, p)
            AudioDeviceDestroyIOProcID(aggID, p)
        }
        procID = nil
        if aggID != kAudioObjectUnknown { AudioHardwareDestroyAggregateDevice(aggID); aggID = AudioObjectID(kAudioObjectUnknown) }
        if tapID != kAudioObjectUnknown {
            if #available(macOS 14.2, *) { AudioHardwareDestroyProcessTap(tapID) }
            tapID = AudioObjectID(kAudioObjectUnknown)
        }
    }

    // MARK: DSP

    private func consume(_ input: UnsafePointer<AudioBufferList>) {
        let abl = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: input))
        guard let first = abl.first, let data = first.mData else { return }
        let ch = max(1, Int(first.mNumberChannels))
        let count = Int(first.mDataByteSize) / MemoryLayout<Float>.size
        let f = data.assumingMemoryBound(to: Float.self)
        if abl.count >= 2, ch == 1, let d2 = abl[1].mData {
            // non-interleaved stereo
            let g = d2.assumingMemoryBound(to: Float.self)
            for i in 0..<count { ring.append((f[i] + g[i]) * 0.5) }
        } else {
            var i = 0
            while i + ch - 1 < count {
                var s: Float = 0
                for c in 0..<ch { s += f[i + c] }
                ring.append(s / Float(ch))
                i += ch
            }
        }
        while ring.count >= n {
            analyze(Array(ring.prefix(n)))
            ring.removeFirst(n / 2)
        }
    }

    private func analyze(_ samples: [Float]) {
        guard let fft = fft else { return }
        let x = vDSP.multiply(samples, window)
        var re = [Float](repeating: 0, count: n / 2), im = [Float](repeating: 0, count: n / 2)
        var mags = [Float](repeating: 0, count: n / 2)
        re.withUnsafeMutableBufferPointer { rp in
            im.withUnsafeMutableBufferPointer { ip in
                var split = DSPSplitComplex(realp: rp.baseAddress!, imagp: ip.baseAddress!)
                x.withUnsafeBufferPointer { xp in
                    xp.baseAddress!.withMemoryRebound(to: DSPComplex.self, capacity: n / 2) {
                        vDSP_ctoz($0, 2, &split, 1, vDSP_Length(n / 2))
                    }
                }
                fft.forward(input: split, output: &split)
                vDSP_zvmags(&split, 1, &mags, 1, vDSP_Length(n / 2))
            }
        }
        let binHz = sampleRate / Double(n)
        var loud = false
        for (k, (lo, hi)) in bands.enumerated() {
            let a = max(1, Int(lo / binHz)), b = min(n / 2 - 1, max(a + 1, Int(hi / binHz)))
            var e: Float = 0
            for j in a..<b { e += mags[j] }
            e /= Float(b - a)
            let db = 10 * log10f(e + 1e-12)
            if db > -60 { loud = true }
            // adaptive range: follow the band's recent peak, decay slowly
            peak[k] = max(db, peak[k] - 0.15)
            let level = max(0, min(1, (db - (peak[k] - 28)) / 28))
            smooth[k] = level > smooth[k] ? smooth[k] + (level - smooth[k]) * 0.6
                                           : smooth[k] + (level - smooth[k]) * 0.18
        }
        if loud { lastLoud = Date() }
        let now = Date()
        guard now.timeIntervalSince(lastPublish) > 1.0 / 40 else { return }
        lastPublish = now
        let out = smooth.map { CGFloat($0) }
        let isActive = now.timeIntervalSince(lastLoud) < 1.5
        DispatchQueue.main.async {
            self.levels = out
            if self.active != isActive {
                self.active = isActive
                self.status = isActive ? "Réactif au son ✓" : "Aucun son capté (autorisation ?)"
            }
        }
    }

    private static func defaultOutputUID() -> String? {
        var addr = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultOutputDevice,
                                              mScope: kAudioObjectPropertyScopeGlobal,
                                              mElement: kAudioObjectPropertyElementMain)
        var dev = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size, &dev) == noErr else { return nil }
        addr.mSelector = kAudioDevicePropertyDeviceUID
        var uid: CFString? = nil
        size = UInt32(MemoryLayout<CFString?>.size)
        let err = withUnsafeMutablePointer(to: &uid) { AudioObjectGetPropertyData(dev, &addr, 0, nil, &size, $0) }
        guard err == noErr, let u = uid else { return nil }
        return u as String
    }
}
