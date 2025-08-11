//
//  QRCodeScannerViewController.swift
//  Camera Scanner
//
//  Created by Macbook on 10/08/2025.
//
import UIKit
import AVFoundation

class QRCodeScannerViewController: UIViewController {
    
    private var captureSession: AVCaptureSession?
    private var videoPreviewLayer: AVCaptureVideoPreviewLayer?
    
    @IBOutlet weak var QrCodeScanview: UIView!
    @IBOutlet weak var outputlabel: UILabel!
    
    private var isScanning = true
    
    override func viewDidLoad() {
        super.viewDidLoad()
        checkCameraPermissionAndStart()
    }
    
    // MARK: - Permission Handling
    
    private func checkCameraPermissionAndStart() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            initializeQRScanner()
            
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    if granted {
                        self.initializeQRScanner()
                    } else {
                        self.showPermissionDeniedAlert()
                    }
                }
            }
            
        case .denied, .restricted:
            showPermissionDeniedAlert()
            
        @unknown default:
            break
        }
    }
    
    private func showPermissionDeniedAlert() {
        let alert = UIAlertController(
            title: "Camera Access Required",
            message: "Please allow camera access in Settings to scan QR codes.",
            preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Settings", style: .default) { _ in
            if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(settingsURL)
            }
        })
        present(alert, animated: true)
    }
    
    // MARK: - QR Scanner Setup
    
    private func initializeQRScanner() {
        captureSession = AVCaptureSession()
        
        guard let captureSession = captureSession else { return }
        
        let discoverySession = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInDualCamera, .builtInWideAngleCamera],
            mediaType: .video,
            position: .back)
        
        guard let captureDevice = discoverySession.devices.first else {
            print("No camera device found")
            return
        }
        
        do {
            let videoInput = try AVCaptureDeviceInput(device: captureDevice)
            if captureSession.canAddInput(videoInput) {
                captureSession.addInput(videoInput)
            } else {
                print("Could not add video input")
                return
            }
            
            let metadataOutput = AVCaptureMetadataOutput()
            if captureSession.canAddOutput(metadataOutput) {
                captureSession.addOutput(metadataOutput)
                metadataOutput.setMetadataObjectsDelegate(self, queue: DispatchQueue.main)
                metadataOutput.metadataObjectTypes = [.qr]
            } else {
                print("Could not add metadata output")
                return
            }
            
            videoPreviewLayer = AVCaptureVideoPreviewLayer(session: captureSession)
            videoPreviewLayer?.videoGravity = .resizeAspectFill
            videoPreviewLayer?.frame = QrCodeScanview.layer.bounds
            if let videoPreviewLayer = videoPreviewLayer {
                QrCodeScanview.layer.sublayers?.forEach { $0.removeFromSuperlayer() }
                QrCodeScanview.layer.addSublayer(videoPreviewLayer)
            }
            
            captureSession.startRunning()
            
        } catch {
            print("Error setting up camera: \(error)")
        }
    }
    
    // Update preview layer frame on layout changes
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        videoPreviewLayer?.frame = QrCodeScanview.layer.bounds
    }
    
    // MARK: - Restart Scanning
    
    func restartScanning() {
        guard let captureSession = captureSession, !captureSession.isRunning else { return }
        isScanning = true
        outputlabel.text = ""
        outputlabel.isUserInteractionEnabled = false
        captureSession.startRunning()
    }
}

extension QRCodeScannerViewController: AVCaptureMetadataOutputObjectsDelegate {
    func metadataOutput(_ output: AVCaptureMetadataOutput,
                        didOutput metadataObjects: [AVMetadataObject],
                        from connection: AVCaptureConnection) {
        guard isScanning else { return }
        
        if let metadataObject = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
           metadataObject.type == .qr,
           let stringValue = metadataObject.stringValue {
            
            isScanning = false
            captureSession?.stopRunning()
            
            outputlabel.text = stringValue
            
            // Remove previous gestures to avoid duplicates
            if let gestures = outputlabel.gestureRecognizers {
                for gesture in gestures {
                    outputlabel.removeGestureRecognizer(gesture)
                }
            }
            
            if let url = URL(string: stringValue), UIApplication.shared.canOpenURL(url) {
                let tapGesture = UITapGestureRecognizer(target: self, action: #selector(openScannedURL))
                outputlabel.isUserInteractionEnabled = true
                outputlabel.addGestureRecognizer(tapGesture)
            } else {
                outputlabel.isUserInteractionEnabled = false
            }
        }
    }
    
    @objc private func openScannedURL() {
        if let text = outputlabel.text, let url = URL(string: text), UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url)
        }
    }
}
