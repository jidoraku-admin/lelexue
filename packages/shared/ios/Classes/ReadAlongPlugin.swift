import Flutter
import Speech
import AVFoundation

/// 跟读识别 iOS 端（S-70-a），约定见 docs/architecture/shared/read-along-channel.md。
/// 只用设备端识别（requiresOnDeviceRecognition = true）；不支持则 isOnDevice 回 false，绝不回退云端。
/// 音频只进识别请求内存，不落盘不上传。
public class ReadAlongPlugin: NSObject, FlutterPlugin {
  private let engine = AVAudioEngine()
  private var task: SFSpeechRecognitionTask?
  private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "lelexue/read_along", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(ReadAlongPlugin(), channel: channel)
  }

  private var onDevice: Bool { recognizer?.supportsOnDeviceRecognition ?? false }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "isOnDevice", "isOfflineReady":
      result(onDevice)
    case "listenOnce":
      let args = call.arguments as? [String: Any]
      let ms = (args?["timeoutMs"] as? Int) ?? 8000
      listen(timeoutMs: ms, result: result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func listen(timeoutMs: Int, result: @escaping FlutterResult) {
    guard onDevice, let recognizer = recognizer else { result(""); return }
    SFSpeechRecognizer.requestAuthorization { status in
      guard status == .authorized else { DispatchQueue.main.async { result("") }; return }
      AVAudioSession.sharedInstance().requestRecordPermission { granted in
        DispatchQueue.main.async {
          guard granted else { result(""); return }
          self.run(recognizer: recognizer, timeoutMs: timeoutMs, result: result)
        }
      }
    }
  }

  private func run(recognizer: SFSpeechRecognizer, timeoutMs: Int, result: @escaping FlutterResult) {
    stop()
    let request = SFSpeechAudioBufferRecognitionRequest()
    request.requiresOnDeviceRecognition = true
    request.shouldReportPartialResults = false
    var finished = false
    func finish(_ text: String) {
      if finished { return }
      finished = true
      stop()
      result(text)
    }
    do {
      let session = AVAudioSession.sharedInstance()
      try session.setCategory(.record, mode: .measurement, options: .duckOthers)
      try session.setActive(true, options: .notifyOthersOnDeactivation)
      let input = engine.inputNode
      input.installTap(onBus: 0, bufferSize: 1024, format: input.outputFormat(forBus: 0)) { buf, _ in
        request.append(buf)
      }
      engine.prepare()
      try engine.start()
    } catch {
      finish("")
      return
    }
    task = recognizer.recognitionTask(with: request) { res, err in
      if let res = res, res.isFinal {
        finish(res.bestTranscription.formattedString)
      } else if err != nil {
        finish("")
      }
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(timeoutMs)) {
      request.endAudio()
      DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { finish("") }
    }
  }

  private func stop() {
    if engine.isRunning { engine.stop(); engine.inputNode.removeTap(onBus: 0) }
    task?.cancel()
    task = nil
  }
}
