import AVFoundation

/// Plays silent audio so iOS keeps the app (and its local PAC server) alive in the background.
final class KeepAlive {
    private var player: AVAudioPlayer?

    func start() {
        guard player == nil else { return }
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            let p = try AVAudioPlayer(data: KeepAlive.silentWav())
            p.numberOfLoops = -1
            p.prepareToPlay()
            p.play()
            player = p
        } catch {}
    }

    func stop() { player?.stop(); player = nil }

    private static func silentWav() -> Data {
        let rate: UInt32 = 8000
        let dataSize = rate * 2
        var d = Data()
        func u32(_ v: UInt32) { var x = v.littleEndian; d.append(Data(bytes: &x, count: 4)) }
        func u16(_ v: UInt16) { var x = v.littleEndian; d.append(Data(bytes: &x, count: 2)) }
        d.append("RIFF".data(using: .ascii)!); u32(36 + dataSize); d.append("WAVE".data(using: .ascii)!)
        d.append("fmt ".data(using: .ascii)!); u32(16); u16(1); u16(1); u32(rate); u32(rate * 2); u16(2); u16(16)
        d.append("data".data(using: .ascii)!); u32(dataSize); d.append(Data(count: Int(dataSize)))
        return d
    }
}
