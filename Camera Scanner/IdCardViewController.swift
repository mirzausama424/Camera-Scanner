import UIKit
import AVFoundation

class IdCardViewController: UIViewController, AVCaptureVideoDataOutputSampleBufferDelegate {
    
    // MARK: - Camera properties
    private var captureSession: AVCaptureSession!
    private var videoPreviewLayer: AVCaptureVideoPreviewLayer!
    private var videoOutput: AVCaptureVideoDataOutput!
    
    // Images for front and back capture
    private var frontCapturedImage: UIImage?
    private var backCapturedImage: UIImage?
    
    private var isScanningFront = true
    
    @IBOutlet weak var idcardcaptureview: UIView!
    @IBOutlet weak var frontImage: UIImageView!
    @IBOutlet weak var backImage: UIImageView!
    @IBOutlet weak var shareButton: UIButton!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupCamera()
        
        // Disable share button until both images captured
        shareButton?.isEnabled = false
    }
    
    private func setupCamera() {
        captureSession = AVCaptureSession()
        captureSession.sessionPreset = .photo
        
        guard let camera = AVCaptureDevice.default(for: .video) else {
            print("Camera not found")
            return
        }
        
        do {
            let input = try AVCaptureDeviceInput(device: camera)
            if captureSession.canAddInput(input) {
                captureSession.addInput(input)
            }
            
            videoOutput = AVCaptureVideoDataOutput()
            videoOutput.setSampleBufferDelegate(self, queue: DispatchQueue(label: "CameraQueue"))
            
            if captureSession.canAddOutput(videoOutput) {
                captureSession.addOutput(videoOutput)
            }
            
            videoPreviewLayer = AVCaptureVideoPreviewLayer(session: captureSession)
            videoPreviewLayer.videoGravity = .resizeAspectFill
            videoPreviewLayer.frame = idcardcaptureview.bounds
            idcardcaptureview.layer.addSublayer(videoPreviewLayer)
            
            captureSession.startRunning()
            
        } catch {
            print("Camera error: \(error)")
        }
    }
    
    @IBAction func captureImagebtn(_ sender: Any) {
        // Pause delegate to capture a clean frame
        videoOutput.setSampleBufferDelegate(nil, queue: nil)
    }
    
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        
        guard let image = imageFromSampleBuffer(sampleBuffer) else {
            // Resume delegate if fail
            videoOutput.setSampleBufferDelegate(self, queue: DispatchQueue(label: "CameraQueue"))
            return
        }
        
        DispatchQueue.main.async {
            if self.isScanningFront {
                self.frontCapturedImage = image
                self.frontImage.image = image
                self.isScanningFront = false
                self.showScanAlert(for: "Back Side")
            } else {
                self.backCapturedImage = image
                self.backImage.image = image
                self.isScanningFront = true
                self.showScanAlert(for: "Done! Both sides captured.")
                self.shareButton?.isEnabled = true
            }
            
            // Resume delegate to allow next capture
            self.videoOutput.setSampleBufferDelegate(self, queue: DispatchQueue(label: "CameraQueue"))
        }
    }
    
    private func imageFromSampleBuffer(_ sampleBuffer: CMSampleBuffer) -> UIImage? {
        guard let imageBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return nil }
        let ciImage = CIImage(cvPixelBuffer: imageBuffer)
        let context = CIContext()
        if let cgImage = context.createCGImage(ciImage, from: ciImage.extent) {
            return UIImage(cgImage: cgImage)
        }
        return nil
    }
    
    private func showScanAlert(for step: String) {
        let alert = UIAlertController(title: "ID Card Scan", message: "Please scan the \(step).", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
    
    @IBAction func shareButtonTapped(_ sender: UIButton) {
        guard let front = frontCapturedImage, let back = backCapturedImage else {
            let alert = UIAlertController(title: "Error", message: "Please capture both front and back images first.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
            return
        }
        
        // Combine front and back images vertically
        let combinedImage = combineImagesVertically(images: [front, back])
        
        // Share combined image
        let activityVC = UIActivityViewController(activityItems: [combinedImage], applicationActivities: nil)
        activityVC.popoverPresentationController?.sourceView = self.view  // For iPad support
        present(activityVC, animated: true)
    }
    
    private func combineImagesVertically(images: [UIImage]) -> UIImage {
        // Calculate total height and max width
        let totalHeight = images.reduce(0) { $0 + $1.size.height }
        let maxWidth = images.map { $0.size.width }.max() ?? 0
        
        UIGraphicsBeginImageContext(CGSize(width: maxWidth, height: totalHeight))
        
        var yPosition: CGFloat = 0
        for image in images {
            image.draw(in: CGRect(x: 0, y: yPosition, width: maxWidth, height: image.size.height))
            yPosition += image.size.height
        }
        
        let combinedImage = UIGraphicsGetImageFromCurrentImageContext()!
        UIGraphicsEndImageContext()
        return combinedImage
    }
}
