import SwiftUI
import AVFoundation

struct BrickCameraView: UIViewControllerRepresentable {
    let onCapture: (Data) -> Void
    @Environment(\.dismiss) private var dismiss
    
    func makeUIViewController(context: Context) -> BrickCameraViewController {
        let controller = BrickCameraViewController()
        controller.onCapture = { data in
            onCapture(data)
            dismiss()
        }
        controller.onCancel = { dismiss() }
        return controller
    }
    
    func updateUIViewController(_ uiViewController: BrickCameraViewController, context: Context) {}
}

class BrickCameraViewController: UIViewController {
    var onCapture: ((Data) -> Void)?
    var onCancel: (() -> Void)?
    
    private var captureSession: AVCaptureSession?
    private var photoOutput: AVCapturePhotoOutput?
    private var previewLayer: AVCaptureVideoPreviewLayer?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        setupCamera()
        setupUI()
    }
    
    private func setupCamera() {
        captureSession = AVCaptureSession()
        captureSession?.sessionPreset = .photo
        
        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: camera) else { return }
        
        captureSession?.addInput(input)
        
        photoOutput = AVCapturePhotoOutput()
        if let photoOutput = photoOutput {
            captureSession?.addOutput(photoOutput)
        }
        
        previewLayer = AVCaptureVideoPreviewLayer(session: captureSession!)
        previewLayer?.videoGravity = .resizeAspectFill
        previewLayer?.frame = view.bounds
        
        if let previewLayer = previewLayer {
            view.layer.addSublayer(previewLayer)
        }
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.captureSession?.startRunning()
        }
    }
    
    private func setupUI() {
        // Minifig-shaped overlay guide
        let guideView = MinifigGuideView()
        guideView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(guideView)
        
        // Capture button
        let captureButton = UIButton(type: .system)
        captureButton.translatesAutoresizingMaskIntoConstraints = false
        let config = UIImage.SymbolConfiguration(pointSize: 70, weight: .regular)
        captureButton.setImage(UIImage(systemName: "circle.inset.filled", withConfiguration: config), for: .normal)
        captureButton.tintColor = .yellow
        captureButton.addTarget(self, action: #selector(capturePhoto), for: .touchUpInside)
        view.addSubview(captureButton)
        
        // Cancel
        let cancelButton = UIButton(type: .system)
        cancelButton.translatesAutoresizingMaskIntoConstraints = false
        cancelButton.setTitle("Cancel", for: .normal)
        cancelButton.tintColor = .white
        cancelButton.addTarget(self, action: #selector(cancelTapped), for: .touchUpInside)
        view.addSubview(cancelButton)
        
        // Tip label
        let tipLabel = UILabel()
        tipLabel.translatesAutoresizingMaskIntoConstraints = false
        tipLabel.text = "Center the minifigure in frame"
        tipLabel.font = .systemFont(ofSize: 14)
        tipLabel.textColor = .white.withAlphaComponent(0.8)
        tipLabel.textAlignment = .center
        view.addSubview(tipLabel)
        
        NSLayoutConstraint.activate([
            guideView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            guideView.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -60),
            guideView.widthAnchor.constraint(equalToConstant: 180),
            guideView.heightAnchor.constraint(equalToConstant: 240),
            
            captureButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            captureButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -30),
            
            cancelButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            cancelButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 10),
            
            tipLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            tipLabel.topAnchor.constraint(equalTo: guideView.bottomAnchor, constant: 16)
        ])
    }
    
    @objc private func capturePhoto() {
        let settings = AVCapturePhotoSettings()
        photoOutput?.capturePhoto(with: settings, delegate: self)
    }
    
    @objc private func cancelTapped() {
        captureSession?.stopRunning()
        onCancel?()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
    }
}

extension BrickCameraViewController: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        captureSession?.stopRunning()
        guard let imageData = photo.fileDataRepresentation(),
              let image = UIImage(data: imageData),
              let compressed = image.jpegData(compressionQuality: 0.7) else { return }
        onCapture?(compressed)
    }
}

class MinifigGuideView: UIView {
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }
        
        // Draw minifig-shaped guide (simplified)
        context.setStrokeColor(UIColor.yellow.withAlphaComponent(0.8).cgColor)
        context.setLineWidth(2)
        context.setLineDash(phase: 0, lengths: [8, 4])
        
        // Head (circle at top)
        let headRadius: CGFloat = 30
        let headCenter = CGPoint(x: rect.midX, y: 50)
        context.addArc(center: headCenter, radius: headRadius, startAngle: 0, endAngle: .pi * 2, clockwise: true)
        
        // Body (rounded rect below)
        let bodyRect = CGRect(x: rect.midX - 50, y: 90, width: 100, height: 80)
        let bodyPath = UIBezierPath(roundedRect: bodyRect, cornerRadius: 8)
        context.addPath(bodyPath.cgPath)
        
        // Legs
        let leftLeg = CGRect(x: rect.midX - 45, y: 175, width: 35, height: 55)
        let rightLeg = CGRect(x: rect.midX + 10, y: 175, width: 35, height: 55)
        context.addRect(leftLeg)
        context.addRect(rightLeg)
        
        context.strokePath()
    }
}
